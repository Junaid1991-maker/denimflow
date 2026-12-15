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