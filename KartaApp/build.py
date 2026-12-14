"""Assemble the same Luau modules for Studio and the offline contract test."""
from pathlib import Path
import argparse
import subprocess
import tempfile
import xml.etree.ElementTree as ET

here = Path(__file__).resolve().parent
root = here.parent
core = root / "KartaCore" / "src"
ui = (root / "KartaUI/dist/KartaUI.luau").read_text(encoding="utf-8")


def module(name, body):
    return f"local {name} = (function()\n{body}\nend)()\n"


def bundle(test):
    # Only the actual SettingsRegistry closure runs in the standalone CLI.
    if test:
        settings = ui[ui.index("local S = (function()"):ui.index("local Typography = (function()")]
        output = settings + "\nlocal UI = {SettingsRegistry=S.Registry}\n"
    else:
        output = module("UI", ui)
    for name in ("Registry", "Diagnostics", "Lifecycle", "Scheduler"):
        source = (core / (name + ".luau")).read_text(encoding="utf-8")
        for dep in ("Registry", "Diagnostics"):
            source = source.replace(f'local {dep} = require("./{dep}")', "")
        if "require(" in source:
            raise ValueError(f"Unresolved dependency in {name}")
        output += module(name, source)
    output += module("create", (here / "Model.luau").read_text(encoding="utf-8"))
    entry = "tests/Contracts.luau" if test else "View.luau"
    return output + (here / entry).read_text(encoding="utf-8")


def build_place(source, path):
    doc = ET.Element("roblox", version="4")
    parent = doc
    for i, kind in enumerate(("StarterPlayer", "StarterPlayerScripts", "LocalScript")):
        parent = ET.SubElement(parent, "Item", {"class": kind, "referent": f"RBX{i}"})
        props = ET.SubElement(parent, "Properties")
        ET.SubElement(props, "string", name="Name").text = "Workbench" if i == 2 else kind
    ET.SubElement(props, "ProtectedString", name="Source").text = source
    ET.ElementTree(doc).write(path, encoding="utf-8")
    assert ET.parse(path).find(".//ProtectedString").text == source


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--cli", default="luau")
    parser.add_argument("--out", type=Path)
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as tmp:
        spec = Path(tmp) / "spec.luau"
        spec.write_text(bundle(True), encoding="utf-8")
        subprocess.run([args.cli, str(spec)], check=True, timeout=60)
    if args.out:
        args.out.mkdir(parents=True, exist_ok=True)
        client = bundle(False)
        (args.out / "Workbench.client.luau").write_text(client, encoding="utf-8")
        build_place(client, args.out / "Workbench.rbxlx")
        with tempfile.TemporaryDirectory() as tmp:
            check = Path(tmp) / "parse.luau"
            check.write_text("if not game then return end\n" + client, encoding="utf-8")
            subprocess.run([args.cli, str(check)], check=True, timeout=60)
        # Detached Studio smoke module. Never parent its ScreenGui to the place.
        needle = "local window = UI:CreateApp({"
        assert client.count(needle) == 1
        detached = client.replace(needle, "local testGui = Instance.new('ScreenGui')\n" +
            needle + "ScreenGui=testGui, Viewport=Vector2.new(1280,720),")
        smoke = (here / "tests/Studio.luau").read_text(encoding="utf-8")
        (args.out / "StudioSmoke.luau").write_text(detached + "\n" + smoke, encoding="utf-8")
