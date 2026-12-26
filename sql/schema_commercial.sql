SET search_path TO denimflow;

CREATE TABLE IF NOT EXISTS costing_params (
    param  TEXT PRIMARY KEY,
    value  NUMERIC(10,2) NOT NULL CHECK (value >= 0),
    note   TEXT NOT NULL
);

INSERT INTO costing_params (param, value, note) VALUES
    ('cost_per_minute_pkr',     8.00, 'ASSUMPTION: sewing cost per operator minute'),
    ('planned_efficiency_pct', 45.00, 'From Week 3: 45% plan was within 2 days')
ON CONFLICT (param) DO UPDATE
    SET value = EXCLUDED.value,
        note  = EXCLUDED.note;