SET search_path TO denimflow;
\pset pager off

SELECT o.po_number,
       o.order_qty,
       f.attempt_no                                   AS try,
       f.inspect_date,
       f.sample_size                                  AS sample,
       f.major_defects                                AS found,
       a.accept_max                                   AS allowed,
       CASE WHEN f.major_defects <= a.accept_max
            THEN 'PASS' ELSE 'FAIL' END               AS result
FROM final_inspections f
JOIN orders o    ON o.order_id = f.order_id
JOIN aql_plan a  ON o.order_qty BETWEEN a.lot_min AND a.lot_max
ORDER BY f.inspect_date, o.po_number;