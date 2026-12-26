import sys
from pathlib import Path

sys.path.append(str(Path(__file__).resolve().parent.parent / "ingest"))

from parse_message import parse


def test_normal_message():
    p = parse("L4 hr3 82pcs 36 ops")
    assert p["line_id"] == 4
    assert p["hour_no"] == 3
    assert p["output_qty"] == 82
    assert p["operators_present"] == 36


def test_roman_urdu_hour():
    p = parse("Line 5 ghanta 6 output 72")
    assert p["hour_no"] == 6
    assert p["output_qty"] == 72


def test_downtime_in_minutes():
    p = parse("Line 7 hour 5 - 64 pcs, 38 ops, machine down 20 min")
    assert p["downtime_min"] == 20


def test_downtime_hours_become_minutes():
    p = parse("L7 machine FOA band 2 ghante se")
    assert p["downtime_min"] == 120
    assert p["output_qty"] is None


def test_zero_output_is_still_a_report():
    assert parse("L3 h2 0 pcs")["output_qty"] == 0


def test_greeting_is_ignored():
    assert parse("good morning sir") is None