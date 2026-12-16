SET search_path TO denimflow;
\pset pager off

WITH milestones (step_no, milestone, days_before_ship) AS (
    VALUES (1, 'Fabric in-house', 35),
           (2, 'Cutting start',   30),
           (3, 'Sewing start',    25),
           (4, 'Sewing finish',   10),
           (5, 'Wash finish',      5),
           (6, 'Ship',             0)
),
actual AS (
    SELECT order_id,
           MIN(prod_date) AS sew_start,
           MAX(prod_date) AS sew_finish
    FROM hourly_output
    GROUP BY order_id
)
SELECT o.po_number,
       m.milestone,
       o.ship_date - m.days_before_ship                 AS target_date,
       CASE m.step_no WHEN 3 THEN a.sew_start
                      WHEN 4 THEN a.sew_finish END      AS actual_date,
       CASE
           WHEN m.step_no NOT IN (3, 4)                 THEN 'no data yet'
           WHEN CASE m.step_no WHEN 3 THEN a.sew_start ELSE a.sew_finish END
                <= o.ship_date - m.days_before_ship     THEN 'ON TRACK'
           ELSE 'DELAYED'
       END                                              AS status
FROM orders o
CROSS JOIN milestones m
LEFT JOIN actual a ON a.order_id = o.order_id
WHERE o.po_number IN ('NW-24017', 'BB-7790')
ORDER BY o.po_number, m.step_no;