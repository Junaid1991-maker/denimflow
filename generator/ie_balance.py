import math
from db import get_conn

STYLE = "DF-RG01"
OPERATORS = 34

with get_conn() as conn:
    ops = conn.execute("""
        SELECT op_seq, op_name, sam FROM denimflow.operations
        WHERE style_code = %s ORDER BY op_seq""", (STYLE,)).fetchall()

total_sam = sum(float(sam) for _, _, sam in ops)
takt = total_sam / OPERATORS


def balance(cycle):
    stations, current, load = [], [], 0.0
    for seq, name, sam in ops:
        sam = float(sam)
        if sam > cycle:
            if current:
                stations.append((current, 1, load))
                current, load = [], 0.0
            n = math.ceil(sam / cycle)
            stations.append(([seq], n, sam / n))
        elif load + sam <= cycle:
            current.append(seq)
            load += sam
        else:
            stations.append((current, 1, load))
            current, load = [seq], sam
    if current:
        stations.append((current, 1, load))
    return stations


cycle = takt
while True:
    stations = balance(cycle)
    if sum(n for _, n, _ in stations) <= OPERATORS:
        break
    cycle += 0.01

used = sum(n for _, n, _ in stations)
bottleneck = max(stations, key=lambda s: s[2])
output_hr = 60 / bottleneck[2]
balance_eff = total_sam / (used * bottleneck[2]) * 100

for i, (seqs, n, mins) in enumerate(stations, start=1):
    flag = "  <-- BOTTLENECK" if mins == bottleneck[2] else ""
    print(f"St {i:2}: ops {seqs}, {n} op(s), {mins:.2f} min{flag}")

print(f"\nTakt {takt:.2f} min | cycle {cycle:.2f} min | operators used {used} of {OPERATORS}")
print(f"Line output {output_hr:.0f} pcs/hr | balance efficiency {balance_eff:.0f}%")