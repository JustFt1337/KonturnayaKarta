"""Run from any directory. Each spec gets a fresh VM."""
from pathlib import Path
import subprocess
import sys
import time

root = Path(__file__).resolve().parent
cli = sys.argv[1] if len(sys.argv) > 1 else "luau"
tests = sorted((root / "tests").rglob("*.luau"))
if not tests:
    raise SystemExit("No KartaCore tests found")
for script in tests + [root / "demo" / "Main.luau"]:
    start = time.perf_counter()
    subprocess.run([cli, str(script)], check=True, timeout=90)
    print(f"{script.relative_to(root)} {time.perf_counter()-start:.4f}s", flush=True)
