SET search_path TO denimflow;
\pset pager off

\echo '--- Wash RFT by machine ---'
SELECT wash_machine,
       COUNT(*)                                                     AS batches,
       COUNT(*) FILTER (WHERE NOT right_first_time)                 AS rewashed,
       ROUND(100.0 * COUNT(*) FILTER (WHERE right_first_time)
             / COUNT(*), 1)                                         AS rft_pct
FROM wash_batches
GROUP BY ROLLUP (wash_machine)
ORDER BY rft_pct;