import random
from datetime import datetime, time, timedelta
from db import get_conn

random.seed(7)

REASONS = ["breakdown", "needle_break", "no_feeding",
           "style_changeover", "power_failure", "no_operator"]
WEIGHTS = [30, 35, 15, 5, 10, 5]
BAD_LINE = 7          # injected problem: this line has unreliable machines

with get_conn() as conn:
    machines = conn.execute(
        "SELECT machine_id, line_id FROM denimflow.machines WHERE line_id IS NOT NULL").fetchall()
    days = conn.execute(
        "SELECT DISTINCT prod_date, line_id FROM denimflow.hourly_output").fetchall()

by_line = {}
for machine_id, line_id in machines:
    by_line.setdefault(line_id, []).append(machine_id)

rows = []
for prod_date, line_id in days:
    n = random.choices([0, 1, 2, 3], weights=[40, 35, 20, 5])[0]
    if line_id == BAD_LINE:
        n += 2
    for _ in range(n):
        reason = random.choices(REASONS, weights=WEIGHTS)[0]
        start = datetime.combine(prod_date, time(8, 0)) + timedelta(minutes=random.randint(0, 470))
        mins = random.randint(5, 20) if reason == "needle_break" else random.randint(10, 60)
        rows.append((random.choice(by_line[line_id]), start, start + timedelta(minutes=mins), reason))

print(f"Generated {len(rows)} downtime events")

with get_conn() as conn:
    with conn.cursor() as cur:
        cur.execute("DELETE FROM denimflow.downtime")
        cur.executemany("""
            INSERT INTO denimflow.downtime (machine_id, start_time, end_time, reason)
            VALUES (%s, %s, %s, %s)""", rows)

    summary = conn.execute("""
        SELECT m.line_id,
               COUNT(*) AS stops,
               ROUND(SUM(EXTRACT(EPOCH FROM d.end_time - d.start_time)) / 60) AS minutes_lost
        FROM denimflow.downtime d
        JOIN denimflow.machines m ON m.machine_id = d.machine_id
        GROUP BY m.line_id
        ORDER BY minutes_lost DESC
    """).fetchall()

days_per_line = {}
for prod_date, line_id in days:
    days_per_line[line_id] = days_per_line.get(line_id, 0) + 1

results = []
for line_id, stops, minutes in summary:
    worked = days_per_line[line_id]
    results.append((line_id, worked, stops, float(minutes) / worked))

results.sort(key=lambda r: r[3], reverse=True)
for line_id, worked, stops, per_day in results:
    print(f"Line {line_id}: {worked} days, {stops} stops, {per_day:.0f} min lost per day")