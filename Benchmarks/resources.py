"""Summarize fresh-process paired trials. Reject partial or reordered logs."""
import math
import statistics
import sys
from pathlib import Path

print("| Model | First ms | CPU % | End RSS MiB | Peak RSS MiB | Late frames |")
print("|---|---:|---:|---:|---:|---:|")
rows = []
models = set()
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.endswith(".model3.json"):
        if rows:
            raise ValueError("Partial block")
        name = Path(line).name.removesuffix(".model3.json")
        if name in models:
            raise ValueError("Duplicate model")
    elif line.startswith("RESOURCE "):
        _, engine, *fields = line.split()
        if engine != ("official", "native", "native", "official")[len(rows)]:
            raise ValueError("Expected ABBA")
        values = dict(item.split("=") for item in fields)
        row = [float(values[key]) for key in ("first_ms","cpu_pct","rss_mib","peak_mib","late")]
        if not all(math.isfinite(v) and v > 0 for v in row[:-1]):
            raise ValueError(row)
        rows.append(row)
        if len(rows) == 4:
            cells = []
            for j in range(5):
                pair = []
                for group in ((0,3),(1,2)):
                    v = [rows[i][j] for i in group]
                    pair.append(str(int(sum(v))) if j == 4 else f"{statistics.mean(v):.2f}")
                cells.append(" / ".join(pair))
            print("|",name,"|"," | ".join(cells),"|")
            models.add(name)
            rows = []
if rows or not models:
    raise ValueError("Missing trials")
