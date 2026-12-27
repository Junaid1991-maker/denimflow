SET search_path TO denimflow;
\pset pager off

INSERT INTO bom VALUES
    ('DF-SL01', 'Denim fabric',        1, 'metre', 1.300, 720.00, 4),
    ('DF-SL01', 'Pocketing fabric',    1, 'metre', 0.210, 220.00, 4),
    ('DF-SL01', 'Sewing thread',       2, 'metre', 275.0,   0.15, 10),
    ('DF-SK01', 'Denim fabric',        1, 'metre', 1.250, 760.00, 4),
    ('DF-SK01', 'Pocketing fabric',    1, 'metre', 0.200, 220.00, 4),
    ('DF-SK01', 'Sewing thread',       2, 'metre', 270.0,   0.15, 10)
ON CONFLICT (style_code, item) DO NOTHING;

INSERT INTO bom
SELECT s.style_code, b.item, b.supplier_id, b.unit, b.qty_per_pc, b.price_pkr, b.wastage_pct
FROM bom b
CROSS JOIN (VALUES ('DF-SL01'), ('DF-SK01')) AS s(style_code)
WHERE b.style_code = 'DF-RG01'
ON CONFLICT (style_code, item) DO NOTHING;

INSERT INTO wash_costs VALUES
    ('DF-SL01', 220.00),
    ('DF-SK01', 230.00)
ON CONFLICT (style_code) DO NOTHING;

CREATE OR REPLACE VIEW v_order_copq AS
WITH d AS (
    SELECT h.order_id, q.line_id, SUM(q.defects_found) AS defects
    FROM inline_qc q
    JOIN hourly_output h ON h.prod_date = q.qc_date
                        AND h.hour_no   = q.hour_no
                        AND h.line_id   = q.line_id
    GROUP BY h.order_id, q.line_id
),
rework AS (
    SELECT d.order_id,
           SUM(c.cost_pkr * d.defects / t.line_defects) AS cost
    FROM d
    JOIN (SELECT line_id, SUM(defects) AS line_defects
          FROM d GROUP BY line_id) t ON t.line_id = d.line_id
    JOIN v_copq c ON c.source = 'Line ' || d.line_id
    GROUP BY d.order_id
),
rewash AS (
    SELECT w.order_id, SUM(w.pieces) * MAX(p.value) AS cost
    FROM wash_batches w
    JOIN costing_params p ON p.param = 'rewash_cost_pkr'
    WHERE NOT w.right_first_time
    GROUP BY w.order_id
)
SELECT o.order_id,
       ROUND(COALESCE(r.cost, 0))     AS rework,
       ROUND(COALESCE(w.cost, 0))     AS rewash,
       ROUND(COALESCE(a.cost_pkr, 0)) AS sorting
FROM orders o
LEFT JOIN rework r ON r.order_id = o.order_id
LEFT JOIN rewash w ON w.order_id = o.order_id
LEFT JOIN v_copq a ON a.category = 'AQL sorting' AND a.source = o.po_number;

CREATE OR REPLACE VIEW v_order_profit AS
SELECT o.po_number, o.style_code, o.order_qty,
       o.order_qty * u.price                   AS sales,
       o.order_qty * u.real_profit             AS profit_before,
       q.rework + q.rewash + q.sorting         AS copq,
       o.order_qty * u.real_profit
         - (q.rework + q.rewash + q.sorting)   AS final_profit
FROM orders o
JOIN v_unit_profit u ON u.style_code = o.style_code
JOIN v_order_copq  q ON q.order_id   = o.order_id;

\echo '--- Profit per order (PKR) ---'
SELECT COALESCE(po_number, 'TOTAL')                     AS po,
       SUM(order_qty)                                   AS qty,
       ROUND(SUM(profit_before))                        AS profit_before,
       SUM(copq)                                        AS copq,
       ROUND(SUM(final_profit))                         AS final_profit,
       ROUND(100 * SUM(final_profit) / SUM(sales), 1)   AS margin_pct,
       ROUND(SUM(copq) / SUM(order_qty), 2)             AS copq_per_jean
FROM v_order_profit
GROUP BY ROLLUP (po_number)
ORDER BY GROUPING(po_number), final_profit DESC;