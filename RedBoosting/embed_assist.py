"""Refresh only the Boost installer and its Manual Assist argument in release."""
import argparse
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
UI = ROOT / "KartaUI" / "integration"
CORE = ROOT / "KartaCore" / "FarmingFoundation"
BEGIN = "-- BEGIN RED MANUAL ASSIST"
END = "-- END RED MANUAL ASSIST"


def unique(text, token):
    index = text.find(token)
    if index < 0 or text.find(token, index + 1) >= 0:
        raise ValueError(f"Expected exactly one occurrence of {token!r}")
    return index


def source(path, dependency=None):
    text = path.read_text(encoding="utf-8").rstrip("\n")
    if dependency:
        lines = text.split("\n")
        if lines.count(dependency) != 1:
            raise ValueError(f"{path.name} must contain exactly one {dependency!r} line")
        lines.remove(dependency)
        text = "\n".join(lines)
    if not text.strip():
        raise ValueError(f"Empty source in {path.name}")
    return text


def assist_block() -> str:
    """Return a complete marked Luau table entry, including the final LF."""
    snapshot = source(CORE / "RedBoostSnapshot.luau")
    policy = source(CORE / "RedBoostOrchestrator.luau",
                    'local Snapshot = require("./RedBoostSnapshot")')
    adapter = source(UI / "ManualAssist.luau",
                     'local Orchestrator = require("../../KartaCore/FarmingFoundation/RedBoostOrchestrator")')
    return (
        f"\t\t{BEGIN}\n"
        "\t\tassist=(function()\n"
        f"\t\t\tlocal Snapshot = (function()\n{snapshot}\n\t\t\tend)()\n"
        f"\t\t\tlocal Orchestrator = (function()\n{policy}\n\t\t\tend)()\n"
        f"\t\t\tlocal make = (function()\n{adapter}\n\t\t\tend)()\n"
        "\t\t\treturn function(api, env) return make(api, env, state, tracked, localPlayer) end\n"
        "\t\tend)(),\n"
        f"\t\t{END}\n"
    )


def embed(raw: bytes) -> bytes:
    """Replace two bounded spans. Reject ambiguous anchors before writing anything."""
    newline = "\r\n" if b"\r\n" in raw else "\n"
    text = raw.decode("utf-8")
    content = text.replace(newline, "")
    if "\r" in content or "\n" in content:
        raise ValueError("Mixed or unsupported line endings in release")
    text = text.replace(newline, "\n")
    start = unique(text, "-- BEGIN LIVE BOOST HELPER")
    end = unique(text, "-- END LIVE BOOST HELPER")
    live = text[start:end]
    opener = "\n\tlocal install = (function()\n"
    closer = "\n\tend)()\n"
    call = "\n\tinstall(ui,{\n"
    body = unique(live, opener) + len(opener)
    tools_start = unique(live, "\tlocal Tools = (function()\n")
    tail = unique(live[:tools_start], closer)
    slot = unique(live, call) + len(call)
    tools = unique(live, "\t\ttools=Tools,")
    if not body < tail < slot <= tools or tail + len(closer) != tools_start:
        raise ValueError("Unexpected Boost installer layout")

    previous = live[slot:tools]
    if BEGIN in text or END in text:
        unique(text, BEGIN)
        unique(text, END)
        if not (previous.startswith(f"\t\t{BEGIN}\n") and previous.endswith(f"\t\t{END}\n")):
            raise ValueError("Misplaced Manual Assist markers")
    elif previous:
        raise ValueError("Unexpected content before tools=Tools")

    boost = source(UI / "Boost.luau")
    updated = live[:body] + boost + live[tail:slot] + assist_block() + live[tools:]
    return (text[:start] + updated + text[end:]).replace("\n", newline).encode("utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--check", action="store_true", help="fail if release is out of date")
    mode.add_argument("--write", action="store_true", help="update release if needed")
    args = parser.parse_args()
    release = ROOT / "release"
    try:
        raw = release.read_bytes()
        updated = embed(raw)
        if updated != raw:
            if args.check:
                raise SystemExit("Manual Assist is stale. Run python RedBoosting/embed_assist.py --write")
            release.write_bytes(updated)
            print("Updated Manual Assist in release")
        else:
            print("Manual Assist in release is current")
    except (OSError, ValueError) as error:
        raise SystemExit(str(error)) from error


if __name__ == "__main__":
    main()
