SET search_path TO denimflow;

-- Costing SAM vs IE SAM per style
SELECT s.style_code, s.costing_sam,
       SUM(o.sam)                                                   AS ie_sam,
       ROUND((SUM(o.sam) - s.costing_sam) / s.costing_sam * 100, 1) AS gap_pct,
       COUNT(*)                                                     AS ops
FROM styles s JOIN operations o USING (style_code)
GROUP BY s.style_code, s.costing_sam
ORDER BY s.style_code;