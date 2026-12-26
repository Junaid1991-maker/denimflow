SET search_path TO denimflow;
\pset pager off

INSERT INTO costing_params (param, value, note) VALUES
    ('rework_min_per_defect',  4.00, 'Assumption: minutes to open and re-sew one defect'),
    ('rewash_cost_pkr',       60.00, 'Assumption: re-wash cost per jean'),
    ('sorting_cost_pkr',       6.00, 'Assumption: 100% sorting per jean after an AQL fail')
ON CONFLICT (param) DO NOTHING;

CREATE OR REPLACE VIEW v_copq AS
WITH p AS (
    SELECT MAX(value) FILTER (WHERE param = 'cost_per_minute_pkr')    AS cpm,
           MAX(value) FILTER (WHERE param = 'rework_min_per_defect')  AS rework_min,
           MAX(value) FILTER (WHERE param = 'rewash_cost_pkr')        AS rewash,
           MAX(value) FILTER (WHERE param = 'sorting_cost_pkr')       AS sorting
    FROM costing_params
),
sewn AS (
    SELECT line_id, SUM(output_qty) AS pcs
    FROM hourly_output GROUP BY line_id
),
qc AS (
    SELECT line_id, 1.0 * SUM(defects_found) / SUM(pieces_checked) AS defect_rate
    FROM inline_qc GROUP BY line_id
)
SELECT 'Sewing rework' AS category, 'Line ' || s.line_id AS source,
       ROUND(s.pcs * q.defect_rate * p.rework_min * p.cpm) AS cost_pkr
FROM sewn s JOIN qc q ON q.line_id = s.line_id CROSS JOIN p
UNION ALL
SELECT 'Re-wash', w.wash_machine,
       ROUND(SUM(w.pieces) * MAX(p.rewash))
FROM wash_batches w CROSS JOIN p
WHERE NOT w.right_first_time
GROUP BY w.wash_machine
UNION ALL
SELECT 'AQL sorting', o.po_number,
       ROUND(o.order_qty * p.sorting)
FROM final_inspections f
JOIN orders o   ON o.order_id = f.order_id
JOIN aql_plan a ON o.order_qty BETWEEN a.lot_min AND a.lot_max
CROSS JOIN p
WHERE f.major_defects > a.accept_max;

\echo '--- Cost of poor quality by type (PKR) ---'
SELECT COALESCE(category, 'TOTAL') AS category, SUM(cost_pkr) AS cost_pkr
FROM v_copq
GROUP BY ROLLUP (category)
ORDER BY cost_pkr;

\echo '--- Pareto: where the money goes ---'
SELECT category, source, cost_pkr,
       ROUND(100.0 * SUM(cost_pkr) OVER (ORDER BY cost_pkr DESC, source)
             / SUM(cost_pkr) OVER (), 1) AS running_pct
FROM v_copq
ORDER BY cost_pkr DESC, source;