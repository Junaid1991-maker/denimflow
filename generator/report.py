import sys
from datetime import date
from db import get_conn

DAY_SQL = """
WITH s AS (
    SELECT style_code, SUM(sam) AS sam
    FROM denimflow.operations GROUP BY style_code
)
SELECT h.line_id,
       SUM(h.output_qty)                                                    AS pieces,
       100.0 * SUM(h.output_qty * s.sam) / SUM(h.operators_present * 60)    AS eff
FROM denimflow.hourly_output h
JOIN denimflow.orders o ON o.order_id = h.order_id
JOIN s ON s.style_code = o.style_code
WHERE h.prod_date = %s
GROUP BY h.line_id
ORDER BY eff
"""

SPC_SQL = """
SELECT line_id, pct, ucl
FROM denimflow.v_spc_daily
WHERE qc_date = %s AND out_of_control
ORDER BY pct DESC
"""

WASH_SQL = """
SELECT COUNT(*), COUNT(*) FILTER (WHERE NOT right_first_time)
FROM denimflow.wash_batches
WHERE wash_date = %s
"""

ORDER_SQL = """
SELECT o.po_number, o.order_qty, o.ship_date, SUM(h.output_qty) AS made
FROM denimflow.orders o
JOIN denimflow.hourly_output h ON h.order_id = o.order_id
WHERE h.prod_date <= %s
GROUP BY o.order_id
HAVING SUM(h.output_qty) < o.order_qty
ORDER BY o.ship_date
"""


def build_report(day):
    with get_conn() as conn:
        lines = conn.execute(DAY_SQL, (day,)).fetchall()
        flagged = conn.execute(SPC_SQL, (day,)).fetchall()
        batches, rewashed = conn.execute(WASH_SQL, (day,)).fetchone()
        orders = conn.execute(ORDER_SQL, (day,)).fetchall()

    if not lines:
        return f"DenimFlow report for {day}: no production on this day."

    out = [f"DenimFlow daily report: {day:%d %b %Y} (simulated data)", ""]
    out.append(f"Jeans sewn: {sum(r[1] for r in lines):,} on {len(lines)} lines")
    out.append(f"Wash batches: {batches}, re-washed: {rewashed}")

    out += ["", "Lowest efficiency:"]
    for line_id, pieces, eff in lines[:3]:
        out.append(f"- Line {line_id}: {eff:.1f}% ({pieces} jeans)")

    out += ["", "Quality alarms:"]
    for line_id, pct, ucl in flagged:
        out.append(f"- Line {line_id}: {pct}% defects, limit {ucl}%")
    if not flagged:
        out.append("- None")

    out += ["", "Orders still in sewing:"]
    for po, qty, ship, made in orders:
        out.append(f"- {po}: {made:,} of {qty:,} ({100 * made / qty:.0f}%), ships {ship:%d %b}")
    if not orders:
        out.append("- None")
    return "\n".join(out)


if __name__ == "__main__":
    if len(sys.argv) > 1:
        day = date.fromisoformat(sys.argv[1])
    else:
        with get_conn() as conn:
            day = conn.execute("SELECT MAX(prod_date) FROM denimflow.hourly_output").fetchone()[0]
    print(build_report(day))