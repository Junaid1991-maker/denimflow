SET search_path TO denimflow;

CREATE TABLE IF NOT EXISTS wash_batches (
    batch_id          SERIAL PRIMARY KEY,
    wash_date         DATE     NOT NULL,
    order_id          INT      NOT NULL REFERENCES orders(order_id),
    wash_machine      TEXT     NOT NULL,
    pieces            INT      NOT NULL CHECK (pieces > 0),
    right_first_time  BOOLEAN  NOT NULL,
    defect_code       TEXT     REFERENCES defect_types(defect_code),
    CHECK (right_first_time = (defect_code IS NULL))
);