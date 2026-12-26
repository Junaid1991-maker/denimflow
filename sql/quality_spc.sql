SET search_path TO denimflow;
\pset pager off

CREATE OR REPLACE VIEW v_spc_daily AS
WITH baseline AS (
    SELECT 1.0 * SUM(defects_found) / SUM(pieces_checked) AS p_bar
    FROM inline_qc
    WHERE qc_date < '2026-11-02'
),
daily AS (
    SELECT line_id, qc_date,
           SUM(pieces_checked)                               AS n,
           SUM(defects_found)                                AS defects,
           1.0 * SUM(defects_found) / SUM(pieces_checked)    AS p
    FROM inline_qc
    GROUP BY line_id, qc_date
)
SELECT d.line_id, d.qc_date, d.n, d.defects,
       ROUND(100 * d.p, 2)                                              AS pct,
       ROUND(100 * b.p_bar, 2)                                          AS center,
       ROUND(100 * (b.p_bar + 3 * SQRT(b.p_bar * (1 - b.p_bar) / d.n)), 2) AS ucl,
       d.p > b.p_bar + 3 * SQRT(b.p_bar * (1 - b.p_bar) / d.n)          AS out_of_control
FROM daily d
CROSS JOIN baseline b;

\echo '--- Summary ---'
SELECT COUNT(*)                                  AS line_days,
       COUNT(*) FILTER (WHERE out_of_control)    AS flagged
FROM v_spc_daily;

\echo '--- Flagged days ---'
SELECT line_id, qc_date, n, defects, pct, center, ucl
FROM v_spc_daily
WHERE out_of_control
ORDER BY qc_date, line_id;