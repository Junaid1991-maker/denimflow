SET search_path TO denimflow;

WITH p AS (
    SELECT MAX(value) FILTER (WHERE param = 'cost_per_minute_pkr')    AS cost_min,
           MAX(value) FILTER (WHERE param = 'planned_efficiency_pct') AS eff_pct
    FROM costing_params
),
ie AS (
    SELECT style_code, SUM(sam) AS ie_sam
    FROM operations
    GROUP BY style_code
)
SELECT s.style_code,
       s.costing_sam,
       ie.ie_sam,
       ROUND(s.costing_sam * p.cost_min / (p.eff_pct / 100), 2) AS quoted_cm_pkr,
       ROUND(ie.ie_sam     * p.cost_min / (p.eff_pct / 100), 2) AS real_cm_pkr,
       ROUND((ie.ie_sam - s.costing_sam) * p.cost_min / (p.eff_pct / 100), 2) AS gap_pkr
FROM styles s
JOIN ie ON ie.style_code = s.style_code
CROSS JOIN p
ORDER BY gap_pkr;