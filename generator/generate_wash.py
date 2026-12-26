import random
from datetime import timedelta
from db import get_conn

random.seed(42)

BATCH_SIZE = 150
MACHINES = ["WM1", "WM2", "WM3", "WM4", "WM5"]
WASH_DEFECTS = ["W01", "W02", "W03", "W04", "W05", "W06", "W07"]

def fail_chance(machine):
    if machine == "WM3":        # injected problem: weak machine
        return 0.20
    return 0.06

with get_conn() as conn:
    sewn = conn.execute("""
        SELECT prod_date, order_id, SUM(output_qty)
        FROM denimflow.hourly_output
        GROUP BY prod_date, order_id
        HAVING SUM(output_qty) > 0
        ORDER BY prod_date, order_id
    """).fetchall()

rows = []
for prod_date, order_id, qty in sewn:
    wash_date = prod_date + timedelta(days=2)
    if wash_date.weekday() == 6:            # Sunday off
        wash_date += timedelta(days=1)
    while qty > 0:
        pieces = min(BATCH_SIZE, qty)
        machine = random.choice(MACHINES)
        failed = random.random() < fail_chance(machine)
        defect = random.choice(WASH_DEFECTS) if failed else None
        rows.append((wash_date, order_id, machine, pieces, not failed, defect))
        qty -= pieces

with get_conn() as conn:
    with conn.cursor() as cur:
        cur.execute("DELETE FROM denimflow.wash_batches")
        cur.executemany("""
            INSERT INTO denimflow.wash_batches
                (wash_date, order_id, wash_machine, pieces, right_first_time, defect_code)
            VALUES (%s, %s, %s, %s, %s, %s)""", rows)

print(f"{len(rows)} wash batches, {sum(r[3] for r in rows)} pieces")