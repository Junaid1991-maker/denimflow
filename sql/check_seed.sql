SET search_path TO denimflow;

-- Costing SAM vs IE SAM per style
SELECT s.style_code, s.costing_sam,
       SUM(o.sam)                                                   AS ie_sam,
       ROUND((SUM(o.sam) - s.costing_sam) / s.costing_sam * 100, 1) AS gap_pct,
       COUNT(*)                                                     AS ops
FROM styles s JOIN operations o USING (style_code)
GROUP BY s.style_code, s.costing_sam
ORDER BY s.style_code;

-- Minutes of work per machine type for DF-RG01 vs machines on Line 1
SELECT o.machine_type, SUM(o.sam) AS sam_min,
       (SELECT COUNT(*) FROM machines m
        WHERE m.line_id = 1 AND m.machine_type = o.machine_type) AS on_line_1
FROM operations o
WHERE o.style_code = 'DF-RG01'
GROUP BY o.machine_type
ORDER BY sam_min DESC;