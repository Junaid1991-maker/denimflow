SET search_path TO denimflow;
\pset pager off

WITH style_sam AS (
    SELECT style_code, SUM(sam) AS ie_sam
    FROM operations GROUP BY style_code
)
SELECT h.line_id,
       SUM(h.output_qty)                                   AS pieces,
       ROUND(100.0 * SUM(h.output_qty * s.ie_sam)
                   / SUM(h.operators_present * 60), 1)     AS efficiency_pct
FROM hourly_output h
JOIN orders o     ON o.order_id   = h.order_id
JOIN style_sam s  ON s.style_code = o.style_code
GROUP BY h.line_id
ORDER BY h.line_id;