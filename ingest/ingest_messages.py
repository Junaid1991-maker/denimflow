import sys
from pathlib import Path

sys.path.append(str(Path(__file__).resolve().parent.parent / "generator"))

from db import get_conn
from parse_message import parse

INBOX = [
    ("Supervisor L4",  "L4 hr3 82pcs 36 ops"),
    ("Supervisor L7",  "Line 7 hour 5 - 64 pcs, 38 ops, machine down 20 min"),
    ("Supervisor L10", "l10 H1 40 PCS"),
    ("Supervisor L2",  "good morning sir"),
    ("Supervisor L5",  "L5 h4 31 pcs 35 ops"),
]

with get_conn() as conn:
    for sender, body in INBOX:
        p = parse(body)
        if p:
            conn.execute("""
                INSERT INTO denimflow.messages
                    (sender, body, parsed_ok, line_id, hour_no, output_qty, operators_present)
                VALUES (%s, %s, true, %s, %s, %s, %s)""",
                (sender, body, p["line_id"], p["hour_no"],
                 p["output_qty"], p["operators_present"]))
        else:
            conn.execute("""
                INSERT INTO denimflow.messages (sender, body)
                VALUES (%s, %s)""", (sender, body))

    ok, failed = conn.execute("""
        SELECT COUNT(*) FILTER (WHERE parsed_ok),
               COUNT(*) FILTER (WHERE NOT parsed_ok)
        FROM denimflow.messages""").fetchone()

print(f"Saved messages: {ok} parsed, {failed} not understood")