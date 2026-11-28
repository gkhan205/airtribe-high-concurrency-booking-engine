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
