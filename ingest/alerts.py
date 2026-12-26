import sys
from pathlib import Path

sys.path.append(str(Path(__file__).resolve().parent.parent / "generator"))

from db import get_conn

THRESHOLD = 0.70        # alert if output is below 70% of normal
MAX_DOWNTIME = 60       # alert if a machine is down longer than this (minutes)

with get_conn() as conn:
    price = conn.execute("""
        SELECT value FROM denimflow.costing_params
        WHERE param = 'selling_price_pkr'
    """).fetchone()[0]

    rows = conn.execute("""
        WITH normal AS (
            SELECT line_id, hour_no, AVG(output_qty) AS avg_qty
            FROM denimflow.hourly_output
            GROUP BY line_id, hour_no
        )
        SELECT m.msg_id, m.line_id, m.hour_no, m.output_qty,
               ROUND(n.avg_qty) AS normal_qty,
               ROUND(100.0 * m.output_qty / n.avg_qty) AS pct,
               m.downtime_min, m.body
        FROM denimflow.messages m
        LEFT JOIN normal n ON n.line_id = m.line_id AND n.hour_no = m.hour_no
        WHERE m.parsed_ok
          AND m.checked_at IS NULL
        ORDER BY pct
    """).fetchall()

    for msg_id, line, hour, qty, normal, pct, downtime, body in rows:
        if pct is not None and pct < THRESHOLD * 100:
            behind = normal - qty
            at_risk = behind * price
            print(f"🚨 ALERT  Line {line} hour {hour}: {qty} pcs = {pct}% of normal ({normal})")
            print(f"   {behind} pcs behind = PKR {at_risk:,.0f} of order value at risk")

        if downtime is not None and downtime > MAX_DOWNTIME:
            print(f"🔧 ALERT  Line {line}: machine down {downtime} min. Tell maintenance.")
            print(f"   Message: {body}")

        conn.execute("""
            UPDATE denimflow.messages SET checked_at = now()
            WHERE msg_id = %s""", (msg_id,))

print(f"Checked {len(rows)} new message(s)")