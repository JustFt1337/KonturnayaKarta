"""Generate the Stage 1 loader and Stage 2 core from repository sources.

Stage 1 is the generated KartaUI Account entry with the loader modules. Stage 2
is the game core from release with catalogs hydrated from serverData and the
Luraph v15 macros in their documented positions. No manual KartaUI copy.
"""
from __future__ import annotations

import argparse
from pathlib import Path
import subprocess
import sys
import tempfile

if __package__ in (None, ""):
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
    __package__ = "tools.build_pipeline"

from .luau_lexer import tokenize
from .server_data import PROFILE_LISTS

REPO = Path(__file__).resolve().parents[2]
ORIGIN = "https://getkarta.store"
BOT = "KKarta_app"
BEGIN_ACCOUNT = "-- BEGIN NATIVE KK ACCOUNT\n"
END_ACCOUNT = "-- END NATIVE KK ACCOUNT\n"
PLACEHOLDER = "__KARTA_LPH_FUNC_KEY__"
STAGE1 = "stage1_loader.luau"
STAGE2 = "stage2_core.luau"
CONNECT_RECEIVERS = frozenset({"Heartbeat", "RenderStepped", "Stepped", "heartbeat"})


def _read(path: Path) -> str:
    return path.read_text(encoding="utf-8-sig")


def _account_entry() -> str:
    """Ask the existing KartaUI builder for the account block, not a copy."""
    with tempfile.TemporaryDirectory(prefix="karta-account-") as temporary:
        output = Path(temporary) / "native.luau"
        result = subprocess.run(
            [sys.executable, str(REPO / "KartaUI/account/build.py"), str(output),
             "--origin", ORIGIN, "--bot", BOT],
            cwd=REPO, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
            stderr=subprocess.PIPE, timeout=120,
        )
        if result.returncode:
            raise ValueError("KartaUI account builder failed")
        source = _read(output)
    if source.count(BEGIN_ACCOUNT) != 1 or source.count(END_ACCOUNT) != 1:
        raise ValueError("KartaUI account markers are missing")
    entry = source.split(BEGIN_ACCOUNT, 1)[1].split(END_ACCOUNT, 1)[0]
    if entry.count("localFirst = true") != 1:
        raise ValueError("KartaUI account no longer has the expected localFirst default")
    return entry.replace("localFirst = true", "localFirst = false")


def _module(name: str) -> str:
    source = _read(REPO / "KartaUI/account" / name)
    if "\nreturn " not in source and not source.startswith("return "):
        raise ValueError(f"{name} does not return a module")
    return source


def _wrapped(name: str, module_name: str) -> str:
    return (
        f"local {name} = (function()\n"
        + _module(module_name).rstrip()
        + "\nend)()\n"
    )


def _stage1(release: str) -> str:
    preamble = release.split(BEGIN_ACCOUNT, 1)[0].rstrip() + "\n"
    entry = _account_entry().rstrip() + "\n"
    entry, _ = _wrap_hot_loops(entry)
    modules = (
        _wrapped("_KKCrypto", "Crypto.luau")
        + _wrapped("_KKAutoTamper", "AntiTamper.luau")
        + _wrapped("_KKLoaderModule", "Loader.luau")
        + _wrapped("_KKLoaderFlow", "LoaderFlow.luau")
    )
    macros = """if not LPH_OBFUSCATED then
    LPH_ENCFUNC = function(f) return f end
    LPH_NO_VIRTUALIZE = function(f) return f end
    LPH_JIT = function(f) return f end
    LPH_JIT_MAX = function(f) return f end
end
"""
    capture = """
local _kkCompile = loadstring
local _kkHttp = http_request or request
local _kkEnv = {
    loadstring = _kkCompile,
    islclosure = islclosure,
    debug = debug,
    pcall = pcall,
    rawget = rawget,
    http_request = http_request,
    request = request,
    load = load,
    getgenv = getgenv,
    identifyexecutor = identifyexecutor,
}
local _kkScanOk, _kkScan = pcall(_KKAutoTamper.detect, _kkEnv)
if not _kkScanOk or type(_kkScan) ~= "table" then
    _kkScan = { signals = {}, codes = {}, executor = "unknown", blocked = false }
end
"""
    body = """
local _kkFlow = _KKLoaderFlow({
    crypto = _KKCrypto,
    loaderModule = _KKLoaderModule,
    autoTamper = _KKAutoTamper,
    environment = _kkEnv,
    scan = _kkScan,
    kk = kk,
    game = game,
    compile = _kkCompile,
    request = _kkHttp,
    channel = "release",
    task = task,
})
_kkFlow.run()
"""
    return preamble + macros + modules + capture + entry + body


def _significant(source: str):
    return [token for token in tokenize(source) if token.kind not in ("space", "comment")]


def _matching(tokens, start: int, opening: str, closing: str) -> int:
    depth = 0
    for index in range(start, len(tokens)):
        text = tokens[index].text
        if text == opening:
            depth += 1
        elif text == closing:
            depth -= 1
            if depth == 0:
                return index
    raise ValueError("Unbalanced table literal")


def _catalog_edits(source: str) -> list[tuple[int, int, str]]:
    tokens = _significant(source)
    findings = []

    def local_table(name: str, replacement: str):
        for index in range(len(tokens) - 3):
            if (tokens[index].text == "local" and tokens[index + 1].text == name
                    and tokens[index + 2].kind == "symbol" and tokens[index + 2].text == "="
                    and tokens[index + 3].kind == "symbol" and tokens[index + 3].text == "{"):
                start = index
                opening = index + 3
                end = _matching(tokens, opening, "{", "}")
                findings.append((tokens[start].start, tokens[end].end, replacement))
                return
        raise ValueError(f"Missing catalog declaration: {name}")

    local_table("planterInfo", "local planterInfo = _kkHydrated.planterInfo")
    local_table("locations", "local locations = _kkHydrated.locations")

    for name in sorted(PROFILE_LISTS):
        found = False
        for index in range(len(tokens) - 4):
            if (tokens[index].text == "Profiles" and tokens[index + 1].text == "."
                    and tokens[index + 2].text == name and tokens[index + 3].text == "="
                    and tokens[index + 4].kind == "symbol" and tokens[index + 4].text == "{"):
                end = _matching(tokens, index + 4, "{", "}")
                findings.append((tokens[index].start, tokens[end].end,
                                 f"Profiles.{name} = _kkHydrated.Profiles.{name}"))
                found = True
                break
        if not found:
            raise ValueError(f"Missing Profiles list: {name}")

    findings.sort()
    for left, right in zip(findings, findings[1:]):
        if left[1] > right[0]:
            raise ValueError("Overlapping catalog edits")
    return findings


def _replace_catalogs(source: str) -> str:
    for start, end, replacement in sorted(_catalog_edits(source), reverse=True):
        source = source[:start] + replacement + source[end:]
    forbidden = ["local planterInfo = {", "local locations = {"]
    forbidden.extend(f"Profiles.{name} = {{" for name in sorted(PROFILE_LISTS))
    for forbidden in forbidden:
        if forbidden in source:
            raise ValueError(f"Catalog literal survived: {forbidden}")
    return source


def _wrap_hot_loops(source: str) -> tuple[str, int]:
    tokens = _significant(source)
    inserts = []
    for index in range(3, len(tokens)):
        if tokens[index].text != "Connect" or tokens[index].kind != "name":
            continue
        if tokens[index - 1].text != ":" or tokens[index - 2].text not in CONNECT_RECEIVERS:
            continue
        if index + 1 >= len(tokens) or tokens[index + 1].text != "(":
            continue
        end = _matching(tokens, index + 1, "(", ")")
        inserts.append((tokens[index + 1].end, tokens[end].start))
    if not inserts:
        raise ValueError("No Heartbeat/RenderStepped loops found for LPH_NO_VIRTUALIZE")
    for start, end in sorted(inserts, reverse=True):
        source = source[:start] + "LPH_NO_VIRTUALIZE(" + source[start:end] + ")" + source[end:]
    return source, len(inserts)


def _stage2(release: str) -> tuple[str, int]:
    core = release.split(END_ACCOUNT, 1)[1].lstrip("\n")
    core = _replace_catalogs(core)
    core, wrapped = _wrap_hot_loops(core)
    server_data = _read(REPO / "KartaConfig/ServerData.luau").rstrip()
    header = f"""-- Stage 2 core. Generated from the repository release by build_stages.py.
local kk, serverData, funcKey, watermarkId = ...

if not LPH_OBFUSCATED then
    LPH_ENCFUNC = function(f) return f end
    LPH_NO_VIRTUALIZE = function(f) return f end
    LPH_JIT = function(f) return f end
    LPH_JIT_MAX = function(f) return f end
end

if type(kk) ~= "table" or type(kk.UI) ~= "table"
    or type(kk.stage) ~= "function" or type(kk.attach) ~= "function"
    or type(kk.reveal) ~= "function" or type(kk.bindStatistics) ~= "function"
    or type(kk.finishStatistics) ~= "function" then return end
if type(serverData) ~= "table" or serverData.schemaVersion ~= 1 then return end
if type(funcKey) ~= "string" or #funcKey ~= 64 or not funcKey:match("^[0-9a-fA-F]+$") then return end
if type(watermarkId) ~= "string" or #watermarkId < 1 or #watermarkId > 64 then return end

local _kkDecodeServerData = (function()
{server_data}
end)()
local _kkHydrated = _kkDecodeServerData(serverData)
if not _kkHydrated then return end

LPH_ENCFUNC(function()
local _kkWatermark = function() return watermarkId end
local _kkKeepWatermark = _kkWatermark
{core.rstrip()}
end, "{PLACEHOLDER}", funcKey)()
"""
    if header.count(PLACEHOLDER) != 1:
        raise ValueError("Stage 2 must contain one LPH_ENCFUNC key placeholder")
    return header, wrapped


def build(release: str | None = None) -> tuple[str, str, dict]:
    if release is None:
        release = _read(REPO / "release")
    stage1 = _stage1(release)
    stage2, wrapped = _stage2(release)
    stats = {
        "stage1_bytes": len(stage1.encode()),
        "stage2_bytes": len(stage2.encode()),
        "hot_loops": wrapped,
        "stage1_macros": stage1.count("LPH_NO_VIRTUALIZE("),
        "stage2_macros": stage2.count("LPH_NO_VIRTUALIZE("),
    }
    return stage1, stage2, stats


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-dir", type=Path, default=REPO)
    parser.add_argument("--check", action="store_true", help="Verify tracked outputs match generation")
    args = parser.parse_args(argv)
    try:
        stage1, stage2, stats = build()
    except (ValueError, OSError) as error:
        print(f"Stage build failed: {error}", file=sys.stderr)
        return 1
    outputs = (("stage1_loader.luau", stage1), ("stage2_core.luau", stage2))
    if args.check:
        for name, content in outputs:
            path = args.output_dir / name
            if not path.is_file() or _read(path) != content:
                print(f"{name} is out of date", file=sys.stderr)
                return 1
        print("Stage outputs match repository sources")
        return 0
    args.output_dir.mkdir(parents=True, exist_ok=True)
    for name, content in outputs:
        (args.output_dir / name).write_bytes(content.encode("utf-8"))
    print(
        f"Stage 1: {stats['stage1_bytes']} bytes; Stage 2: {stats['stage2_bytes']} bytes; "
        f"LPH_NO_VIRTUALIZE blocks: Stage 1 {stats['stage1_macros']}, Stage 2 {stats['hot_loops']}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
