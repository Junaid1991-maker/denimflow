SET search_path TO denimflow;
\pset pager off

INSERT INTO costing_params (param, value, note) VALUES
    ('cut_finish_pkr', 120.00, 'ASSUMPTION: cutting, finishing and packing labour per jean'),
    ('overhead_pct',    20.00, 'ASSUMPTION: overhead, freight and finance, % of selling price')
ON CONFLICT (param) DO NOTHING;

CREATE TABLE IF NOT EXISTS wash_costs (
    style_code  TEXT          PRIMARY KEY REFERENCES styles(style_code),
    cost_pkr    NUMERIC(10,2) NOT NULL CHECK (cost_pkr >= 0)
);

INSERT INTO wash_costs VALUES
    ('DF-RG01', 200.00),
    ('DF-RX01', 320.00)
ON CONFLICT (style_code) DO NOTHING;

CREATE OR REPLACE VIEW v_unit_profit AS
WITH p AS (
    SELECT MAX(value) FILTER (WHERE param = 'cost_per_minute_pkr')     AS cpm,
           MAX(value) FILTER (WHERE param = 'planned_efficiency_pct')  AS eff,
           MAX(value) FILTER (WHERE param = 'selling_price_pkr')       AS price,
           MAX(value) FILTER (WHERE param = 'cut_finish_pkr')          AS cut_finish,
           MAX(value) FILTER (WHERE param = 'overhead_pct')            AS oh_pct
    FROM costing_params
),
mat AS (
    SELECT style_code, SUM(cost_pkr) AS material
    FROM v_material_cost GROUP BY style_code
),
ie AS (
    SELECT style_code, SUM(sam) AS ie_sam
    FROM operations GROUP BY style_code
),
c AS (
    SELECT s.style_code, p.price, mat.material,
           ROUND(ie.ie_sam     * p.cpm / (p.eff / 100), 2)  AS sewing,
           ROUND(s.costing_sam * p.cpm / (p.eff / 100), 2)  AS quoted_sewing,
           w.cost_pkr                                       AS washing,
           p.cut_finish,
           ROUND(p.price * p.oh_pct / 100, 2)               AS overhead
    FROM styles s
    JOIN mat          ON mat.style_code = s.style_code
    JOIN ie           ON ie.style_code  = s.style_code
    JOIN wash_costs w ON w.style_code   = s.style_code
    CROSS JOIN p
)
SELECT *,
       material + sewing + washing + cut_finish + overhead                  AS total_cost,
       price - (material + quoted_sewing + washing + cut_finish + overhead) AS planned_profit,
       price - (material + sewing + washing + cut_finish + overhead)        AS real_profit
FROM c;

\echo '--- Cost of one jean (PKR) ---'
SELECT style_code AS style, material, sewing, washing, cut_finish, overhead, total_cost
FROM v_unit_profit
ORDER BY style_code;

\echo '--- Profit on one jean (PKR) ---'
SELECT style_code AS style, price, total_cost, planned_profit, real_profit,
       ROUND(100 * real_profit / price, 1) AS margin_pct
FROM v_unit_profit
ORDER BY style_code;