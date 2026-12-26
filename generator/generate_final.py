import random
from datetime import timedelta
from db import get_conn

random.seed(42)

def inspect(sample, defect_rate):
    return sum(random.random() < defect_rate for _ in range(sample))

with get_conn() as conn:
    orders = conn.execute("""
        SELECT o.order_id, o.po_number, o.ship_date, a.sample_size, a.accept_max
        FROM denimflow.orders o
        JOIN denimflow.aql_plan a ON o.order_qty BETWEEN a.lot_min AND a.lot_max
        ORDER BY o.order_id
    """).fetchall()

rows = []
for order_id, po, ship_date, sample, accept_max in orders:
    rate = 0.07 if po == "BB-7790" else 0.02    # injected problem: changeover order
    day = ship_date - timedelta(days=6)
    found = inspect(sample, rate)
    rows.append((order_id, 1, day, sample, found))
    if found > accept_max:                      # failed: sort, repair, inspect again
        found = inspect(sample, 0.015)
        rows.append((order_id, 2, day + timedelta(days=3), sample, found))

with get_conn() as conn:
    with conn.cursor() as cur:
        cur.execute("DELETE FROM denimflow.final_inspections")
        cur.executemany("""
            INSERT INTO denimflow.final_inspections
                (order_id, attempt_no, inspect_date, sample_size, major_defects)
            VALUES (%s, %s, %s, %s, %s)""", rows)

print(f"{len(rows)} final inspections saved")