SET search_path TO denimflow;

CREATE TABLE IF NOT EXISTS messages (
    msg_id            SERIAL PRIMARY KEY,
    received_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    sender            TEXT        NOT NULL,
    body              TEXT        NOT NULL,
    parsed_ok         BOOLEAN     NOT NULL DEFAULT false,
    line_id           INTEGER     REFERENCES lines(line_id),
    hour_no           SMALLINT    CHECK (hour_no BETWEEN 1 AND 10),
    output_qty        INTEGER     CHECK (output_qty >= 0),
    operators_present SMALLINT    CHECK (operators_present > 0)
);