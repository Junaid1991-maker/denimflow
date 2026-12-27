import sys
from pathlib import Path

import pandas as pd
import streamlit as st

sys.path.append(str(Path(__file__).resolve().parents[1] / "generator"))
from db import get_conn


@st.cache_data(ttl=60)
def run(sql):
    with get_conn() as conn:
        cur = conn.execute(sql)
        cols = [c.name for c in cur.description]
        return pd.DataFrame(cur.fetchall(), columns=cols)


KPI_SQL = """
WITH s AS (
    SELECT style_code, SUM(sam) AS sam
    FROM denimflow.operations GROUP BY style_code
)
SELECT
    (SELECT SUM(output_qty) FROM denimflow.hourly_output)::int        AS pieces,
    (SELECT 100.0 * SUM(h.output_qty * s.sam) / SUM(h.operators_present * 60)
       FROM denimflow.hourly_output h
       JOIN denimflow.orders o ON o.order_id = h.order_id
       JOIN s ON s.style_code = o.style_code)::float                  AS efficiency,
    (SELECT 100.0 * SUM(defects_found) / SUM(pieces_checked)
       FROM denimflow.inline_qc)::float                               AS dhu,
    (SELECT 100.0 * COUNT(*) FILTER (WHERE right_first_time) / COUNT(*)
       FROM denimflow.wash_batches)::float                            AS rft,
    (SELECT SUM(copq) FROM denimflow.v_order_profit)::float           AS copq,
    (SELECT SUM(final_profit) FROM denimflow.v_order_profit)::float   AS profit
"""

st.set_page_config(page_title="DenimFlow", layout="wide")
st.title("DenimFlow: factory dashboard")
st.caption("Simulated data. All prices and costs are assumptions.")

k = run(KPI_SQL).iloc[0]

top = st.columns(3)
top[0].metric("Jeans sewn", f"{k['pieces']:,.0f}")
top[1].metric("Line efficiency", f"{k['efficiency']:.1f}%")
top[2].metric("DHU", f"{k['dhu']:.2f}")

bottom = st.columns(3)
bottom[0].metric("Wash RFT", f"{k['rft']:.1f}%")
bottom[1].metric("Cost of poor quality", f"PKR {k['copq']:,.0f}")
bottom[2].metric("Final profit", f"PKR {k['profit'] / 1_000_000:.1f} million")

DHU_SQL = """
SELECT qc_date AS day,
       CASE WHEN line_id IN (1, 2, 3) THEN 'Lines 1-3 (new order)'
            ELSE 'Lines 4-10' END                                     AS line_group,
       (100.0 * SUM(defects_found) / SUM(pieces_checked))::float      AS dhu
FROM denimflow.inline_qc
GROUP BY 1, 2
ORDER BY 1, 2
"""

ORDER_SQL = """
SELECT po_number                                AS po,
       (final_profit / 1000000)::float          AS profit_million,
       (copq / order_qty)::float                AS quality_cost
FROM denimflow.v_order_profit
"""

st.subheader("DHU day by day")
st.caption("Lines 1-3 started order BB-7790 on 2 November. Defects jumped for 4 days.")
dhu = run(DHU_SQL)
st.line_chart(dhu, x="day", y="dhu", color="line_group",
              x_label="Date", y_label="Defects per 100 pieces")

orders = run(ORDER_SQL)
left, right = st.columns(2)

left.subheader("Final profit per order")
left.bar_chart(orders, x="po", y="profit_million",
               x_label="Order", y_label="PKR million")

right.subheader("Quality cost per jean")
right.bar_chart(orders, x="po", y="quality_cost",
                x_label="Order", y_label="PKR per jean")