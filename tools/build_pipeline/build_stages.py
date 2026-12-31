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

from .luau_cli import parse_source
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
HOT_FUNCTIONS = frozenset("""
    tracked.syncTokens tracked.fieldTokens
    tokenRank tokenDeadlines chooseTokens pickTarget target
    dispatchTarget collectToken state.fieldSnapshot state.chooseFarmField
    state.walk state.shortWalk state.preciseRoute state.preciseRefreshSkip
    state.preciseInField state.precisionTarget state.precisionSnapshot
    state.precisionMaintainTarget state.pacePreciseTarget state.gliderTokenDeadline
    state.segmentBlocked state.specialTarget state.commonTarget state.dupeTarget
    state.lobTarget state.focusLobTarget state.speedEstimate state.updatePreciseWorld
    findPath buildAvoidGrid followPreciseRoute fieldCorners GliderController.DashTo
    walkTo walkRing walkOnto move precise steer
    state.antScan state.antTokenThreat state.collectLob state.collectPetal
    state.collectBossLoot analyzeTokenCombo executeTokenPlan Core.executePlan
    scan render refreshTile kuApplyFilter kuRefreshDetails kuAutoSelect
    kuRefreshHive renderCard updateAutoInfo
""".split())

# Official Luraph Macro SDK (MIT, Copyright (c) 2024 CorruptedMemes LLC):
# https://github.com/Luraph/macrosdk. It provides the exact v15 global shims.
MACRO_SDK = r"""-- Luraph Macro SDK (https://github.com/Luraph/macrosdk)
-- MIT License. Copyright (c) 2024 CorruptedMemes LLC.
-- Permission is hereby granted, free of charge, to any person obtaining a copy
-- of this software and associated documentation files (the "Software"), to deal
-- in the Software without restriction, including without limitation the rights
-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
-- copies of the Software, and to permit persons to whom the Software is
-- furnished to do so, subject to the following conditions:
-- The above copyright notice and this permission notice shall be included in all
-- copies or substantial portions of the Software.
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
-- SOFTWARE.
if not LPH_OBFUSCATED then

    -- Macros:

    LPH_ENCSTR = function(n) return n end
    LPH_ENCNUM = function(n) return n end

    LPH_STRENC = function(n) return n end
    LPH_NUMENC = function(n) return n end

    if buffer then

        local buffer_fromstring = buffer.fromstring

        LPH_ENCBUF = function(n) return buffer_fromstring(n) end
        LPH_BUFENC = function(n) return buffer_fromstring(n) end

    end

    LPH_CRASH = function() end

    do

        local table_unpack = table.unpack or unpack
        local table_pack = table.pack or function(...) return { n = select("#", ...), ... } end

        local __stackalloc = { }
        __stackalloc.__index = __stackalloc

        __stackalloc.clear = function(self, first, last)

            first = first or self.__base
            last = last or self.__end

            for i = first, last do self[i] = nil end

        end

        __stackalloc.unpack = function(self, first, last)

            first = first or self.__base
            last = last or self.__end

            return table_unpack(self, first, last)

        end

        __stackalloc.pack = function(self, first, last)

            first = first or self.__base
            last = last or self.__end

            return table_pack(table_unpack(self, first, last))

        end

        __stackalloc.__len = function(self) return self.__size end

        LPH_STACKALLOC = function(size, base)

            base = base or 1

            local allocation = { }
            allocation.__size = size
            allocation.__base = base
            allocation.__end = base + size - 1

            return setmetatable(allocation, __stackalloc)

        end

    end

    LPH_PRECHECK = function(check) check() end

    LPH_REWRITE = function(e) return e end
    LPH_ASSUME = function(e) return e end
    LPH_OPAQUE = function(e) return e end

    -- Attributes:

    local __attribute = function() end

    LPH_ATTRIBUTES = __attribute

    ENCRYPT = __attribute

    VM = __attribute
    PRESET = __attribute
    OPTIMIZE = __attribute
    NO_UPVALUES = __attribute
    ERROR_HANDLING = __attribute
    UNSAFE_ENVIRONMENT = __attribute

    UNROLL = __attribute
    INLINE = __attribute

    TRANSFORM = __attribute

    -- VM Options:

    NONE = __attribute
    OPAL = __attribute
    ONYX = __attribute

    -- PRESET Options:

    FAST = __attribute
    BALANCED = __attribute
    SECURE = __attribute

    -- TRANSFORM Options:

    EXTRACT = __attribute
    CONTROL_FLOW = __attribute
    REWRITE_NAMECALLS = __attribute

    -- EXTRACT Options:

    GLOBALS = __attribute
    CONSTANTS = __attribute

end
"""


class _Offsets:
    """Luau columns count bytes; Python source offsets count code points."""

    def __init__(self, source: str):
        self.lines = source.split("\n")
        self.starts = [0]
        for line in self.lines:
            self.starts.append(self.starts[-1] + len(line) + 1)

    def point(self, location: str) -> int:
        row, byte = map(int, location.split(","))
        line = self.lines[row]
        if not line.isascii():
            byte = len(line.encode("utf-8")[:byte].decode("utf-8"))
        return self.starts[row] + byte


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


def _wrapped(name: str, module_name: str, transform=None) -> str:
    source = _module(module_name)
    if transform is not None:
        source = transform(source)
    return (
        f"local {name} = (function()\n"
        + source.rstrip()
        + "\nend)()\n"
    )


def _stage1(release: str) -> str:
    preamble = release.split(BEGIN_ACCOUNT, 1)[0].rstrip() + "\n"
    entry = _account_entry().rstrip() + "\n"
    entry, _ = _wrap_hot_loops(entry)
    modules = (
        _wrapped("_KKCrypto", "Crypto.luau", _mark_crypto_functions)
        + _wrapped("_KKAutoTamper", "AntiTamper.luau")
        + _wrapped("_KKLoaderModule", "Loader.luau")
        + _wrapped("_KKLoaderFlow", "LoaderFlow.luau")
    )
    macros = MACRO_SDK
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


def _walk_ast(node):
    if isinstance(node, list):
        for item in node:
            yield from _walk_ast(item)
    elif isinstance(node, dict):
        yield node
        for key, child in node.items():
            if key != "local" and isinstance(child, (dict, list)):
                yield from _walk_ast(child)


def _mark_crypto_functions(source: str) -> str:
    """Keep Luraph v15 VM off the pure-Luau crypto hot paths."""
    names = {
        "sha256Raw", "compress", "base64Decode", "chacha20Xor",
        "quarterRound", "bytesToHex", "hexToBytes",
    }
    root = parse_source(source)
    offsets = _Offsets(source)
    positions = set()
    for node in _walk_ast(root):
        kind = node.get("type")
        if kind == "AstStatLocalFunction":
            if node.get("name", {}).get("name") in names and node.get("func"):
                location = node["func"].get("body", {}).get("location")
                if isinstance(location, str):
                    positions.add(offsets.point(location.split(" - ")[0]))
        elif kind == "AstStatFunction":
            if node.get("name", {}).get("index") in names and node.get("func"):
                location = node["func"].get("body", {}).get("location")
                if isinstance(location, str):
                    positions.add(offsets.point(location.split(" - ")[0]))
        elif kind == "AstStatAssign":
            for variable, value in zip(node.get("vars", []), node.get("values", [])):
                if (value.get("type") == "AstExprFunction"
                        and variable.get("type") == "AstExprIndexName"
                        and variable.get("index") in names):
                    location = value.get("body", {}).get("location")
                    if isinstance(location, str):
                        positions.add(offsets.point(location.split(" - ")[0]))
    if len(positions) != len(names):
        raise ValueError("Crypto function set changed before LPH_ATTRIBUTES")
    for position in sorted(positions, reverse=True):
        source = source[:position] + "\nLPH_ATTRIBUTES(VM(NONE))\n" + source[position:]
    return source


def _function_definitions(root):
    locals_map, fields_map = {}, {}
    for node in _walk_ast(root):
        kind = node.get("type")
        if kind == "AstStatLocal":
            variables, values = node.get("vars", []), node.get("values", [])
            if len(variables) == len(values):
                for variable, value in zip(variables, values):
                    if value.get("type") == "AstExprFunction":
                        locals_map[variable["location"]] = value
        elif kind == "AstStatLocalFunction":
            name = node.get("name")
            if name:
                locals_map[name["location"]] = node["func"]
        elif kind == "AstStatFunction":
            name = node.get("name", {})
            base = name.get("expr") if name.get("type") == "AstExprIndexName" else None
            if base and base.get("type") == "AstExprLocal":
                fields_map[(base["local"]["location"], name["index"])] = node["func"]
        elif kind == "AstStatAssign":
            variables, values = node.get("vars", []), node.get("values", [])
            if len(variables) == len(values):
                for variable, value in zip(variables, values):
                    if (value.get("type") == "AstExprFunction"
                            and variable.get("type") == "AstExprIndexName"
                            and variable.get("expr", {}).get("type") == "AstExprLocal"):
                        fields_map[(variable["expr"]["local"]["location"], variable["index"])] = value
    return locals_map, fields_map


def _callback_function(argument, locals_map, fields_map):
    kind = argument.get("type")
    if kind == "AstExprFunction":
        return argument
    if kind == "AstExprLocal":
        return locals_map.get(argument.get("local", {}).get("location"))
    if kind == "AstExprIndexName":
        base = argument.get("expr", {})
        if base.get("type") == "AstExprLocal":
            return fields_map.get((base.get("local", {}).get("location"), argument.get("index")))
    return None


def _wrap_hot_loops(source: str) -> tuple[str, int]:
    """Put VM(NONE) inside every per-frame callback body, as v15 requires."""
    root = parse_source(source)
    locals_map, fields_map = _function_definitions(root)
    targets = {}
    for node in _walk_ast(root):
        if node.get("type") != "AstExprCall":
            continue
        func = node.get("func", {})
        if func.get("type") != "AstExprIndexName" or func.get("index") != "Connect":
            continue
        receiver = func.get("expr", {})
        if receiver.get("type") == "AstExprIndexName":
            name = receiver.get("index")
        elif receiver.get("type") == "AstExprLocal":
            name = receiver.get("local", {}).get("name")
        else:
            name = None
        if name not in CONNECT_RECEIVERS:
            continue
        arguments = node.get("args", [])
        if not arguments:
            raise ValueError("Connect call has no callback")
        target = _callback_function(arguments[0], locals_map, fields_map)
        if target is None:
            raise ValueError("Unresolved Heartbeat/RenderStepped callback for VM(NONE)")
        targets[target.get("location")] = target
    if not targets:
        raise ValueError("No Heartbeat/RenderStepped loops found for VM(NONE)")
    offsets = _Offsets(source)
    positions = []
    for function in targets.values():
        location = function.get("body", {}).get("location")
        if not isinstance(location, str):
            raise ValueError("Function body location is missing")
        positions.append(offsets.point(location.split(" - ")[0]))
    for position in sorted(positions, reverse=True):
        source = source[:position] + "\nLPH_ATTRIBUTES(VM(NONE))\n" + source[position:]
    return source, len(positions)


def _ast_name(node) -> str:
    if not isinstance(node, dict):
        return ""
    kind = node.get("type")
    if kind == "AstExprLocal":
        return node.get("local", {}).get("name", "")
    if kind == "AstExprGlobal":
        return node.get("global", "")
    if kind == "AstExprIndexName":
        return _ast_name(node.get("expr")) + "." + str(node.get("index"))
    return ""


def _named_functions(root):
    named = []
    for node in _walk_ast(root):
        kind = node.get("type")
        if kind == "AstStatLocalFunction":
            name = node.get("name", {}).get("name")
            if name and node.get("func"):
                named.append((name, node["func"]))
        elif kind == "AstStatFunction":
            name = _ast_name(node.get("name"))
            if name and node.get("func"):
                named.append((name, node["func"]))
        elif kind in ("AstStatLocal", "AstStatAssign"):
            for variable, value in zip(node.get("vars", []), node.get("values", [])):
                if value.get("type") != "AstExprFunction":
                    continue
                name = (variable.get("name") if kind == "AstStatLocal"
                        else _ast_name(variable))
                if name:
                    named.append((name, value))
    return named


def _already_vm_none(function) -> bool:
    body = function.get("body", {}).get("body", [])
    if not body:
        return False
    first = body[0]
    if first.get("type") != "AstStatExpr":
        return False
    expression = first.get("expr", {})
    if expression.get("type") != "AstExprCall":
        return False
    func = expression.get("func", {})
    return (func.get("global") or func.get("local", {}).get("name")) == "LPH_ATTRIBUTES"


def _mark_stage2_hot_functions(source: str) -> tuple[str, list[str]]:
    """Keep VM off the token, routing, periodic scan and UI list hot paths."""
    root = parse_source(source)
    offsets = _Offsets(source)
    positions, matched, seen = set(), set(), set()
    for name, function in _named_functions(root):
        if name not in HOT_FUNCTIONS:
            continue
        matched.add(name)
        location = function.get("location")
        if location in seen:
            continue
        seen.add(location)
        if _already_vm_none(function):
            continue
        body = function.get("body", {}).get("location")
        if not isinstance(body, str):
            raise ValueError(f"Hot function {name} has no body location")
        positions.add(offsets.point(body.split(" - ")[0]))
    missing = HOT_FUNCTIONS - matched
    if missing:
        raise ValueError("Stage 2 hot function set changed: " + ", ".join(sorted(missing)))
    for position in sorted(positions, reverse=True):
        source = source[:position] + "\nLPH_ATTRIBUTES(VM(NONE))\n" + source[position:]
    return source, sorted(matched)


def _walk_statements(node, depth: int = 0):
    if isinstance(node, list):
        for item in node:
            yield from _walk_statements(item, depth)
    elif isinstance(node, dict):
        if node.get("type") == "AstExprFunction":
            depth += 1
        yield node, depth
        for key, child in node.items():
            if key != "local":
                yield from _walk_statements(child, depth)


def _insert_startup_yields(source: str) -> tuple[str, int]:
    """Yield between Stage 2 startup phases without breaking CLI hosts."""
    root = parse_source(source)
    offsets = _Offsets(source)
    edits, create_app, farm_assignments, stage_calls = [], [], [], {}
    for node, depth in _walk_statements(root):
        kind = node.get("type")
        if kind == "AstStatLocal":
            for value in node.get("values", []):
                if (isinstance(value, dict) and value.get("type") == "AstExprCall"
                        and _ast_name(value.get("func", {})) == "UI.CreateApp"):
                    create_app.append((node, value))
        elif kind == "AstStatAssign" and depth == 0:
            if (any(_ast_name(var) == "farmState" for var in node.get("vars", []))
                    and any(value.get("type") == "AstExprTable" for value in node.get("values", []))):
                farm_assignments.append(node)
        elif kind == "AstStatExpr" and depth == 0:
            expression = node.get("expr", {})
            if (isinstance(expression, dict) and expression.get("type") == "AstExprCall"
                    and _ast_name(expression.get("func", {})) == "kk.stage"):
                arguments = expression.get("args", [])
                if (arguments and isinstance(arguments[0], dict)
                        and arguments[0].get("type") == "AstExprConstantNumber"):
                    stage_calls[arguments[0].get("value")] = node
    if len(create_app) != 1:
        raise ValueError("Expected one KartaUI CreateApp startup call")
    if len(farm_assignments) != 1:
        raise ValueError("Expected one top-level farmState startup assignment")
    for stage in (3, 4):
        if stage not in stage_calls:
            raise ValueError(f"Missing Stage 2 startup boundary kk.stage({stage})")
    statement, call = create_app[0]
    edits.append((offsets.point(statement["location"].split(" - ")[0]), "_kkYield()\n"))
    edits.append((offsets.point(call["location"].split(" - ")[1]), "\n_kkYield()\n"))
    edits.append((offsets.point(farm_assignments[0]["location"].split(" - ")[0]), "_kkYield()\n"))
    for stage in (3, 4):
        edits.append((offsets.point(stage_calls[stage]["location"].split(" - ")[0]), "_kkYield()\n"))
    by_position = {}
    for position, text in edits:
        by_position[position] = by_position.get(position, "") + text
    for position in sorted(by_position, reverse=True):
        source = source[:position] + by_position[position] + source[position:]
    helper = (
        "local function _kkYield()\n"
        "    if type(task) == \"table\" and type(task.wait) == \"function\" then\n"
        "        task.wait()\n"
        "    end\n"
        "end\n"
    )
    return helper + source, len(edits)


def _stage2(release: str) -> tuple[str, int, list[str], int]:
    core = release.split(END_ACCOUNT, 1)[1].lstrip("\n")
    core = _replace_catalogs(core)
    core, wrapped = _wrap_hot_loops(core)
    core, hot_names = _mark_stage2_hot_functions(core)
    core, startup_yields = _insert_startup_yields(core)
    server_data = _read(REPO / "KartaConfig/ServerData.luau").rstrip()
    header = f"""-- Stage 2 core. Generated from the repository release by build_stages.py.
local kk, serverData, funcKey, watermarkId = ...

{MACRO_SDK}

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

local function _kkCore()
    LPH_ATTRIBUTES(ENCRYPT("{PLACEHOLDER}", funcKey))
    local _kkWatermark = function() return watermarkId end
    local _kkKeepWatermark = _kkWatermark
{core.rstrip()}
end
_kkCore()
"""
    if header.count(PLACEHOLDER) != 1:
        raise ValueError("Stage 2 must contain one LPH_ATTRIBUTES ENCRYPT key placeholder")
    return header, wrapped, hot_names, startup_yields


def build(release: str | None = None) -> tuple[str, str, dict]:
    if release is None:
        release = _read(REPO / "release")
    stage1 = _stage1(release)
    stage2, wrapped, hot_names, startup_yields = _stage2(release)
    stats = {
        "stage1_bytes": len(stage1.encode()),
        "stage2_bytes": len(stage2.encode()),
        "hot_loops": wrapped,
        "stage2_hot_functions": hot_names,
        "stage2_hot_function_count": len(hot_names),
        "stage2_startup_yields": startup_yields,
        "stage1_macros": stage1.count("LPH_ATTRIBUTES(VM(NONE))"),
        "stage2_macros": stage2.count("LPH_ATTRIBUTES(VM(NONE))"),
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
        f"VM(NONE) blocks: Stage 1 {stats['stage1_macros']}, Stage 2 {stats['stage2_macros']} "
        f"({stats['hot_loops']} frame loops, {stats['stage2_hot_function_count']} hot names); "
        f"startup yields: {stats['stage2_startup_yields']}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
