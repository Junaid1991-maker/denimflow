from datetime import date
from db import get_conn

# Each order: (po_number, buyer_id, style_code, order_qty, order_date, ship_date)
# buyer_id 1 = NordWear EU, 2 = Baltic Blue Retail (from seed.sql)
ORDERS = [
    ("NW-24017", 1, "DF-SL01", 30000, date(2026, 9, 1),  date(2026, 11, 20)),
    ("NW-24021", 1, "DF-RG01", 18000, date(2026, 9, 5),  date(2026, 11, 28)),
    ("NW-24030", 1, "DF-SK01", 12000, date(2026, 9, 15), date(2026, 12, 5)),
    ("BB-7781",  2, "DF-RX01",  9000, date(2026, 9, 10), date(2026, 11, 25)),
    ("BB-7790",  2, "DF-SL01", 15000, date(2026, 9, 20), date(2026, 12, 10)),
    ("BB-7802",  2, "DF-RG01", 10000, date(2026, 9, 25), date(2026, 12, 15)),
]

print(f"{len(ORDERS)} orders defined")
for o in ORDERS:
    print(o[0], o[2], o[3], "ship", o[5])

    INSERT_SQL = """
    INSERT INTO denimflow.orders
        (po_number, buyer_id, style_code, order_qty, order_date, ship_date)
    VALUES (%s, %s, %s, %s, %s, %s)
    ON CONFLICT (po_number) DO NOTHING
"""

with get_conn() as conn:
    with conn.cursor() as cur:
        cur.executemany(INSERT_SQL, ORDERS)
    total = conn.execute("SELECT COUNT(*) FROM denimflow.orders").fetchone()[0]
    print(f"Orders in DB: {total}")

    # (po_number, line_id, start_date, end_date, planned_qty, planned_eff)
LINE_PLAN = [
    ("NW-24017", 1,  date(2026,10,5),  date(2026,10,31), 10000, 55),
    ("NW-24017", 2,  date(2026,10,5),  date(2026,10,31), 10000, 55),
    ("NW-24017", 3,  date(2026,10,5),  date(2026,10,31), 10000, 55),
    ("NW-24021", 4,  date(2026,10,5),  date(2026,10,28),  9000, 55),
    ("NW-24021", 5,  date(2026,10,5),  date(2026,10,28),  9000, 55),
    ("NW-24030", 6,  date(2026,10,12), date(2026,11,7),   6000, 50),
    ("NW-24030", 7,  date(2026,10,12), date(2026,11,7),   6000, 50),
    ("BB-7781",  8,  date(2026,10,5),  date(2026,11,7),   9000, 52),
    ("BB-7790",  1,  date(2026,11,2),  date(2026,11,14),  5000, 55),
    ("BB-7790",  2,  date(2026,11,2),  date(2026,11,14),  5000, 55),
    ("BB-7790",  3,  date(2026,11,2),  date(2026,11,14),  5000, 55),
    ("BB-7802",  9,  date(2026,10,19), date(2026,11,14),  5000, 55),
    ("BB-7802",  10, date(2026,10,19), date(2026,11,14),  5000, 55),
]

with get_conn() as conn:
    po_to_id = dict(conn.execute(
        "SELECT po_number, order_id FROM denimflow.orders").fetchall())

    existing = conn.execute("SELECT COUNT(*) FROM denimflow.line_plan").fetchone()[0]
    if existing == 0:
        rows = [(po_to_id[po], line, s, e, qty, eff)
                for (po, line, s, e, qty, eff) in LINE_PLAN]
        with conn.cursor() as cur:
            cur.executemany("""
                INSERT INTO denimflow.line_plan
                    (order_id, line_id, start_date, end_date, planned_qty, planned_eff)
                VALUES (%s, %s, %s, %s, %s, %s)""", rows)
    total = conn.execute("SELECT COUNT(*) FROM denimflow.line_plan").fetchone()[0]
    print(f"Line plans in DB: {total}")