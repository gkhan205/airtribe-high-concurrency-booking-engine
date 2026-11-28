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
