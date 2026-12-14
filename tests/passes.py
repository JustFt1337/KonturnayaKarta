"""Only the pinned R6 scheduler and two passes, with a synthetic host."""
from pathlib import Path
import hashlib, subprocess, sys, tempfile
root = Path(__file__).resolve().parents[1]
src = (root / "release").read_text(encoding="utf8")
path = root / "DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt"
r6 = path.read_text(encoding="utf8")
blob = r6.encode()
assert hashlib.sha1(b"blob " + str(len(blob)).encode() + b"\0" + blob).hexdigest() == "bf4ebd3d3434f531c6676dbe52883bcd372a8d95"
lines = r6.splitlines()
ref = "local " + "\n".join(lines[153:197]).lstrip() + "\n" + "\n".join(lines[46028:46182])
diag = src.split("Profiles.Diagnostics = (function()\n", 1)[1].split("\nend)()", 1)[0]
body = src.split("-- BEGIN LOCAL SERVICES\n", 1)[1].split("-- END LOCAL SERVICES", 1)[0]
# Restore the a0d9c48 experiment only in the isolated comparison chunk.
assert "newPasses" not in src
archive = (root / "tests/ArchivedPasses.luau").read_text(encoding="utf8")
export = "    return table.freeze({own=own,"
assert body.count(export) == 1
anchor = "    -- A report has one pending timer"
assert body.count(anchor) == 1
body = body.replace(anchor, archive + anchor).replace(export, "    return table.freeze({newPasses=newPasses, own=own,")
spec = (root / "tests/Passes.luau").read_text(encoding="utf8")
code = "local Profiles={Diagnostics=(function()\n" + diag + "\nend)()}\n" + body + spec.replace("-- PINNED R6", ref)
with tempfile.TemporaryDirectory() as tmp:
    test = Path(tmp) / "passes.luau"
    test.write_text(code, encoding="utf8")
    subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau", str(test)], check=True, timeout=60)
