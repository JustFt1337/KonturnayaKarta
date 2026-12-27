"""Exercise the release's speed estimator, WalkSpeed owner and regular tween."""
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
src = (root / "release").read_text(encoding="utf-8")
spec = (root / "tests/Motion.luau").read_text(encoding="utf-8")
for section, start, end in (
    ("SPEED", "-- BEGIN WALK SPEED CHECK", "-- END WALK SPEED CHECK"),
    ("OWNER", "function state.releasePreciseSpeed(", "-- END WALK SPEED OWNER"),
    ("TWEEN", "tweenTo = function(position2, gentle, skipCaveCheck, approach)", "local function travelTo("),
):
    assert src.count(start) == 1
    i = src.index(start)
    spec = spec.replace("-- INSERT " + section, src[i:src.index(end, i)])

with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp) / "Motion.luau"
    path.write_text(spec, encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(path)], check=True, timeout=15)

    align = (root / "tests/AlignMotion.luau").read_text(encoding="utf-8")
    begin = src.index("function state.alignMotion(request")
    end = src.index("\n\ttweenTo = function(position2", begin)
    align = align.replace("-- INSERT ALIGN", src[begin:end])
    path = Path(tmp) / "AlignMotion.luau"
    path.write_text(align, encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(path)], check=True, timeout=15)
