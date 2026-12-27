SET search_path TO denimflow;
\pset pager off

CREATE TABLE IF NOT EXISTS suppliers (
    supplier_id     INT  PRIMARY KEY,
    supplier_name   TEXT NOT NULL UNIQUE,
    lead_time_days  INT  NOT NULL CHECK (lead_time_days > 0)
);

INSERT INTO suppliers VALUES
    (1, 'Fabric Mill A (simulated)',      30),
    (2, 'Trims Supplier B (simulated)',   14),
    (3, 'Packing Supplier C (simulated)',  7)
ON CONFLICT (supplier_id) DO NOTHING;

CREATE TABLE IF NOT EXISTS bom (
    style_code    TEXT          NOT NULL REFERENCES styles(style_code),
    item          TEXT          NOT NULL,
    supplier_id   INT           NOT NULL REFERENCES suppliers(supplier_id),
    unit          TEXT          NOT NULL,
    qty_per_pc    NUMERIC(8,3)  NOT NULL CHECK (qty_per_pc > 0),
    price_pkr     NUMERIC(10,2) NOT NULL CHECK (price_pkr >= 0),
    wastage_pct   NUMERIC(5,2)  NOT NULL DEFAULT 0 CHECK (wastage_pct >= 0),
    PRIMARY KEY (style_code, item)
);

INSERT INTO bom VALUES
    ('DF-RG01', 'Denim fabric',        1, 'metre', 1.350, 680.00, 4),
    ('DF-RG01', 'Pocketing fabric',    1, 'metre', 0.220, 220.00, 4),
    ('DF-RG01', 'Sewing thread',       2, 'metre', 280.0,   0.15, 10),
    ('DF-RG01', 'Zipper',              2, 'piece', 1,      38.00, 1),
    ('DF-RG01', 'Shank button',        2, 'piece', 1,      18.00, 1),
    ('DF-RG01', 'Rivets',              2, 'piece', 6,       5.00, 2),
    ('DF-RG01', 'Labels and patch',    2, 'set',   1,      45.00, 1),
    ('DF-RG01', 'Hangtag and packing', 3, 'set',   1,      40.00, 1),
    ('DF-RX01', 'Denim fabric',        1, 'metre', 1.480, 680.00, 4),
    ('DF-RX01', 'Pocketing fabric',    1, 'metre', 0.240, 220.00, 4),
    ('DF-RX01', 'Sewing thread',       2, 'metre', 290.0,   0.15, 10),
    ('DF-RX01', 'Zipper',              2, 'piece', 1,      38.00, 1),
    ('DF-RX01', 'Shank button',        2, 'piece', 1,      18.00, 1),
    ('DF-RX01', 'Rivets',              2, 'piece', 6,       5.00, 2),
    ('DF-RX01', 'Labels and patch',    2, 'set',   1,      45.00, 1),
    ('DF-RX01', 'Hangtag and packing', 3, 'set',   1,      40.00, 1)
ON CONFLICT (style_code, item) DO NOTHING;

CREATE OR REPLACE VIEW v_material_cost AS
SELECT style_code, item,
       ROUND(qty_per_pc * price_pkr * (1 + wastage_pct / 100), 2) AS cost_pkr
FROM bom;

SELECT item,
       SUM(cost_pkr) FILTER (WHERE style_code = 'DF-RG01') AS rg01,
       SUM(cost_pkr) FILTER (WHERE style_code = 'DF-RX01') AS rx01
FROM v_material_cost
GROUP BY ROLLUP (item)
ORDER BY rg01;