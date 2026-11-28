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

-- 2 rows x 5 seats in every screen. Row A = CLASSIC, row B = RECLINER.
-- Screen 1 gets seat_id 1-10, screen 2 gets 11-20, screen 3 gets 21-30.
INSERT INTO seat (screen_id, row_label, seat_number, seat_type) VALUES
(1, 'A', 1, 'CLASSIC'), (1, 'A', 2, 'CLASSIC'), (1, 'A', 3, 'CLASSIC'),
(1, 'A', 4, 'CLASSIC'), (1, 'A', 5, 'CLASSIC'),
(1, 'B', 1, 'RECLINER'), (1, 'B', 2, 'RECLINER'), (1, 'B', 3, 'RECLINER'),
(1, 'B', 4, 'RECLINER'), (1, 'B', 5, 'RECLINER'),
(2, 'A', 1, 'CLASSIC'), (2, 'A', 2, 'CLASSIC'), (2, 'A', 3, 'CLASSIC'),
(2, 'A', 4, 'CLASSIC'), (2, 'A', 5, 'CLASSIC'),
(2, 'B', 1, 'RECLINER'), (2, 'B', 2, 'RECLINER'), (2, 'B', 3, 'RECLINER'),
(2, 'B', 4, 'RECLINER'), (2, 'B', 5, 'RECLINER'),
(3, 'A', 1, 'CLASSIC'), (3, 'A', 2, 'CLASSIC'), (3, 'A', 3, 'CLASSIC'),
(3, 'A', 4, 'CLASSIC'), (3, 'A', 5, 'CLASSIC'),
(3, 'B', 1, 'RECLINER'), (3, 'B', 2, 'RECLINER'), (3, 'B', 3, 'RECLINER'),
(3, 'B', 4, 'RECLINER'), (3, 'B', 5, 'RECLINER');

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
-- CLASSIC = 200, RECLINER = 450
INSERT INTO show_seat (show_id, seat_id, price)
SELECT ms.show_id, s.seat_id,
       CASE WHEN s.seat_type = 'RECLINER' THEN 450 ELSE 200 END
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
(1, 1, 'pay_0001', 900.00, 'SUCCESS');

INSERT INTO webhook_event (event_id, provider_payment_id, event_type) VALUES
('evt_0001', 'pay_0001', 'payment.success');
