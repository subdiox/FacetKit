"""Create a local Hiyori test fixture for translation scales and weighted outputs."""
import json
from pathlib import Path
import sys

src = Path(sys.argv[1]).resolve()
dst = Path(sys.argv[2]) / "Variant"
dst.mkdir(parents=True, exist_ok=True)
manifest = json.loads((src / "Hiyori.model3.json").read_text())
refs = manifest["FileReferences"]
rig = json.loads((src / refs["Physics"]).read_text())
rig["Meta"]["Fps"] = 37
for i, strand in enumerate(rig["PhysicsSettings"]):
    for out in strand["Output"]:
        out["Weight"] = 53
        if i < 2:
            out["Type"] = ["X", "Y"][i]
for name in [refs["Moc"], *refs["Textures"]]:
    target = dst / name
    target.parent.mkdir(parents=True, exist_ok=True)
    if not target.exists():
        target.symlink_to(src / name)
# Only the standalone oracle reads this manifest. Swift uses the original
# asset plus the generated physics file so no symlink bypass is required.
(dst / "variant.physics3.json").write_text(json.dumps(rig, indent=2, ensure_ascii=False))
(dst / "Variant.model3.json").write_text(json.dumps({"FileReferences":{
    "Moc":refs["Moc"], "Textures":refs["Textures"], "Physics":"variant.physics3.json"}}))
