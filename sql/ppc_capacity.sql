SET search_path TO denimflow;
\pset pager off
WITH style_sam AS (
    SELECT style_code, SUM(sam) AS ie_sam
    FROM operations GROUP BY style_code
),
order_cap AS (
    SELECT lp.order_id,
           MIN(lp.start_date)                                         AS sew_start,
           SUM(FLOOR(l.planned_operators * 480 * 0.45 / s.ie_sam))    AS daily_cap
    FROM line_plan lp
    JOIN lines l      ON l.line_id    = lp.line_id
    JOIN orders o     ON o.order_id   = lp.order_id
    JOIN style_sam s  ON s.style_code = o.style_code
    GROUP BY lp.order_id
)
SELECT o.po_number,
       o.order_qty,
       c.daily_cap,
       CEIL(o.order_qty / c.daily_cap)                                AS work_days,
       c.sew_start + CEIL(CEIL(o.order_qty / c.daily_cap) * 7 / 6.0)::int AS sew_finish,
       o.ship_date - 10                                               AS sew_deadline,
       CASE WHEN c.sew_start + CEIL(CEIL(o.order_qty / c.daily_cap) * 7 / 6.0)::int
                 <= o.ship_date - 10
            THEN 'ON TIME' ELSE 'AT RISK' END                         AS verdict
FROM orders o
JOIN order_cap c ON c.order_id = o.order_id
ORDER BY o.ship_date;