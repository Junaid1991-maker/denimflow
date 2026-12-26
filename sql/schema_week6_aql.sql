SET search_path TO denimflow;

CREATE TABLE IF NOT EXISTS aql_plan (
    lot_min      INT PRIMARY KEY,
    lot_max      INT NOT NULL,
    sample_size  INT NOT NULL,
    accept_max   INT NOT NULL
);

INSERT INTO aql_plan VALUES
    ( 1201,  3200, 125,  7),
    ( 3201, 10000, 200, 10),
    (10001, 35000, 315, 14)
ON CONFLICT (lot_min) DO NOTHING;

CREATE TABLE IF NOT EXISTS final_inspections (
    order_id       INT      NOT NULL REFERENCES orders(order_id),
    attempt_no     SMALLINT NOT NULL,
    inspect_date   DATE     NOT NULL,
    sample_size    INT      NOT NULL,
    major_defects  INT      NOT NULL CHECK (major_defects >= 0),
    PRIMARY KEY (order_id, attempt_no)
);