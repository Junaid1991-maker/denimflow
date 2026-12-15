SET search_path TO denimflow;

CREATE TABLE IF NOT EXISTS orders (
    order_id      SERIAL PRIMARY KEY,
    po_number     VARCHAR(20)  NOT NULL UNIQUE,
    buyer_id      INT          NOT NULL REFERENCES buyers(buyer_id),
    style_code    VARCHAR(10)  NOT NULL REFERENCES styles(style_code),
    order_qty     INT          NOT NULL CHECK (order_qty > 0),
    order_date    DATE         NOT NULL,
    ship_date     DATE         NOT NULL,
    status        VARCHAR(15)  NOT NULL DEFAULT 'planned'
                  CHECK (status IN ('planned','in_production','shipped','cancelled')),
    CHECK (ship_date > order_date)
);

CREATE TABLE IF NOT EXISTS line_plan (
    plan_id       SERIAL PRIMARY KEY,
    order_id      INT          NOT NULL REFERENCES orders(order_id),
    line_id       INT          NOT NULL REFERENCES lines(line_id),
    start_date    DATE         NOT NULL,
    end_date      DATE         NOT NULL,
    planned_qty   INT          NOT NULL CHECK (planned_qty > 0),
    planned_eff   NUMERIC(5,2) NOT NULL CHECK (planned_eff BETWEEN 0 AND 100),
    CHECK (end_date >= start_date)
);

CREATE TABLE IF NOT EXISTS hourly_output (
    output_id          SERIAL PRIMARY KEY,
    prod_date          DATE      NOT NULL,
    hour_no            SMALLINT  NOT NULL CHECK (hour_no BETWEEN 1 AND 10),
    line_id            INT       NOT NULL REFERENCES lines(line_id),
    order_id           INT       NOT NULL REFERENCES orders(order_id),
    output_qty         INT       NOT NULL CHECK (output_qty >= 0),
    operators_present  SMALLINT  NOT NULL CHECK (operators_present > 0),
    UNIQUE (prod_date, hour_no, line_id)
);

CREATE TABLE IF NOT EXISTS downtime (
    downtime_id   SERIAL PRIMARY KEY,
    machine_id    TEXT         NOT NULL REFERENCES machines(machine_id),
    start_time    TIMESTAMP    NOT NULL,
    end_time      TIMESTAMP,
    reason        VARCHAR(30)  NOT NULL
                  CHECK (reason IN ('breakdown','needle_break','no_feeding',
                                    'style_changeover','power_failure','no_operator')),
    CHECK (end_time IS NULL OR end_time > start_time)
);

CREATE TABLE IF NOT EXISTS inline_qc (
    qc_id           SERIAL PRIMARY KEY,
    qc_date         DATE      NOT NULL,
    hour_no         SMALLINT  NOT NULL CHECK (hour_no BETWEEN 1 AND 10),
    line_id         INT       NOT NULL REFERENCES lines(line_id),
    operation       TEXT      NOT NULL,
    pieces_checked  SMALLINT  NOT NULL CHECK (pieces_checked > 0),
    defects_found   SMALLINT  NOT NULL DEFAULT 0 CHECK (defects_found >= 0),
    defect_code     TEXT      REFERENCES defect_types(defect_code),
    CHECK (defects_found <= pieces_checked),
    CHECK (defects_found = 0 OR defect_code IS NOT NULL)
);