import random
from datetime import timedelta
from db import get_conn

random.seed(42)

PLAN_SQL = """
    SELECT lp.plan_id, lp.order_id, lp.line_id, lp.start_date, lp.end_date,
           lp.planned_eff, l.planned_operators, o.style_code,
           (SELECT SUM(op.sam) FROM denimflow.operations op
                          WHERE op.style_code = o.style_code) AS ie_sam, lp.planned_qty
    FROM denimflow.line_plan lp
    JOIN denimflow.lines  l ON l.line_id  = lp.line_id
    JOIN denimflow.orders o ON o.order_id = lp.order_id
    ORDER BY lp.line_id, lp.start_date
"""

with get_conn() as conn:
    plans = conn.execute(PLAN_SQL).fetchall()

def operators_present(planned):
    absent = random.choices([0, 1, 2, 3, 5], weights=[30, 30, 20, 15, 5])[0]
    return planned - absent

def hour_output(operators, sam, target_eff, hour_no, day_no):
    eff = target_eff / 100
    if day_no < 5:                      # learning curve after a new style
        eff *= 0.60 + 0.08 * day_no
    if hour_no in (1, 8):               # slow start, tired last hour
        eff *= 0.85
    eff *= random.uniform(0.90, 1.10)   # normal hour-to-hour variation
    return int(operators * 60 * eff / sam)

rows = []
for p in plans:
    plan_id, order_id, line_id, start, end, eff, planned_ops, style, sam, planned_qty = p
    sam, eff = float(sam), float(eff)
    day, day_no, made = start, 0, 0
    while day <= end and made < planned_qty:
        if day.weekday() != 6:                  # Sunday off
            ops = operators_present(planned_ops)
            for h in range(1, 9):
                out = min(hour_output(ops, sam, eff, h, day_no), planned_qty - made)
                if out == 0:
                    break
                rows.append((day, h, line_id, order_id, out, ops))
                made += out
            day_no += 1
        day += timedelta(days=1)
print(f"Generated {len(rows)} hourly rows")

with get_conn() as conn:
    with conn.cursor() as cur:
        cur.execute("DELETE FROM denimflow.hourly_output")
        cur.executemany("""
            INSERT INTO denimflow.hourly_output
                (prod_date, hour_no, line_id, order_id, output_qty, operators_present)
            VALUES (%s, %s, %s, %s, %s, %s)
            ON CONFLICT (prod_date, hour_no, line_id) DO NOTHING""", rows)
    total = conn.execute("SELECT COUNT(*) FROM denimflow.hourly_output").fetchone()[0]
    print(f"Hourly rows in DB: {total}")