import re

LINE = r"\bL(?:ine)?\s*(\d+)"                      # L4, Line 4
HOUR = r"\b(?:h(?:r|our)?|ghanta)\s*(\d+)"         # h3, hr3, hour 3, ghanta 3
PCS  = r"(\d+)\s*pcs|output\s*(\d+)"               # 82 pcs, output 82
OPS  = r"(\d+)\s*ops"                              # 36 ops
DOWN = r"(?:down|band)\s*(\d+)\s*(min|h|ghant)"    # down 20 min, band 2 ghante


def find_number(pattern, text):
    m = re.search(pattern, text, re.IGNORECASE)
    if not m:
        return None
    return int(next(g for g in m.groups() if g))


def find_downtime(text):
    m = re.search(DOWN, text, re.IGNORECASE)
    if not m:
        return None
    amount = int(m.group(1))
    return amount if m.group(2).lower() == "min" else amount * 60


def parse(text):
    result = {
        "line_id": find_number(LINE, text),
        "hour_no": find_number(HOUR, text),
        "output_qty": find_number(PCS, text),
        "operators_present": find_number(OPS, text),
        "downtime_min": find_downtime(text),
    }
    has_output = result["hour_no"] and result["output_qty"] is not None
    if result["line_id"] and (has_output or result["downtime_min"]):
        return result
    return None


if __name__ == "__main__":
    samples = [
        "L4 hr3 82pcs 36 ops",
        "Line 7 hour 5 - 64 pcs, 38 ops, machine down 20 min",
        "l10 H1 40 PCS",
        "Line 5 ghanta 6 output 72",
        "L7 machine FOA band 2 ghante se",
        "good morning sir",
    ]
    for s in samples:
        print(s)
        print("   ->", parse(s))