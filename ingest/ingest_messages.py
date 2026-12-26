import sys
from pathlib import Path

sys.path.append(str(Path(__file__).resolve().parent.parent / "generator"))

from db import get_conn
from parse_message import parse

INBOX = [
    ("Supervisor L7", "L7 machine FOA band 2 ghante se"),
    ("Supervisor L2", "Line 2 ghanta 6 output 30, 33 ops"),
    ("Supervisor L3", "L3 hr4 78 pcs 32 ops, machine down 15 min"),
    ("Supervisor L6", "kal milte hain"),
]

with get_conn() as conn:
    for sender, body in INBOX:
        p = parse(body)
        if p:
            conn.execute("""
                INSERT INTO denimflow.messages
                    (sender, body, parsed_ok, line_id, hour_no,
                     output_qty, operators_present, downtime_min)
                VALUES (%s, %s, true, %s, %s, %s, %s, %s)""",
                (sender, body, p["line_id"], p["hour_no"],
                 p["output_qty"], p["operators_present"], p["downtime_min"]))
            print(f"OK      {body}")
        else:
            conn.execute("""
                INSERT INTO denimflow.messages (sender, body)
                VALUES (%s, %s)""", (sender, body))
            print(f"SKIPPED {body}")