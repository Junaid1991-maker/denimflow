DROP SCHEMA IF EXISTS denimflow CASCADE;
CREATE SCHEMA denimflow;
SET search_path TO denimflow;
CREATE TABLE buyers (
    buyer_id    SERIAL PRIMARY KEY,
    buyer_name  TEXT NOT NULL UNIQUE,
    country     TEXT NOT NULL
);

CREATE TABLE styles (
    style_code   TEXT PRIMARY KEY,
    description  TEXT NOT NULL,
    fit          TEXT NOT NULL CHECK (fit IN ('slim', 'regular', 'skinny', 'relaxed')),
    fabric_type  TEXT NOT NULL CHECK (fabric_type IN ('rigid', 'stretch', 'high-stretch')),
    wash_type    TEXT NOT NULL,
    costing_sam  NUMERIC(5,2) NOT NULL CHECK (costing_sam > 0)
);
CREATE TABLE machine_types (
    machine_type  TEXT PRIMARY KEY,
    description   TEXT NOT NULL
);

CREATE TABLE operations (
    style_code    TEXT NOT NULL REFERENCES styles(style_code),
    op_seq        SMALLINT NOT NULL CHECK (op_seq > 0),
    op_name       TEXT NOT NULL,
    machine_type  TEXT NOT NULL REFERENCES machine_types(machine_type),
    sam           NUMERIC(5,2) NOT NULL CHECK (sam > 0),
    PRIMARY KEY (style_code, op_seq)
);
CREATE TABLE lines (
    line_id            SMALLINT PRIMARY KEY CHECK (line_id BETWEEN 1 AND 10),
    line_name          TEXT NOT NULL UNIQUE,
    planned_operators  SMALLINT NOT NULL CHECK (planned_operators BETWEEN 20 AND 50)
);

CREATE TABLE machines (
    machine_id    TEXT PRIMARY KEY,
    machine_type  TEXT NOT NULL REFERENCES machine_types(machine_type),
    line_id       SMALLINT REFERENCES lines(line_id),
    status        TEXT NOT NULL DEFAULT 'active'
                  CHECK (status IN ('active', 'breakdown', 'spare'))
);

CREATE TABLE operators (
    operator_id  TEXT PRIMARY KEY,
    line_id      SMALLINT NOT NULL REFERENCES lines(line_id),
    skill_grade  CHAR(1) NOT NULL CHECK (skill_grade IN ('A', 'B', 'C')),
    join_date    DATE NOT NULL
);

CREATE TABLE defect_types (
    defect_code  TEXT PRIMARY KEY,
    defect_name  TEXT NOT NULL,
    category     TEXT NOT NULL CHECK (category IN ('sewing', 'wash', 'fabric'))
);

CREATE INDEX idx_machines_line  ON machines(line_id);
CREATE INDEX idx_operators_line ON operators(line_id);