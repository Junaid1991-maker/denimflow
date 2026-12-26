SET search_path TO denimflow;
\pset pager off

\echo '--- Lines 1 to 3: DHU day by day ---'
SELECT qc_date,
       SUM(pieces_checked)                                         AS checked,
       SUM(defects_found)                                          AS defects,
       ROUND(100.0 * SUM(defects_found) / SUM(pieces_checked), 1)  AS dhu,
       REPEAT('#', ROUND(100.0 * SUM(defects_found)
                         / SUM(pieces_checked))::int)              AS chart
FROM inline_qc
WHERE line_id IN (1, 2, 3)
  AND qc_date >= '2026-10-19'
GROUP BY qc_date
ORDER BY qc_date;

\echo '--- Lines 1 to 3: changeover days vs other days ---'
SELECT line_id,
       ROUND(100.0 * SUM(defects_found) FILTER (WHERE qc_date BETWEEN '2026-11-02' AND '2026-11-05')
             / SUM(pieces_checked) FILTER (WHERE qc_date BETWEEN '2026-11-02' AND '2026-11-05'), 2)      AS changeover_dhu,
       ROUND(100.0 * SUM(defects_found) FILTER (WHERE qc_date NOT BETWEEN '2026-11-02' AND '2026-11-05')
             / SUM(pieces_checked) FILTER (WHERE qc_date NOT BETWEEN '2026-11-02' AND '2026-11-05'), 2)  AS other_days_dhu
FROM inline_qc
WHERE line_id IN (1, 2, 3)
GROUP BY line_id
ORDER BY line_id;