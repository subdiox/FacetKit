"""Turn an ABBA benchmark log into a comparison table, rejecting incomplete runs."""
import statistics
import sys
from pathlib import Path

print("| Model | Official µs | FacetKit µs | Reduction | Official P95 | FacetKit P95 | MAE |")
print("|---|---:|---:|---:|---:|---:|---:|")
models = 0
name = None
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.endswith(".model3.json"):
        if name is not None:
            raise ValueError(f"Missing results for {name}")
        name = Path(line).name.removesuffix(".model3.json")
        rows = []
    elif line.startswith(("Cubism ", "FacetKit ")):
        label, encode, gpu, elapsed = line.split()
        rows.append((label, *map(float, elapsed.split("/"))))
    elif line.startswith("MAE "):
        if name is None or [r[0] for r in rows] != ["Cubism","FacetKit","FacetKit","Cubism"]:
            raise ValueError("Expected one ABBA block")
        official, native = [
            [statistics.mean(rows[i][k] for i in ids) for k in (1, 2)]
            for ids in ((0,3), (1,2))
        ]
        reduction = 1 - native[0] / official[0]
        print(f"| {name} | {official[0]:.2f} | {native[0]:.2f} | {reduction:.1%} | "
              f"{official[1]:.2f} | {native[1]:.2f} | {line.split()[1]} |")
        models += 1
        name = None
    elif "ERROR:" in line or "error:" in line:
        raise ValueError(line)
if not models or name:
    raise ValueError("Incomplete benchmark log")
