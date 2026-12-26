SET search_path TO denimflow;

ALTER TABLE messages
    ADD COLUMN IF NOT EXISTS checked_at TIMESTAMPTZ;

INSERT INTO costing_params (param, value, note) VALUES
    ('selling_price_pkr', 2800.00, 'ASSUMPTION: average selling price per jean')
ON CONFLICT (param) DO UPDATE
    SET value = EXCLUDED.value,
        note  = EXCLUDED.note;
        ALTER TABLE messages
    ADD COLUMN IF NOT EXISTS downtime_min INTEGER CHECK (downtime_min > 0);