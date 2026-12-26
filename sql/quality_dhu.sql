SET search_path TO denimflow;
\pset pager off

\echo '--- DHU by line ---'
SELECT line_id,
       SUM(pieces_checked)                                         AS checked,
       SUM(defects_found)                                          AS defects,
       ROUND(100.0 * SUM(defects_found) / SUM(pieces_checked), 2)  AS dhu
FROM inline_qc
GROUP BY line_id
ORDER BY dhu DESC;

\echo '--- Top defects ---'
SELECT q.defect_code,
       d.defect_name,
       SUM(q.defects_found)                                        AS defects,
       ROUND(100.0 * SUM(q.defects_found)
             / SUM(SUM(q.defects_found)) OVER (), 1)               AS pct,
       ROUND(100.0 * SUM(SUM(q.defects_found))
                     OVER (ORDER BY SUM(q.defects_found) DESC, q.defect_code)
             / SUM(SUM(q.defects_found)) OVER (), 1)               AS running_pct
FROM inline_qc q
JOIN defect_types d ON d.defect_code = q.defect_code
WHERE q.defects_found > 0
GROUP BY q.defect_code, d.defect_name
ORDER BY defects DESC, q.defect_code;