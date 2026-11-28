-- Sample data (run after schema.sql)
USE bookmyshow;

INSERT INTO city (city_id, name, state) VALUES
(1, 'Mumbai', 'Maharashtra'),
(2, 'Bengaluru', 'Karnataka');

INSERT INTO theatre (theatre_id, city_id, name, address) VALUES
(1, 1, 'Galaxy Cinemas Lower Parel',
    'Senapati Bapat Marg, Lower Parel, Mumbai'),
(2, 2, 'Orion Multiplex Koramangala',
    '80 Feet Road, Koramangala, Bengaluru');

INSERT INTO screen (screen_id, theatre_id, name) VALUES
(1, 1, 'Audi 1'),
(2, 1, 'Audi 2'),
(3, 2, 'Audi 1');

-- 3 rows x 5 seats in every screen, like the reference seat map:
-- Row A = NORMAL, row B = EXECUTIVE, row C = PREMIUM.
-- Screen 1 gets seat_id 1-15, screen 2 gets 16-30, screen 3 gets 31-45.
INSERT INTO seat (screen_id, row_label, seat_number, seat_type) VALUES
(1, 'A', 1, 'NORMAL'), (1, 'A', 2, 'NORMAL'), (1, 'A', 3, 'NORMAL'),
(1, 'A', 4, 'NORMAL'), (1, 'A', 5, 'NORMAL'),
(1, 'B', 1, 'EXECUTIVE'), (1, 'B', 2, 'EXECUTIVE'),
(1, 'B', 3, 'EXECUTIVE'), (1, 'B', 4, 'EXECUTIVE'),
(1, 'B', 5, 'EXECUTIVE'),
(1, 'C', 1, 'PREMIUM'), (1, 'C', 2, 'PREMIUM'), (1, 'C', 3, 'PREMIUM'),
(1, 'C', 4, 'PREMIUM'), (1, 'C', 5, 'PREMIUM'),
(2, 'A', 1, 'NORMAL'), (2, 'A', 2, 'NORMAL'), (2, 'A', 3, 'NORMAL'),
(2, 'A', 4, 'NORMAL'), (2, 'A', 5, 'NORMAL'),
(2, 'B', 1, 'EXECUTIVE'), (2, 'B', 2, 'EXECUTIVE'),
(2, 'B', 3, 'EXECUTIVE'), (2, 'B', 4, 'EXECUTIVE'),
(2, 'B', 5, 'EXECUTIVE'),
(2, 'C', 1, 'PREMIUM'), (2, 'C', 2, 'PREMIUM'), (2, 'C', 3, 'PREMIUM'),
(2, 'C', 4, 'PREMIUM'), (2, 'C', 5, 'PREMIUM'),
(3, 'A', 1, 'NORMAL'), (3, 'A', 2, 'NORMAL'), (3, 'A', 3, 'NORMAL'),
(3, 'A', 4, 'NORMAL'), (3, 'A', 5, 'NORMAL'),
(3, 'B', 1, 'EXECUTIVE'), (3, 'B', 2, 'EXECUTIVE'),
(3, 'B', 3, 'EXECUTIVE'), (3, 'B', 4, 'EXECUTIVE'),
(3, 'B', 5, 'EXECUTIVE'),
(3, 'C', 1, 'PREMIUM'), (3, 'C', 2, 'PREMIUM'), (3, 'C', 3, 'PREMIUM'),
(3, 'C', 4, 'PREMIUM'), (3, 'C', 5, 'PREMIUM');

INSERT INTO movie
  (movie_id, title, duration_minutes, certificate, release_date) VALUES
(1, 'Monsoon Heist', 148, 'UA', '2026-11-20'),
(2, 'Orbital Drift', 162, 'UA', '2026-11-13'),
(3, 'Tiger Cubs', 96, 'U', '2026-11-06');

INSERT INTO movie_show
  (show_id, movie_id, screen_id, show_date, start_time, language, format)
VALUES
(1, 1, 1, '2026-12-01', '09:30:00', 'Hindi', '2D'),
(2, 1, 1, '2026-12-01', '13:00:00', 'Hindi', '2D'),
(3, 1, 2, '2026-12-01', '19:15:00', 'Hindi', '2D'),
(4, 2, 2, '2026-12-01', '10:00:00', 'English', '3D'),
(5, 2, 1, '2026-12-01', '16:30:00', 'English', '3D'),
(6, 3, 2, '2026-12-01', '14:00:00', 'Hindi', '2D'),
(7, 1, 1, '2026-12-02', '10:00:00', 'Hindi', '2D'),
(8, 3, 3, '2026-12-01', '12:00:00', 'Kannada', '2D');

-- Create a show_seat row for every seat of every show.
-- NORMAL = 280, EXECUTIVE = 300, PREMIUM = 320 (as in the reference)
INSERT INTO show_seat (show_id, seat_id, price)
SELECT ms.show_id, s.seat_id,
       CASE s.seat_type
         WHEN 'PREMIUM'   THEN 320
         WHEN 'EXECUTIVE' THEN 300
         ELSE 280
       END
FROM movie_show ms
JOIN seat s ON s.screen_id = ms.screen_id;

INSERT INTO users (user_id, name, email, phone) VALUES
(1, 'Aarav Sharma', 'aarav@example.com', '9800000001'),
(2, 'Priya Nair', 'priya@example.com', '9800000002'),
(3, 'Rohan Mehta', 'rohan@example.com', NULL);

-- Booking 1: Aarav booked seats B1, B2 (seat_id 6, 7) for show 1 and paid.
INSERT INTO booking (booking_id, user_id, status, created_at) VALUES
(1, 1, 'CONFIRMED', '2026-11-28 10:00:00');

UPDATE show_seat SET status = 'BOOKED', booking_id = 1
WHERE show_id = 1 AND seat_id IN (6, 7);

INSERT INTO payment
  (payment_id, booking_id, provider_payment_id, amount, status) VALUES
(1, 1, 'pay_0001', 600.00, 'SUCCESS');

INSERT INTO webhook_event (event_id, provider_payment_id, event_type) VALUES
('evt_0001', 'pay_0001', 'payment.success');
