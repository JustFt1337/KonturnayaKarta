"""Runtime checks use only synthetic programs. The actual release is compile-only."""
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

from tools.build_pipeline.luau_cli import compile_source, parse_source
from tools.build_pipeline.luau_lexer import tokenize
from tools.build_pipeline.mangler import mangle


def run_fixture(source):
    with tempfile.TemporaryDirectory() as temp:
        path = Path(temp, "fixture.luau")
        path.write_text(source, encoding="utf-8")
        result = subprocess.run([shutil.which("luau"), path], capture_output=True, timeout=30)
        if result.returncode:
            raise AssertionError(result.stderr.decode("utf-8", "replace"))
        return result.stdout.decode().splitlines()


class ManglerTests(unittest.TestCase):
    def assert_equivalent(self, src, **kw):
        original = run_fixture(src)
        result = mangle(src, **kw)
        compile_source(result.source)
        self.assertEqual(run_fixture(result.source), [s for s in original if not s.startswith("[DEBUG]")])
        return result

    def test_scoped_edits_alias_and_protected_protocol(self):
        src = r'''
            --[=[ don't transform a comment about state.hidden ]=]
            local cfg = {profile={hidden=91}}
            local serverData = {hidden=21}
            local KartaUI = {hidden=22}
            local game = {hidden=23}
            local Enum = {hidden=24}
            local W2 = {hidden=25, route="/kk/v2/stats"}
            local label = "ёж 🚀" local state = {hidden=5, ["secretValue"]=3}
            local a = state
            function state:increment(n: number) self.hidden += n end
            function a.getResult() return a['hidden'] + state["secretValue"] end
            a:increment(2)
            a.secretValue += 3
            local function f(state) return state.hidden end
            local snapshot = string.format('{"profile":{"hidden":%d}}',cfg.profile.hidden)
            print(snapshot, label, f(game), KartaUI.hidden, Enum.hidden, W2.route, W2.hidden, serverData.hidden)
            print(a.getResult(), a.hidden, a[`hidden`], `length {a.secretValue}`)
        '''
        result = self.assert_equivalent(src, seed="fixed")
        self.assertEqual(result.stats["keys_mangled"], 4)
        self.assertEqual(result.sourcemap["tables"].keys(), {"state"})
        for key in ("increment", "secretValue", "getResult"):
            self.assertNotIn(key, result.source)
        self.assertIn("return state.hidden", result.source)  # shadowing argument
        self.assertIn("cfg.profile.hidden", result.source)
        self.assertIn("getkarta.store", result.source)
        self.assertEqual(result.source, mangle(src, seed="fixed").source)
        self.assertNotEqual(result.source, mangle(src, seed="other").source)
        self.assertNotEqual(mangle(src).source, mangle(src).source)

    def test_debug_statement_boundaries_and_calls_with_side_effects(self):
        src = r'''
            local state = {count = 0}
            local function bump() state.count += 1 return state.count end
            if true then print("[DEBUG] hello"); else warn("[DEBUG] unused") end
            if 1 then print('[DEBUG] eval', bump(), "x") else print("wrong") end
            print(`[DEBUG] sum {bump()} and {state.count}`)
            if false then print "[DEBUG] bye" end
            print([==[[DEBUG] multiline]==])
            if true then print("[DEBUG]")else print("wrong")end
            print("[DEBUG]",bump())print("[DEBUG]")print(state.count)
            do local function print(value) if #value > 0 then bump() end end
               print("[DEBUG] shadowed") end
            print("ok", state.count, "-- comment", [=[x

y]=])
        '''
        result = self.assert_equivalent(src, drm=False, header="Build 3")
        self.assertEqual(result.stats["debug_removed"], 9)
        self.assertEqual(result.source.count("[DEBUG]"), 1)
        self.assertIn("[DEBUG] shadowed", result.source)
        self.assertNotIn("getkarta.store", result.source)
        self.assertTrue(result.source.startswith("-- Build 3\n"))
        self.assertIn("x\n\ny", result.source)
        with self.assertRaises(ValueError):
            mangle(src, header="x\nprint('bad')")

    def test_dynamic_or_escaped_tables_are_left_intact(self):
        for usage in (
            'local key = "alpha" local live = state print(live[key])',
            'local key = "alpha" state[key] = 4 print(state.alpha)',
            'local function share(t) print(t.alpha) end share(state)',
            'local obj = {cfg=state} print(obj.cfg.alpha)',
            'local cfg = state print(cfg.alpha)',
            'state = {alpha=2} print(state.alpha)',
            'for k,v in pairs(state) do print(k,v) end',
            'function state:get() return self.alpha end print(state.get({alpha=43}))',
            'function state:get() return self.alpha end local t={alpha=12,read=state.get} print(t:read())',
            'local function read(t) return t.alpha end state.fn=read print(state:fn())',
            'function state:fn() return self.alpha end state.fn=function() return 7 end print(state:fn())',
            'function state:fn() return self.alpha end local obj={alpha=2} print(pcall(state.fn,obj))',
            'state.fn=function(...) local t=... return t.alpha end print(state:fn())',
        ):
            with self.subTest(usage=usage):
                result = self.assert_equivalent('local state={alpha=1} ' + usage)
                self.assertIn("state", result.sourcemap["skipped"])
                self.assertEqual(result.stats["keys_mangled"], 0)

    def test_method_aliases_and_returned_module(self):
        src = '''
            local inventory = {qty=3}
            inventory.total = function(receiver) return receiver.qty end
            local copy = inventory
            local f = inventory.total
            print(f(copy), inventory.total and inventory:total(), pcall(inventory.total, inventory))
            inventory = nil
            local LegacyImport = (function()
                local M = {v=4}
                function M.value() return M.v end
                return M
            end)()
            print(LegacyImport.value())
        '''
        result = self.assert_equivalent(src)
        self.assertEqual(result.stats["keys_mangled"], 4)
        self.assertNotIn("receiver.qty", result.source)

    def test_duplicate_constructor_method_and_private_module_returning_cfg(self):
        src = '''
            local function other(x) return x.y end
            local state = {y=42, f=function(self) return self.y end, f=other}
            local gameGui = (function() local cfg={id=5} return cfg end)()
            print(state:f(), gameGui.id)
        '''
        result = self.assert_equivalent(src)
        self.assertIn("duplicate_field", result.sourcemap["skipped"]["state"])
        self.assertEqual(result.stats["keys_mangled"], 0)

    def test_whitelist_and_opt_in_global_markers(self):
        src = '''
            local cfg={key="ok"}
            local state={key=1, LPH_ATTRIBUTES=2, __index=4}
            _G.loading=true _G.atlas=false _G.privateMarker=1
            _G["privateMarker"] += state.key
            print(cfg.key, state.LPH_ATTRIBUTES, state.__index, _G.privateMarker)
        '''
        policy = {"tables": ["state", "cfg"], "private_globals": ["privateMarker", "loading"],
                  "preserve_globals": ["loading"]}
        result = mangle(src, policy=policy)
        compile_source(result.source)
        self.assertNotIn("privateMarker", result.source)
        self.assertEqual(result.stats["globals_mangled"], 1)
        for key in ("_G.loading", "_G.atlas", "cfg.key", "state.LPH_ATTRIBUTES", "state.__index"):
            self.assertIn(key, result.source)
        dynamic = mangle(src + '\nlocal name = "privateMarker" print(_G[name])', policy=policy)
        self.assertIn("_G.privateMarker", dynamic.source)
        self.assertEqual(dynamic.stats["globals_mangled"], 0)

    def test_macro_integrity_and_compilation_key_scope(self):
        src = '''
            if LPH_OBFUSCATED then LPH_CRASH() end
            local state={VM=1, NONE=2, PRESET=3, FAST=4, ENCRYPT=5, LPH_ATTRIBUTES=6}
            local function fastPath()
                LPH_ATTRIBUTES(VM(NONE), PRESET(FAST), ERROR_HANDLING(false), OPTIMIZE(2))
                return state.VM, state.NONE, state.PRESET, state.FAST, state.ENCRYPT, state.LPH_ATTRIBUTES
            end
            local function protectedLogic()
                LPH_ATTRIBUTES(ENCRYPT("__KARTA_LPH_FUNC_KEY__", runtimeKey))
                return true
            end
            return fastPath(), protectedLogic()
        '''
        key = "5a" * 32
        result = mangle(src, func_key=key)
        compile_source(result.source)
        self.assertEqual(result.key_substitutions, 1)
        self.assertEqual(result.source.count(key), 1)
        self.assertNotIn(key, repr(result.sourcemap))
        self.assertNotIn(key, repr(result))
        for name in ("LPH_ATTRIBUTES", "LPH_OBFUSCATED", "ENCRYPT", "VM", "NONE",
                     "PRESET", "FAST", "ERROR_HANDLING", "OPTIMIZE"):
            self.assertIn(name, result.source)
        for name in ("VM", "NONE", "PRESET", "FAST", "ENCRYPT", "LPH_ATTRIBUTES"):
            self.assertIn("state." + name, result.source)
        for invalid in ('return "__KARTA_LPH_FUNC_KEY__"',
                        'return LPH_ATTRIBUTES(ENCRYPT("__KARTA_LPH_FUNC_KEY__"))',
                        'return LPH_ATTRIBUTES(ENCRYPT("__KARTA_LPH_FUNC_KEY__", k, extra))',
                        'return LPH_ATTRIBUTES(VM("__KARTA_LPH_FUNC_KEY__"))'):
            with self.assertRaises(ValueError):
                mangle(invalid, func_key=key)

    def test_compiler_fallback_does_not_run_the_input(self):
        compile_source('error("]=] should never execute")', "luau")
        with self.assertRaises(ValueError):
            compile_source('local x = (', "luau")


def _compare_ast(before, after, inverse, edits, edge=""):
    """Match complete ASTs without printing any release text on failure."""
    if type(before) is not type(after):
        raise AssertionError(f"Different AST value type at {edge}")
    if isinstance(before, list):
        if len(before) != len(after):
            raise AssertionError(f"Different AST list size at {edge}")
        for old, new in zip(before, after):
            _compare_ast(old, new, inverse, edits, edge)
    elif isinstance(before, dict):
        if before.get("type") == "AstStatExpr" and after.get("type") == "AstStatBlock":
            call = before["expr"]
            if (call["func"].get("global") not in {"print", "warn"}
                    or not call["args"][0]["value"].startswith("[DEBUG]")):
                raise AssertionError("Unexpected replacement of a statement")
            body = after["body"]
            if body and (len(body) != 1 or body[0]["type"] != "AstStatLocal"
                         or [v["name"] for v in body[0]["vars"]] != ["_"]):
                raise AssertionError("Unexpected contents in a debug replacement")
            _compare_ast(call["args"][1:], body[0]["values"] if body else [], inverse, edits)
            edits["debug"] += 1
            return
        if before.keys() != after.keys():
            raise AssertionError(f"Changed AST shape at {edge}")
        for key in before:
            if not key.lower().endswith("location"):
                _compare_ast(before[key], after[key], inverse, edits, key)
    elif before != after:
        if edge not in ("index", "value", "debugname") or inverse.get(after) != before:
            raise AssertionError(f"Unexpected AST value change at {edge}")
        if edge != "debugname":
            edits["keys"] += 1


class ReleaseTests(unittest.TestCase):
    def test_release_compiles_and_preserves_contracts(self):
        path = Path(__file__).resolve().parents[3] / "release"
        source = path.read_bytes().decode("utf-8")
        result = mangle(source, seed="integration", drm=False)
        self.assertEqual(result.stats["debug_removed"], 13)
        self.assertTrue("[DEBUG]" not in result.source)
        self.assertTrue("_G.loading" in result.source and "_G.atlas" in result.source)
        self.assertEqual(result.stats["globals_mangled"], 0)
        mapping = result.sourcemap["tables"]
        self.assertTrue({"questTasks", "LegacyImport", "reporting", "gameGui"} <= mapping.keys())
        self.assertTrue(mapping.keys() <= {"questTasks", "LegacyImport", "reporting",
                                           "gameGui", "input", "inventory"})
        self.assertIn("dynamic_index", result.sourcemap["skipped"]["state"])
        self.assertIn("public_or_typed", result.sourcemap["skipped"]["Profiles"])
        inverse = {alias: key for fields in mapping.values() for key, alias in fields.items()}
        self.assertEqual(len(inverse), result.stats["keys_mangled"])
        compile_source(result.source)
        self.assertFalse(any(t.kind == "comment" for t in tokenize(result.source)))
        edits = {"keys": 0, "debug": 0}
        _compare_ast(parse_source(source), parse_source(result.source), inverse, edits)
        self.assertEqual(edits["keys"], result.stats["key_sites"])
        self.assertEqual(edits["debug"], result.stats["debug_removed"])
        self.assertTrue(path.read_bytes() == source.encode("utf-8"))


if __name__ == "__main__":
    unittest.main()
