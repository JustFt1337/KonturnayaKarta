"""Execute the release report paths in isolation, using only fake I/O."""
from pathlib import Path
import subprocess, sys, tempfile
root = Path(__file__).resolve().parents[1]
src = (root / "release").read_text(encoding="utf8")
def section(start, end):
    return src[src.index(start):src.index(end, src.index(start))]

code = "local warn=function() end\nlocal Profiles={}\n"
code += section("Profiles.Diagnostics = (function()", "\nend)()") + "\nend)()\n"
code += section("-- BEGIN LOCAL SERVICES", "-- END LOCAL SERVICES")
reports = section("threads.Add = function", "connections.Add = function")
reports += section("local reporting = {", "local toyUse =")
reports += section("-- BEGIN REPORT LOGS", "-- END REPORT LOGS")
reports += section("-- BEGIN REPORT TRANSPORT", "reporting.macroPayload =")
reports += section("reporting.inventoryPayload =", "reporting.hivePayload =")
reports += section("-- BEGIN DASHBOARD CYCLE", "-- END DASHBOARD CYCLE")
assert 'threads:Add("dashboard"' not in src and 'threads:Add("webhookgraph"' not in src
spec = "ReportBench" if "--bench" in sys.argv else "Reports"
code += (root / f"tests/{spec}.luau").read_text(encoding="utf8").replace("-- INSERT REPORT CODE", reports)
with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp) / "reports.luau"
    path.write_text(code, encoding="utf8")
    subprocess.run([sys.argv[1], str(path)], check=True, timeout=60)
