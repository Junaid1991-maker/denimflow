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