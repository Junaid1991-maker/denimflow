import sys
from pathlib import Path

import pytest

sys.path.append(str(Path(__file__).resolve().parents[1] / "generator"))
from db import get_conn
from roi import efficiency_saving, roi_pct, wash_saving


def one(sql):
    with get_conn() as conn:
        return conn.execute(sql).fetchone()[0]


# Formula tests: small numbers you can check by hand
def test_efficiency_saving():
    # 1000 earned minutes: 2500 paid at 40%, 2000 paid at 50%, so 500 x 8 PKR
    assert efficiency_saving(1000, 2500, 10, 8) == pytest.approx(4000)


def test_no_gain_means_no_saving():
    assert efficiency_saving(1000, 2500, 0, 8) == pytest.approx(0)


def test_wash_saving():
    # others re-wash 5%, so 50 of 1000 is normal; 150 is 100 too many
    assert wash_saving(1000, 150, 2000, 100, 60) == pytest.approx(6000)


def test_roi():
    assert roi_pct(300, 100) == pytest.approx(200)
    assert roi_pct(100, 100) == pytest.approx(0)


# Data tests: the database must agree with itself
def test_every_order_is_fully_sewn():
    assert one("""
        SELECT COUNT(*) FROM denimflow.orders o
        WHERE o.order_qty <> (SELECT COALESCE(SUM(h.output_qty), 0)
                              FROM denimflow.hourly_output h
                              WHERE h.order_id = o.order_id)
    """) == 0


def test_quality_cost_adds_up():
    per_order = one("SELECT SUM(copq) FROM denimflow.v_order_profit")
    factory = one("SELECT SUM(cost_pkr) FROM denimflow.v_copq")
    assert float(per_order) == pytest.approx(float(factory), abs=1)


def test_final_profit_is_profit_minus_quality_cost():
    assert one("""
        SELECT COUNT(*) FROM denimflow.v_order_profit
        WHERE ABS(final_profit - (profit_before - copq)) > 1
    """) == 0