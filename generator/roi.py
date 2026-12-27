from db import get_conn

# Assumptions: change these to a real factory's numbers
EFFICIENCY_GAIN = 2.0      # points gained by acting on alerts the same hour
REPORT_HOURS = 2.5         # staff hours per day spent making reports by hand
STAFF_COST_HOUR = 300      # PKR
SETUP_COST = 300_000       # PKR, one time
MONTHLY_COST = 25_000      # PKR, running cost
MONTHS = 1.5               # the simulated season is about 6 weeks
AIR_EXTRA = 500            # PKR per jean, air freight minus sea freight

EFF_SQL = """
SELECT SUM(h.output_qty * s.sam)::float,
       SUM(h.operators_present * 60)::float,
       COUNT(DISTINCT h.prod_date)
FROM denimflow.hourly_output h
JOIN denimflow.orders o ON o.order_id = h.order_id
JOIN (SELECT style_code, SUM(sam) AS sam
      FROM denimflow.operations GROUP BY style_code) s
  ON s.style_code = o.style_code
"""

WASH_SQL = """
SELECT SUM(pieces) FILTER (WHERE wash_machine = 'WM3')::float,
       SUM(pieces) FILTER (WHERE wash_machine = 'WM3' AND NOT right_first_time)::float,
       SUM(pieces) FILTER (WHERE wash_machine <> 'WM3')::float,
       SUM(pieces) FILTER (WHERE wash_machine <> 'WM3' AND NOT right_first_time)::float
FROM denimflow.wash_batches
"""

ORDER_SQL = """
SELECT order_qty FROM denimflow.orders WHERE po_number = 'BB-7790'
"""


def efficiency_saving(earned, worked, gain, cost_minute):
    now = earned / worked
    better = now + gain / 100
    return (earned / now - earned / better) * cost_minute


def wash_saving(wm3, wm3_bad, others, others_bad, rewash_cost):
    expected_bad = wm3 * others_bad / others
    return (wm3_bad - expected_bad) * rewash_cost


def roi_pct(saving, cost):
    return 100 * (saving - cost) / cost


def main():
    with get_conn() as conn:
        p = dict(conn.execute("SELECT param, value::float FROM denimflow.costing_params").fetchall())
        earned, worked, days = conn.execute(EFF_SQL).fetchone()
        wash = conn.execute(WASH_SQL).fetchone()
        qty = conn.execute(ORDER_SQL).fetchone()[0]

    efficiency = efficiency_saving(earned, worked, EFFICIENCY_GAIN, p["cost_per_minute_pkr"])
    others = {
        "WM3 re-wash down to normal": wash_saving(*wash, p["rewash_cost_pkr"]),
        "BB-7790 sorting avoided": qty * p["sorting_cost_pkr"],
        "Reports made automatically": days * REPORT_HOURS * STAFF_COST_HOUR,
    }
    cost = SETUP_COST + MONTHLY_COST * MONTHS
    small = sum(others.values())
    total = efficiency + small

    print("DenimFlow ROI, one season (simulated data, assumed costs)\n")
    print(f"{f'Efficiency +{EFFICIENCY_GAIN:g} points':<32}{efficiency:>12,.0f} PKR")
    for name, value in others.items():
        print(f"{name:<32}{value:>12,.0f} PKR")
    print(f"{'Total saving':<32}{total:>12,.0f} PKR")
    print(f"{'Cost of DenimFlow':<32}{cost:>12,.0f} PKR")
    print(f"{'ROI':<32}{roi_pct(total, cost):>12,.0f} %")
    print(f"{'ROI without efficiency gain':<32}{roi_pct(small, cost):>12,.0f} %")
    print(f"\nNot counted: air freight for BB-7790 would cost {qty * AIR_EXTRA:,.0f} PKR extra")


if __name__ == "__main__":
    main()