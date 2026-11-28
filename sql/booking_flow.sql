-- How a booking works, step by step, without double booking.
-- Run after schema.sql and sample_data.sql.
-- In the real app these statements run from the backend code; the
-- "if ... then ROLLBACK" checks happen in the code.
USE bookmyshow;

-- -------------------------------------------------------------
-- Step 1: Priya (user 2) selects seats A1 and A2 (seat_id 1, 2) for show 2.
-- We hold them for 10 minutes while she pays.
-- -------------------------------------------------------------
START TRANSACTION;

INSERT INTO booking (user_id, status) VALUES (2, 'PENDING');
SET @priya_booking = LAST_INSERT_ID();

-- Only take the seat if it is free, or if someone else's hold has expired.
-- MySQL locks these rows while updating, so two users can't both succeed.
UPDATE show_seat
SET status = 'HELD',
    booking_id = @priya_booking,
    hold_expires_at = NOW() + INTERVAL 10 MINUTE
WHERE show_id = 2
  AND seat_id IN (1, 2)
  AND (status = 'AVAILABLE'
       OR (status = 'HELD' AND hold_expires_at < NOW()));

SELECT ROW_COUNT() AS seats_held;
-- 2 => success. If less than 2 => ROLLBACK.

COMMIT;

-- -------------------------------------------------------------
-- Step 2: Rohan (user 3) tries to take seat A2 at the same time.
-- -------------------------------------------------------------
START TRANSACTION;

INSERT INTO booking (user_id, status) VALUES (3, 'PENDING');
SET @rohan_booking = LAST_INSERT_ID();

UPDATE show_seat
SET status = 'HELD',
    booking_id = @rohan_booking,
    hold_expires_at = NOW() + INTERVAL 10 MINUTE
WHERE show_id = 2
  AND seat_id IN (2)
  AND (status = 'AVAILABLE'
       OR (status = 'HELD' AND hold_expires_at < NOW()));

SELECT ROW_COUNT() AS seats_held;
-- 0 => seat already taken, so we roll back.

ROLLBACK;

-- -------------------------------------------------------------
-- Step 3: Priya pays. The payment gateway calls our webhook.
-- -------------------------------------------------------------
INSERT INTO payment (booking_id, provider_payment_id, amount)
VALUES (@priya_booking, 'pay_0002', 400.00);

START TRANSACTION;

-- Save the event first.
-- INSERT IGNORE does nothing if event_id already exists.
INSERT IGNORE INTO webhook_event (event_id, provider_payment_id, event_type)
VALUES ('evt_0002', 'pay_0002', 'payment.success');

SELECT ROW_COUNT() AS is_new_event;
-- 1 => new, process it. 0 => duplicate, stop here.

-- Confirm the seats. The booking_id check makes sure
-- the hold still belongs to Priya.
UPDATE show_seat
SET status = 'BOOKED', hold_expires_at = NULL
WHERE booking_id = @priya_booking AND status = 'HELD';

UPDATE booking SET status = 'CONFIRMED' WHERE booking_id = @priya_booking;
UPDATE payment SET status = 'SUCCESS'
WHERE provider_payment_id = 'pay_0002';

COMMIT;

-- -------------------------------------------------------------
-- Step 4: The gateway sends the same webhook again (this happens often).
-- -------------------------------------------------------------
INSERT IGNORE INTO webhook_event (event_id, provider_payment_id, event_type)
VALUES ('evt_0002', 'pay_0002', 'payment.success');

SELECT ROW_COUNT() AS is_new_event;
-- 0 => already processed, do nothing.

-- -------------------------------------------------------------
-- Step 5: Release holds that expired (people who never paid).
-- This can run every minute as a cron job. Even if it doesn't run,
-- Step 1 already treats expired holds as free.
-- -------------------------------------------------------------
UPDATE show_seat
SET status = 'AVAILABLE', booking_id = NULL, hold_expires_at = NULL
WHERE status = 'HELD' AND hold_expires_at < NOW();

-- -------------------------------------------------------------
-- Check the result: seats 1 and 2 of show 2 are BOOKED by Priya.
-- -------------------------------------------------------------
SELECT ss.show_id, s.row_label, s.seat_number, ss.status, ss.booking_id
FROM show_seat ss
JOIN seat s ON s.seat_id = ss.seat_id
WHERE ss.show_id = 2 AND ss.seat_id IN (1, 2, 3);
