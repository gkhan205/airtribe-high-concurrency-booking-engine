# Overview

This document is the submission for the BookMyShow ticket booking assignment. It covers:

- **P1:** every table with its attributes and a few example rows, how the tables meet 1NF, 2NF, 3NF and BCNF, how seats are locked so they can't be double booked, and the SQL that creates the tables and loads the sample data.
- **P2:** the SQL query that lists all shows at a theatre on a given date with their show timings, and its output on the sample data.

All SQL runs directly on MySQL 8. Run the files in this order: `schema.sql`, `sample_data.sql`, `booking_flow.sql`, `p2_query.sql`.

# Reference UI

**Showtimes page:** a 7-date picker, then each theatre with its show timings for the selected date.

![BookMyShow showtimes page with date picker](images/reference-showtimes.png)

**Seat map:** the seats of one show, grouped into price sections, with sold seats greyed out.

![BookMyShow seat map for one show](images/reference-seat-map.png)

How the screens map to the tables:

| On screen | Table / column |
|---|---|
| Movie name, runtime, certificate (UA13+) | `movie` |
| Date picker (SAT 28 ... FRI 04) | `movie_show.show_date` |
| Theatre name (Cinepolis: Seasons Mall, Pune) | `theatre`, `city` |
| Show timings (10:30 PM, 11:45 PM) | `movie_show.start_time` (this is the P2 query) |
| Hindi - 2D | `movie_show.language`, `movie_show.format` |
| Seat rows A-J and seat numbers | `seat.row_label`, `seat.seat_number` |
| Price sections (₹320 PREMIUM, ₹300 EXECUTIVE, ₹280 NORMAL) | `seat.seat_type` and `show_seat.price` |
| Available / Sold / Selected seat | `show_seat.status` (AVAILABLE / BOOKED / HELD) |

# P1: Tables, attributes and example rows

How the main entities connect:

```
city ── theatre ── screen ── seat
                     │
movie ────────── movie_show ── show_seat ── booking ── users
                                              │
                                           payment     webhook_event
```

## city
| Column | Type | Notes |
|---|---|---|
| city_id | INT | Primary key |
| name | VARCHAR | |
| state | VARCHAR | |

| city_id | name | state |
|---|---|---|
| 1 | Mumbai | Maharashtra |
| 2 | Bengaluru | Karnataka |

## theatre
| Column | Type | Notes |
|---|---|---|
| theatre_id | INT | Primary key |
| city_id | INT | Foreign key to city |
| name | VARCHAR | |
| address | VARCHAR | |

| theatre_id | city_id | name | address |
|---|---|---|---|
| 1 | 1 | Galaxy Cinemas Lower Parel | Senapati Bapat Marg, Lower Parel, Mumbai |
| 2 | 2 | Orion Multiplex Koramangala | 80 Feet Road, Koramangala, Bengaluru |

## screen
A theatre has many screens.

| Column | Type | Notes |
|---|---|---|
| screen_id | INT | Primary key |
| theatre_id | INT | Foreign key to theatre |
| name | VARCHAR | Audi 1, Audi 2 |

| screen_id | theatre_id | name |
|---|---|---|
| 1 | 1 | Audi 1 |
| 2 | 1 | Audi 2 |
| 3 | 2 | Audi 1 |

## seat
The physical seats in a screen.

| Column | Type | Notes |
|---|---|---|
| seat_id | INT | Primary key |
| screen_id | INT | Foreign key to screen |
| row_label | CHAR | A, B, ... |
| seat_number | INT | |
| seat_type | ENUM | NORMAL, EXECUTIVE, PREMIUM |

| seat_id | screen_id | row_label | seat_number | seat_type |
|---|---|---|---|---|
| 1 | 1 | A | 1 | NORMAL |
| 6 | 1 | B | 1 | EXECUTIVE |
| 11 | 1 | C | 1 | PREMIUM |

## movie
| Column | Type | Notes |
|---|---|---|
| movie_id | INT | Primary key |
| title | VARCHAR | |
| duration_minutes | INT | |
| certificate | VARCHAR | U, UA, A |
| release_date | DATE | |

| movie_id | title | duration_minutes | certificate | release_date |
|---|---|---|---|---|
| 1 | Monsoon Heist | 148 | UA | 2026-11-20 |
| 2 | Orbital Drift | 162 | UA | 2026-11-13 |
| 3 | Tiger Cubs | 96 | U | 2026-11-06 |

## movie_show
One show is one movie on one screen at a date and time. The table is called `movie_show` because `SHOW` is a reserved word in MySQL.

| Column | Type | Notes |
|---|---|---|
| show_id | INT | Primary key |
| movie_id | INT | Foreign key to movie |
| screen_id | INT | Foreign key to screen |
| show_date | DATE | |
| start_time | TIME | |
| language | VARCHAR | Hindi, English |
| format | VARCHAR | 2D, 3D, IMAX |

`(screen_id, show_date, start_time)` is unique, so a screen can't have two shows at the same time.

| show_id | movie_id | screen_id | show_date | start_time | language | format |
|---|---|---|---|---|---|---|
| 1 | 1 | 1 | 2026-12-01 | 09:30 | Hindi | 2D |
| 4 | 2 | 2 | 2026-12-01 | 10:00 | English | 3D |

## users
| Column | Type | Notes |
|---|---|---|
| user_id | INT | Primary key |
| name | VARCHAR | |
| email | VARCHAR | Unique |
| phone | VARCHAR | |

| user_id | name | email | phone |
|---|---|---|---|
| 1 | Aarav Sharma | aarav@example.com | 9800000001 |
| 2 | Priya Nair | priya@example.com | 9800000002 |

## booking
| Column | Type | Notes |
|---|---|---|
| booking_id | INT | Primary key |
| user_id | INT | Foreign key to users |
| status | ENUM | PENDING, CONFIRMED, CANCELLED |
| created_at | DATETIME | |

| booking_id | user_id | status | created_at |
|---|---|---|---|
| 1 | 1 | CONFIRMED | 2026-11-28 10:00 |

## show_seat
There is one row for every seat in every show. This is the table that stops double booking.

| Column | Type | Notes |
|---|---|---|
| show_id | INT | Primary key (part 1), foreign key to movie_show |
| seat_id | INT | Primary key (part 2), foreign key to seat |
| price | DECIMAL | |
| status | ENUM | AVAILABLE, HELD, BOOKED |
| booking_id | INT | Foreign key to booking (empty if nobody has the seat) |
| hold_expires_at | DATETIME | When a HELD seat becomes free again |

| show_id | seat_id | price | status | booking_id | hold_expires_at |
|---|---|---|---|---|---|
| 1 | 6 | 300.00 | BOOKED | 1 | NULL |
| 1 | 7 | 300.00 | BOOKED | 1 | NULL |
| 1 | 1 | 280.00 | AVAILABLE | NULL | NULL |

## payment
| Column | Type | Notes |
|---|---|---|
| payment_id | INT | Primary key |
| booking_id | INT | Foreign key to booking |
| provider_payment_id | VARCHAR | ID from the payment gateway, unique |
| amount | DECIMAL | |
| status | ENUM | PENDING, SUCCESS, FAILED |
| created_at | DATETIME | |

| payment_id | booking_id | provider_payment_id | amount | status |
|---|---|---|---|---|
| 1 | 1 | pay_0001 | 600.00 | SUCCESS |

## webhook_event
Every webhook the payment gateway sends us.

| Column | Type | Notes |
|---|---|---|
| event_id | VARCHAR | Primary key |
| provider_payment_id | VARCHAR | |
| event_type | VARCHAR | payment.success, payment.failed |
| received_at | DATETIME | |

| event_id | provider_payment_id | event_type |
|---|---|---|
| evt_0001 | pay_0001 | payment.success |

# P1: Normalisation

- **1NF:** every column holds a single value and every table has a primary key. For example, seats are rows in their own table instead of a list inside the screen table.
- **2NF:** in `show_seat`, the only table with a two-column key, `price`, `status`, `booking_id` and `hold_expires_at` depend on the whole key (show + seat), not on just one part of it.
- **3NF:** no column depends on another non-key column. For example, the theatre's city name is not copied into `theatre`; only `city_id` is stored.
- **BCNF:** in every table, the only things that decide other columns are the primary key or a unique key. In `movie_show`, those are `show_id` and `(screen_id, show_date, start_time)`.

# P1: Locking strategy (no double booking)

**1. Holding seats.** When a user picks seats, a single `UPDATE` takes them only if they are free:

```sql
UPDATE show_seat
SET status = 'HELD',
    booking_id = ?,
    hold_expires_at = NOW() + INTERVAL 10 MINUTE
WHERE show_id = ? AND seat_id IN (?, ?)
  AND (status = 'AVAILABLE'
       OR (status = 'HELD' AND hold_expires_at < NOW()));
```

MySQL locks each row while it updates it. If two users try to take the same seat at the same moment, the second one waits for the first. When it's the second user's turn, the seat is no longer `AVAILABLE`, so their update changes 0 rows. The app checks `ROW_COUNT()`: if it's less than the number of seats asked for, the app rolls back. A user gets all the seats they picked or none of them.

This is **optimistic locking**: we don't lock anything while the user is looking at the seat map, and the `WHERE` condition checks the seat is still free at the moment we write. The other option is **pessimistic locking**: run `SELECT ... FOR UPDATE` on the seats first, then update them. That is safer when many people fight over the same seats, but users have to wait in line for the lock.

**2. Holds expire on their own.** A held seat has `hold_expires_at`. If the user doesn't pay in 10 minutes, the `WHERE` condition above treats the seat as free again. A cron job (Step 5 in `booking_flow.sql`) also resets expired seats to `AVAILABLE`, but booking still works even if that job doesn't run.

**3. Payment webhooks are only processed once.** Payment gateways often send the same webhook more than once. `webhook_event.event_id` is the primary key, so:

```sql
INSERT IGNORE INTO webhook_event (event_id, provider_payment_id, event_type)
VALUES (?, ?, ?);
```

returns `ROW_COUNT() = 1` the first time, and the app processes the payment. On a repeat it returns `0`, and the app skips it. When confirming seats, the app also checks `booking_id`, so a payment can only confirm seats its own booking is still holding.

# P1 SQL: create tables (schema.sql)

```sql
-- BookMyShow ticket booking - table creation (P1)
-- Works on MySQL 8

CREATE DATABASE IF NOT EXISTS bookmyshow;
USE bookmyshow;

DROP TABLE IF EXISTS webhook_event;
DROP TABLE IF EXISTS payment;
DROP TABLE IF EXISTS show_seat;
DROP TABLE IF EXISTS booking;
DROP TABLE IF EXISTS users;
DROP TABLE IF EXISTS movie_show;
DROP TABLE IF EXISTS movie;
DROP TABLE IF EXISTS seat;
DROP TABLE IF EXISTS screen;
DROP TABLE IF EXISTS theatre;
DROP TABLE IF EXISTS city;

CREATE TABLE city (
  city_id INT AUTO_INCREMENT PRIMARY KEY,
  name    VARCHAR(100) NOT NULL,
  state   VARCHAR(100) NOT NULL
);

CREATE TABLE theatre (
  theatre_id INT AUTO_INCREMENT PRIMARY KEY,
  city_id    INT NOT NULL,
  name       VARCHAR(150) NOT NULL,
  address    VARCHAR(255) NOT NULL,
  FOREIGN KEY (city_id) REFERENCES city(city_id)
);

-- A theatre has many screens (Audi 1, Audi 2, ...)
CREATE TABLE screen (
  screen_id  INT AUTO_INCREMENT PRIMARY KEY,
  theatre_id INT NOT NULL,
  name       VARCHAR(50) NOT NULL,
  FOREIGN KEY (theatre_id) REFERENCES theatre(theatre_id),
  INDEX idx_screen_theatre (theatre_id)
);

-- The physical seats inside a screen
CREATE TABLE seat (
  seat_id     INT AUTO_INCREMENT PRIMARY KEY,
  screen_id   INT NOT NULL,
  row_label   CHAR(1) NOT NULL,
  seat_number INT NOT NULL,
  seat_type   ENUM('NORMAL', 'EXECUTIVE', 'PREMIUM') NOT NULL,
  FOREIGN KEY (screen_id) REFERENCES screen(screen_id),
  UNIQUE (screen_id, row_label, seat_number)
);

CREATE TABLE movie (
  movie_id         INT AUTO_INCREMENT PRIMARY KEY,
  title            VARCHAR(200) NOT NULL,
  duration_minutes INT NOT NULL,
  certificate      VARCHAR(10) NOT NULL,   -- U, UA, A
  release_date     DATE NOT NULL
);

-- One show = one movie playing on one screen at one date and time.
-- Named movie_show because SHOW is a reserved word in MySQL.
CREATE TABLE movie_show (
  show_id    INT AUTO_INCREMENT PRIMARY KEY,
  movie_id   INT NOT NULL,
  screen_id  INT NOT NULL,
  show_date  DATE NOT NULL,
  start_time TIME NOT NULL,
  language   VARCHAR(30) NOT NULL,
  format     VARCHAR(20) NOT NULL,        -- 2D, 3D, IMAX
  FOREIGN KEY (movie_id)  REFERENCES movie(movie_id),
  FOREIGN KEY (screen_id) REFERENCES screen(screen_id),
  -- a screen can't run two shows at the same time
  UNIQUE (screen_id, show_date, start_time)
);

CREATE TABLE users (
  user_id INT AUTO_INCREMENT PRIMARY KEY,
  name    VARCHAR(100) NOT NULL,
  email   VARCHAR(150) NOT NULL UNIQUE,
  phone   VARCHAR(15)
);

CREATE TABLE booking (
  booking_id INT AUTO_INCREMENT PRIMARY KEY,
  user_id    INT NOT NULL,
  status     ENUM('PENDING', 'CONFIRMED', 'CANCELLED')
             NOT NULL DEFAULT 'PENDING',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(user_id)
);

-- One row for every seat in every show. This is the row we lock when booking.
-- PRIMARY KEY (show_id, seat_id) means a seat can only exist once per show,
-- so it can never be sold twice.
CREATE TABLE show_seat (
  show_id         INT NOT NULL,
  seat_id         INT NOT NULL,
  price           DECIMAL(8,2) NOT NULL,
  status          ENUM('AVAILABLE', 'HELD', 'BOOKED')
                  NOT NULL DEFAULT 'AVAILABLE',
  booking_id      INT NULL,       -- booking holding / owning the seat
  hold_expires_at DATETIME NULL,  -- when a HELD seat is released
  PRIMARY KEY (show_id, seat_id),
  FOREIGN KEY (show_id)    REFERENCES movie_show(show_id),
  FOREIGN KEY (seat_id)    REFERENCES seat(seat_id),
  FOREIGN KEY (booking_id) REFERENCES booking(booking_id)
);

CREATE TABLE payment (
  payment_id          INT AUTO_INCREMENT PRIMARY KEY,
  booking_id          INT NOT NULL,
  provider_payment_id VARCHAR(100) NOT NULL UNIQUE,  -- gateway's id
  amount              DECIMAL(8,2) NOT NULL,
  status              ENUM('PENDING', 'SUCCESS', 'FAILED')
                      NOT NULL DEFAULT 'PENDING',
  created_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (booking_id) REFERENCES booking(booking_id)
);

-- Every webhook the payment gateway sends us. event_id is the primary key,
-- so if the gateway sends the same event twice we can skip it.
CREATE TABLE webhook_event (
  event_id            VARCHAR(100) PRIMARY KEY,
  provider_payment_id VARCHAR(100) NOT NULL,
  event_type          VARCHAR(50) NOT NULL,  -- payment.success / failed
  received_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);
```

# P1 SQL: sample data (sample_data.sql)

```sql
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
```

# P1 SQL: booking flow (booking_flow.sql)

```sql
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
VALUES (@priya_booking, 'pay_0002', 560.00);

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
```

# P2: Shows at a theatre on a date

## P2 SQL (p2_query.sql)

```sql
-- P2: List all shows at a given theatre on a given date, with show timings.
-- Run after schema.sql and sample_data.sql.
USE bookmyshow;

-- Example: theatre 1 (Galaxy Cinemas Lower Parel) on 2026-12-01
SELECT m.title,
       m.certificate,
       ms.language,
       ms.format,
       sc.name AS screen,
       TIME_FORMAT(ms.start_time, '%h:%i %p') AS show_time
FROM movie_show ms
JOIN screen sc ON sc.screen_id = ms.screen_id
JOIN movie m   ON m.movie_id   = ms.movie_id
WHERE sc.theatre_id = 1
  AND ms.show_date  = '2026-12-01'
ORDER BY m.title, ms.start_time;

-- Same result grouped like the app screen:
-- one row per movie, all timings together.
SELECT m.title,
       ms.language,
       ms.format,
       GROUP_CONCAT(TIME_FORMAT(ms.start_time, '%h:%i %p')
                    ORDER BY ms.start_time SEPARATOR ', ') AS show_timings
FROM movie_show ms
JOIN screen sc ON sc.screen_id = ms.screen_id
JOIN movie m   ON m.movie_id   = ms.movie_id
WHERE sc.theatre_id = 1
  AND ms.show_date  = '2026-12-01'
GROUP BY m.title, ms.language, ms.format
ORDER BY m.title;
```

## P2 output on the sample data
Result for theatre 1 on 2026-12-01:

| title | certificate | language | format | screen | show_time |
|---|---|---|---|---|---|
| Monsoon Heist | UA | Hindi | 2D | Audi 1 | 09:30 AM |
| Monsoon Heist | UA | Hindi | 2D | Audi 1 | 01:00 PM |
| Monsoon Heist | UA | Hindi | 2D | Audi 2 | 07:15 PM |
| Orbital Drift | UA | English | 3D | Audi 2 | 10:00 AM |
| Orbital Drift | UA | English | 3D | Audi 1 | 04:30 PM |
| Tiger Cubs | U | Hindi | 2D | Audi 2 | 02:00 PM |

`p2_query.sql` also has a grouped version that looks like the app screen:

| title | language | format | show_timings |
|---|---|---|---|
| Monsoon Heist | Hindi | 2D | 09:30 AM, 01:00 PM, 07:15 PM |
| Orbital Drift | English | 3D | 10:00 AM, 04:30 PM |
| Tiger Cubs | Hindi | 2D | 02:00 PM |

The unique key on `(screen_id, show_date, start_time)` also works as an index for this query, so MySQL can find a screen's shows for a date quickly.
