import re

PATTERN = re.compile(
    r"L(?:ine)?\s*(\d+)"          # line number:  L4, Line 4, L 4
    r".*?h(?:r|our)?\s*(\d+)"     # hour number:  h3, hr3, hour 3
    r".*?(\d+)\s*pcs"             # output:       82pcs, 82 pcs
    r"(?:.*?(\d+)\s*ops)?",       # operators (optional): 36 ops
    re.IGNORECASE,
)


def parse(text):
    m = PATTERN.search(text)
    if not m:
        return None
    line, hour, pcs, ops = m.groups()
    return {
        "line_id": int(line),
        "hour_no": int(hour),
        "output_qty": int(pcs),
        "operators_present": int(ops) if ops else None,
    }


if __name__ == "__main__":
    samples = [
        "L4 hr3 82pcs 36 ops",
        "Line 7 hour 5 - 64 pcs, 38 ops, machine down 20 min",
        "l10 H1 40 PCS",
        "good morning sir",
    ]
    for s in samples:
        print(f"{s!r:55} -> {parse(s)}")