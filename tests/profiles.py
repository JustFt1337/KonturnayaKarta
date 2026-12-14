"""Exercise only the pure data block. Never run release."""
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
source = (root / "release").read_text(encoding="utf-8")
body = source.split("-- BEGIN PROFILE DATA\n", 1)[1].split("-- END PROFILE DATA", 1)[0]
spec = (root / "tests/Profiles.luau").read_text(encoding="utf-8")
with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp) / "profiles.luau"
    path.write_text(body + "\n" + spec, encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau", str(path)], check=True, timeout=30)
