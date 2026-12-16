SET search_path TO denimflow;
\pset pager off

WITH params AS (
    SELECT 34 AS operators,
           (SELECT SUM(sam) FROM operations WHERE style_code = 'DF-RG01') AS total_sam
),
target AS (
    SELECT operators, total_sam,
           FLOOR(operators * 60 / total_sam) AS target_per_hr
    FROM params
)
SELECT o.op_seq,
       o.op_name,
       o.machine_type,
       o.sam,
       ROUND(o.sam * t.target_per_hr / 60, 2)   AS theory_ops,
       CEIL(o.sam * t.target_per_hr / 60)       AS allocated_ops,
       FLOOR(60 / o.sam)                        AS pcs_per_hr_1op
FROM operations o
CROSS JOIN target t
WHERE o.style_code = 'DF-RG01'
ORDER BY o.op_seq;