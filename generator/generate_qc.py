import random
from datetime import date
from db import get_conn

random.seed(11)

BASE_RATE = 0.03                          # 3% of checked pieces defective normally
SPIKE_RATE = 0.12                         # 12% during the changeover spike
SPIKE_LINES = (1, 2, 3)
SPIKE_FROM, SPIKE_TO = date(2026, 11, 2), date(2026, 11, 5)

with get_conn() as conn:
    hours = conn.execute("""
        SELECT h.prod_date, h.hour_no, h.line_id, o.style_code
        FROM denimflow.hourly_output h
        JOIN denimflow.orders o ON o.order_id = h.order_id
    """).fetchall()
    ops = conn.execute("SELECT style_code, op_name FROM denimflow.operations").fetchall()
    codes = [r[0] for r in conn.execute(
        "SELECT defect_code FROM denimflow.defect_types WHERE category = 'sewing'").fetchall()]

ops_by_style = {}
for style, op_name in ops:
    ops_by_style.setdefault(style, []).append(op_name)

rows = []
for prod_date, hour_no, line_id, style in hours:
    rate = BASE_RATE
    if line_id in SPIKE_LINES and SPIKE_FROM <= prod_date <= SPIKE_TO:
        rate = SPIKE_RATE
    checked = 7
    defects = sum(1 for _ in range(checked) if random.random() < rate)
    code = random.choice(codes) if defects > 0 else None
    operation = random.choice(ops_by_style[style])
    rows.append((prod_date, hour_no, line_id, operation, checked, defects, code))

print(f"Generated {len(rows)} QC checks, {sum(r[5] for r in rows)} defects found")

with get_conn() as conn:
    with conn.cursor() as cur:
        cur.execute("DELETE FROM denimflow.inline_qc")
        cur.executemany("""
            INSERT INTO denimflow.inline_qc
                (qc_date, hour_no, line_id, operation, pieces_checked, defects_found, defect_code)
            VALUES (%s, %s, %s, %s, %s, %s, %s)""", rows)

    check = conn.execute("""
        SELECT line_id,
               CASE WHEN qc_date BETWEEN '2026-11-02' AND '2026-11-05'
                    THEN 'spike days' ELSE 'normal days' END AS period,
               ROUND(100.0 * SUM(defects_found) / SUM(pieces_checked), 1) AS defect_pct
        FROM denimflow.inline_qc
        WHERE line_id IN (1, 2, 3)
        GROUP BY 1, 2
        ORDER BY 1, 2
    """).fetchall()

for line_id, period, pct in check:
    print(f"Line {line_id} {period}: {pct}% defective")