SET search_path TO denimflow;
\pset pager off

SELECT o.po_number,
       o.order_qty,
       SUM(h.output_qty)                         AS sewn_qty,
       MIN(h.prod_date)                          AS actual_start,
       MAX(h.prod_date)                          AS actual_finish,
       o.ship_date - 10                          AS sew_deadline,
       (o.ship_date - 10) - MAX(h.prod_date)     AS days_spare,
       CASE WHEN MAX(h.prod_date) <= o.ship_date - 10
            THEN 'ON TIME' ELSE 'LATE' END       AS verdict
FROM orders o
JOIN hourly_output h ON h.order_id = o.order_id
GROUP BY o.order_id, o.po_number, o.order_qty, o.ship_date
ORDER BY o.ship_date;