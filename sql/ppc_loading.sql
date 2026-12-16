SET search_path TO denimflow;
\pset pager off

WITH work_days AS (
    SELECT d::date AS day
    FROM generate_series('2026-10-05'::date, '2026-11-14'::date, '1 day') AS d
    WHERE EXTRACT(DOW FROM d) <> 0
),
busy AS (
    SELECT DISTINCT line_id, prod_date
    FROM hourly_output
)
SELECT l.line_id,
       COUNT(b.prod_date)                                   AS busy_days,
       (SELECT COUNT(*) FROM work_days)                     AS available_days,
       ROUND(100.0 * COUNT(b.prod_date)
             / (SELECT COUNT(*) FROM work_days))            AS loading_pct
FROM lines l
LEFT JOIN busy b ON b.line_id = l.line_id
GROUP BY l.line_id
ORDER BY loading_pct DESC;