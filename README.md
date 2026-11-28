# BookMyShow Ticket Booking: Database Design

This is my database design for a movie ticket booking app like BookMyShow. A user picks a theatre and a date, sees the shows with their timings, picks seats and pays.

## Files

| File | What it has |
|---|---|
| [sql/schema.sql](sql/schema.sql) | P1: creates all the tables |
| [sql/sample_data.sql](sql/sample_data.sql) | P1: sample rows for every table |
| [sql/booking_flow.sql](sql/booking_flow.sql) | P1: how seats are held, booked and paid for without double booking |
| [sql/p2_query.sql](sql/p2_query.sql) | P2: all shows at a theatre on a date |
| [docs/submission.pdf](docs/submission.pdf) | The full submission doc: all tables, attributes, example rows, and the P1 and P2 SQL |

Run the files in this order on MySQL 8: `schema.sql`, `sample_data.sql`, `booking_flow.sql`, `p2_query.sql`.

## Reference UI

**Showtimes page:** a 7-date picker, then each theatre with its show timings for the selected date.

![BookMyShow showtimes page with date picker](docs/images/reference-showtimes.png)

**Seat map:** the seats of one show, grouped into price sections, with sold seats greyed out.

![BookMyShow seat map for one show](docs/images/reference-seat-map.png)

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

## P1: Entities and tables

How the main entities connect:

```
city ── theatre ── screen ── seat
                     │
movie ────────── movie_show ── show_seat ── booking ── users
                                              │
                                           payment     webhook_event
```

### city
| Column | Type | Notes |
|---|---|---|
| city_id | INT | Primary key |
| name | VARCHAR | |
| state | VARCHAR | |

| city_id | name | state |
|---|---|---|
| 1 | Mumbai | Maharashtra |
| 2 | Bengaluru | Karnataka |

### theatre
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

### screen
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

### seat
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

### movie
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

### movie_show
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

### users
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

### booking
| Column | Type | Notes |
|---|---|---|
| booking_id | INT | Primary key |
| user_id | INT | Foreign key to users |
| status | ENUM | PENDING, CONFIRMED, CANCELLED |
| created_at | DATETIME | |

| booking_id | user_id | status | created_at |
|---|---|---|---|
| 1 | 1 | CONFIRMED | 2026-11-28 10:00 |

### show_seat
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

### payment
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

### webhook_event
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

## Normalisation

- **1NF:** every column holds a single value and every table has a primary key. For example, seats are rows in their own table instead of a list inside the screen table.
- **2NF:** in `show_seat`, the only table with a two-column key, `price`, `status`, `booking_id` and `hold_expires_at` depend on the whole key (show + seat), not on just one part of it.
- **3NF:** no column depends on another non-key column. For example, the theatre's city name is not copied into `theatre`; only `city_id` is stored.
- **BCNF:** in every table, the only things that decide other columns are the primary key or a unique key. In `movie_show`, those are `show_id` and `(screen_id, show_date, start_time)`.

## How double booking is prevented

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

## P2: Shows at a theatre on a date

```sql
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
```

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
