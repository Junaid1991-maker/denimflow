# DenimFlow

**DenimFlow shows where a denim order loses money, and catches it while there is still time to act.**

It follows orders through a **simulated** Karachi jeans factory: planning, sewing, washing, inspection and profit.

> All data is simulated. Prices, costs and sewing times are assumptions, not figures from a real factory. Problems were built into the data on purpose, to test whether the system finds them.

## The problem
On many factory floors, output is reported by WhatsApp message and reports are typed by hand. A slow line or a bad wash machine shows up days later, when the only fixes left are overtime, re-washing or air freight.

## What it does
| Step | What DenimFlow does |
|---|---|
| Planning | Checks line capacity, loading and the time and action plan against the ship date |
| Industrial engineering | Balances the line and finds the bottleneck |
| Floor messages | Reads WhatsApp-style messages, including Roman Urdu, and saves them |
| Alerts | Emails an alert when a line falls behind, with the order value at risk |
| Quality | Tracks DHU, control charts, wash right-first-time and AQL 2.5 inspection |
| Costing | Works out profit per jean and per order, after the cost of poor quality |
| Reporting | Streamlit dashboard, daily report email and ROI calculator |

## What the simulated season shows
94,000 jeans, 6 orders, 10 sewing lines, 34 working days.

| Result | Value |
|---|---|
| Line efficiency | 47.0% |
| DHU (defects per 100 pieces) | 3.61 |
| Wash right first time | 93.0% |
| Cost of poor quality | PKR 579,375 |
| Final profit | PKR 35.9 million (13.7% of sales) |

- **One order caused 40% of the quality cost.** BB-7790 cost PKR 15.47 per jean in poor quality. Another order of the same style cost PKR 3.89.
- **The first days of a new order were the risk.** DHU on lines 1 to 3 peaked at 16.1 on the second day.
- **One wash machine stood out.** WM3 was right first time only 83.7% of the time.
- **Line balancing** raised planned balance from 62% to 72%.

![DenimFlow kpis](docs/images/kpis.png)

![DenimFlow charts](docs/images/charts.png)

![DenimFlow report](docs/images/report.png)

## ROI, with the weak point shown
With an assumed gain of 2 efficiency points, one season saves PKR 1.19 million against an assumed cost of PKR 337,500: an ROI of 252%. **Without that gain, the first season loses money (-33%).** Break-even needs about a quarter of a point. A real factory should test this on one line first.

## Tools
PostgreSQL 16, SQL, Python 3.11, pandas, Streamlit, n8n, pytest, Git

## Project structure
    sql/        tables, views and analysis queries
    generator/  simulated data, daily report, ROI calculator
    ingest/     message reader and alerts
    dashboard/  Streamlit dashboard
    n8n/        hourly alert and daily report workflows
    tests/      parser, formula and data tests

## How to run (Windows)
Install the Python packages:

    python -m venv .venv
    .venv\Scripts\Activate.ps1
    pip install -r requirements.txt

Create a `.env` file with your own database settings, using the names in `generator/db.py`. It is never committed.

Create the database, then run these files in order with `psql -U postgres -d denimflow -v ON_ERROR_STOP=1 -f <file>` for SQL and `python <file>` for Python:

1. `sql/schema.sql`, `sql/seed.sql`, `sql/schema_week2.sql`
2. `generator/generate_orders.py`, `generate_production.py`, `generate_downtime.py`, `generate_qc.py`
3. `sql/schema_week5.sql`, `sql/schema_week5_alerts.sql`, `sql/schema_commercial.sql`
4. `sql/schema_week6.sql`, `generator/generate_wash.py`
5. `sql/schema_week6_aql.sql`, `generator/generate_final.py`
6. `sql/quality_spc.sql`, `sql/quality_copq.sql`
7. `sql/schema_bom.sql`, `sql/unit_profit.sql`, `sql/order_profit.sql`

Then:

    streamlit run dashboard\app.py
    python generator\report.py 2026-11-03
    python generator\roi.py
    python -m pytest tests -q

The n8n workflows import from the `n8n` folder. Add your own email account and address.

## Limits
- Simulated data shows that the logic works. It does not prove savings in a real factory.
- Fabric shade grouping and cutting are not modelled yet.
- The daily report uses a fixed demo date.

## Author
M. Junaid Iqbal, textile professional building data tools for the factory floor. [iamjunaidiqbal.com](https://iamjunaidiqbal.com)