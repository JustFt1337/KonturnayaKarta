"""Exercise the Hub Field adapter extracted from release with mocked Roblox objects."""

from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
BEGIN = "-- BEGIN HUB FIELD ADAPTER"
END = "-- END HUB FIELD ADAPTER"


def main():
    luau = sys.argv[1] if len(sys.argv) > 1 else "luau"
    release = (ROOT / "release").read_text(encoding="utf-8")
    start = release.index(BEGIN)
    finish = release.index(END, start) + len(END)
    template = (ROOT / "tests" / "HubField.luau").read_text(encoding="utf-8")
    source = template.replace("-- INSERT HUB FIELD ADAPTER", release[start:finish])
    with tempfile.TemporaryDirectory() as folder:
        generated = Path(folder) / "HubField.generated.luau"
        generated.write_text(source, encoding="utf-8")
        result = subprocess.run([luau, str(generated)])
    raise SystemExit(result.returncode)


if __name__ == "__main__":
    main()
