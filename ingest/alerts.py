import sys
from pathlib import Path

sys.path.append(str(Path(__file__).resolve().parent.parent / "generator"))

from db import get_conn

THRESHOLD = 0.70        # alert if output is below 70% of normal

with get_conn() as conn:
    rows = conn.execute("""
        WITH normal AS (
            SELECT line_id, hour_no, AVG(output_qty) AS avg_qty
            FROM denimflow.hourly_output
            GROUP BY line_id, hour_no
        )
        SELECT m.msg_id, m.line_id, m.hour_no, m.output_qty,
               ROUND(n.avg_qty) AS normal_qty,
               ROUND(100.0 * m.output_qty / n.avg_qty) AS pct
        FROM denimflow.messages m
        JOIN normal n ON n.line_id = m.line_id AND n.hour_no = m.hour_no
        WHERE m.parsed_ok
        ORDER BY pct
    """).fetchall()

for msg_id, line, hour, qty, normal, pct in rows:
    if pct < THRESHOLD * 100:
        print(f"🚨 ALERT  Line {line} hour {hour}: {qty} pcs = {pct}% of normal ({normal})")
    else:
        print(f"✅ OK     Line {line} hour {hour}: {qty} pcs = {pct}% of normal ({normal})")