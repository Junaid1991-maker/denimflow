SET search_path TO denimflow;
\pset pager off

SELECT h.line_id,
       COUNT(*)                                                    AS hours_logged,
       ROUND(AVG(h.operators_present))                             AS avg_operators,
       ROUND(AVG(h.output_qty))                                    AS avg_pcs_hr,
       ROUND(AVG(h.output_qty::numeric / h.operators_present), 2)  AS pcs_per_op_hr,
       ROUND(100 * AVG(h.output_qty::numeric / h.operators_present) / 2.94) AS pct_of_balanced,
       ROUND(100 * AVG(h.output_qty::numeric / h.operators_present) / 4.33) AS pct_of_takt
FROM hourly_output h
JOIN orders o ON o.order_id = h.order_id
WHERE o.style_code = 'DF-RG01'
GROUP BY h.line_id
ORDER BY pcs_per_op_hr DESC;