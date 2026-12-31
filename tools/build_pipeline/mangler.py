"""Conservative source edits using Luau's lexical bindings and byte locations.

Only file-scope table constructors explicitly selected by the policy are
eligible. An unknown consumer, dynamic key or mutable alias freezes the whole
receiver. No member name is substituted globally.
"""
from __future__ import annotations

from collections import Counter, defaultdict
from dataclasses import dataclass, field
import hashlib
import hmac
import json
from pathlib import Path
import re
import secrets

from .luau_cli import parse_source
from .luau_lexer import Token, tokenize, string_value

DEFAULT_POLICY = Path(__file__).with_name("mangler_policy.json")
PLACEHOLDER = "__KARTA_LPH_FUNC_KEY__"
IDENTIFIER = re.compile(r"[A-Za-z_][A-Za-z_0-9]*")
# These roots always describe public contracts, even in a custom policy.
MACRO_IDENTIFIERS = frozenset("""
    LPH_ATTRIBUTES LPH_OBFUSCATED LPH_LINE LPH_VERSION
    LPH_ENCSTR LPH_STRENC LPH_ENCBUF LPH_BUFENC LPH_ENCNUM LPH_NUMENC
    LPH_CRASH LPH_STACKALLOC LPH_PRECHECK LPH_REWRITE LPH_ASSUME LPH_OPAQUE
    ENCRYPT VM PRESET OPTIMIZE NO_UPVALUES ERROR_HANDLING UNSAFE_ENVIRONMENT
    UNROLL INLINE TRANSFORM EXTRACT CONTROL_FLOW REWRITE_NAMECALLS
    GLOBALS CONSTANTS NONE OPAL ONYX FAST BALANCED SECURE
""".split())
PUBLIC = frozenset("cfg config settings serverData KartaUI ui kk W2 Telemetry "
                   "Enum Instance game workspace script _G shared".split()) | MACRO_IDENTIFIERS


@dataclass
class Result:
    source: str = field(repr=False)
    stats: dict
    sourcemap: dict = field(repr=False)
    key_substitutions: int


def _policy(value):
    if not isinstance(value, dict):
        value = json.loads(Path(value or DEFAULT_POLICY).read_text("utf-8"))
    fields = {"tables", "preserve", "private_globals", "preserve_globals"}
    if not isinstance(value, dict) or set(value) - fields:
        raise ValueError("Invalid mangler policy")
    for group in value.values():
        if not isinstance(group, list) or not all(
            isinstance(name, str) and IDENTIFIER.fullmatch(name) for name in group
        ):
            raise ValueError("Expected lists of Luau identifiers in mangler policy")
    return {key: set(value.get(key, ())) for key in fields}


class _Offsets:
    """Luau columns count bytes. Python source offsets count code points."""
    def __init__(self, source):
        self.lines = source.split("\n")
        self.starts = [0]
        for line in self.lines:
            self.starts.append(self.starts[-1] + len(line) + 1)

    def point(self, text):
        row, byte = map(int, text.split(","))
        line = self.lines[row]
        if not line.isascii():
            byte = len(line.encode("utf-8")[:byte].decode("utf-8"))
        return self.starts[row] + byte

    def span(self, location):
        a, b = location.split(" - ")
        return self.point(a), self.point(b)


def _local(node):
    if node.get("type") == "AstExprLocal":
        return node["local"]["location"]
    return None


def _walk(node, parent=None, edge=None, outer=None):
    """References include a copy of the declaration. Don't revisit its type."""
    if isinstance(node, list):
        for item in node:
            yield from _walk(item, parent, edge, outer)
    elif isinstance(node, dict):
        yield node, parent, edge, outer
        for key, child in node.items():
            if key != "local" and isinstance(child, (dict, list)):
                yield from _walk(child, node, key, parent)


def _table_origin(expr, preserved):
    """A literal, or a zero-argument module returning one local literal."""
    if expr["type"] == "AstExprTable":
        return expr, None, None
    if expr["type"] != "AstExprCall" or expr["args"]:
        return None
    func = expr["func"]
    if func["type"] == "AstExprGroup":
        func = func["expr"]
    if func["type"] != "AstExprFunction":
        return None
    body = func["body"]["body"]
    if not body or body[-1]["type"] != "AstStatReturn" or len(body[-1]["list"]) != 1:
        return None
    result = body[-1]["list"][0]
    loc = _local(result)
    if not loc or result["local"]["name"] in preserved:
        return None
    # A conditional early return could yield a completely different object.
    if any(n["type"] == "AstStatReturn" and n is not body[-1]
           for n in _statements(func["body"])):
        return None
    for stmt in body:
        if (stmt["type"] == "AstStatLocal" and len(stmt["vars"]) == len(stmt["values"]) == 1
                and stmt["vars"][0]["location"] == loc and not stmt["vars"][0].get("luauType")
                and stmt["values"][0]["type"] == "AstExprTable"):
            return stmt["values"][0], loc, result
    return None


def _statements(node):
    if isinstance(node, list):
        for child in node:
            yield from _statements(child)
    elif isinstance(node, dict) and node.get("type", "").startswith("AstStat"):
        yield node
        for child in node.values():
            yield from _statements(child)


def _key(node):
    """Return decoded field, original span and whether it is a string literal."""
    if node["type"] == "AstExprIndexName":
        return node["index"], node["indexLocation"], False
    if node["type"] == "AstExprIndexExpr":
        key, quoted = node["index"], True
    else:
        key, quoted = node.get("key"), node["kind"] != "record"
    if key and key["type"] == "AstExprConstantString":
        return key["value"], key["location"], quoted
    return None


def _function_definition(access, outer):
    if outer["type"] == "AstStatFunction" and outer["name"] is access:
        return outer["func"]
    if (outer["type"] == "AstStatAssign" and len(outer["vars"]) == len(outer["values"]) == 1
            and outer["vars"][0] is access and outer["values"][0]["type"] == "AstExprFunction"):
        return outer["values"][0]
    return None


class _Receiver:
    def __init__(self, name, uses):
        self.name = name
        self.uses = uses
        self.bindings = set()
        self.fields = defaultdict(list)
        self.functions = {}
        self.methods = set()
        self.exposed = set()
        self.explicit_calls = {}
        self.writes = set()
        self.reasons = set()
        self.forwarded = set()
        self.pending = []

    def record(self, access, fn=None):
        info = _key(access)
        if not info:
            self.reasons.add("dynamic_index")
            return None
        name, location, quoted = info
        self.fields[name].append((location, quoted))
        if fn:
            if name in self.functions:
                self.reasons.add("ambiguous_method")
            self.functions[name] = fn
            if fn.get("self"):
                self.pending.append(fn["self"]["location"])
        return name

    def _method_use(self, key, access, outer):
        """Recognize colon calls and explicit receivers, including pcall(T.f, T)."""
        if (outer["type"] == "AstExprBinary" and outer["op"] == "And"
                and outer["left"] is access):
            return  # T.f and T:f() uses the first reference only as a guard
        if outer["type"] == "AstExprCall":
            args = outer["args"]
            if outer["func"] is access:
                if outer["self"]:
                    self.methods.add(key)
                    return
                if args:
                    self.explicit_calls[id(args[0])] = key
                    return
            elif (outer["func"].get("global") == "pcall"
                  and len(args) > 1 and args[0] is access):
                self.explicit_calls[id(args[1])] = key
                return
        if (outer["type"] == "AstStatLocal" and len(outer["vars"]) == len(outer["values"]) == 1
                and outer["values"][0] is access):
            # A local copy of a method is safe only when all its uses are calls.
            refs = self.uses[outer["vars"][0]["location"]]
            if refs and all(p["type"] == "AstExprCall" and edge == "func" and p["args"]
                            for _, p, edge, _ in refs):
                for _, call, _, _ in refs:
                    self.explicit_calls[id(call["args"][0])] = key
                return
        if outer["type"] == "AstStatAssign" and any(v is access for v in outer["vars"]):
            self.writes.add(key)
        self.exposed.add(key)

    def inspect(self, loc, origin, preserved):
        table, inner, returned = origin
        self.pending.append(loc)
        if inner:
            self.pending.append(inner)
        for item in table["items"]:
            if item["kind"] != "list":
                value = item["value"]
                key = self.record(item, value if value["type"] == "AstExprFunction" else None)
                if key is not None and len(self.fields[key]) > 1:
                    self.reasons.add("duplicate_field")
        while self.pending:
            binding = self.pending.pop()
            if binding in self.bindings:
                continue
            self.bindings.add(binding)
            for ref, parent, edge, outer in self.uses[binding]:
                if ref is returned:
                    continue
                kind = parent["type"]
                if edge == "expr" and kind in ("AstExprIndexExpr", "AstExprIndexName"):
                    fn = _function_definition(parent, outer)
                    key = self.record(parent, fn)
                    if fn or key is None:
                        continue
                    self._method_use(key, parent, outer)
                elif (kind == "AstStatLocal" and len(parent["vars"]) == len(parent["values"]) == 1
                      and not parent["vars"][0].get("luauType")):
                    if parent["vars"][0]["name"] in preserved:
                        self.reasons.add("public_alias")
                    self.pending.append(parent["vars"][0]["location"])
                elif kind == "AstExprCall" and edge == "args":
                    self.forwarded.add(id(ref))
                elif (kind == "AstStatAssign" and edge == "vars" and len(parent["vars"]) == 1
                      and len(parent["values"]) == 1 and parent["values"][0]["type"] == "AstExprConstantNil"):
                    continue  # clearing a binding on shutdown introduces no new receiver
                elif kind == "AstExprUnary" and parent.get("op") == "Not":
                    continue
                elif kind == "AstExprBinary" and parent["op"] == "And" and edge == "left":
                    continue
                elif kind in ("AstStatIf", "AstStatWhile", "AstStatRepeat") and edge == "condition":
                    continue
                else:
                    self.reasons.add("escape_or_reassignment")
            self.methods.update(self.explicit_calls[ref] for ref in self.forwarded
                                if ref in self.explicit_calls)
            # T.f = function(receiver, ...) may be invoked as T:f(...).
            for key in self.methods:
                fn = self.functions.get(key)
                if fn and not fn.get("self") and fn["args"]:
                    arg = fn["args"][0]
                    if arg.get("luauType") or arg["name"] in preserved:
                        self.reasons.add("public_or_typed")
                    self.pending.append(arg["location"])
                elif fn and not fn.get("self") and fn["vararg"]:
                    self.reasons.add("variadic_receiver")
        unmatched = self.explicit_calls.keys() - self.forwarded
        self.exposed.update(self.explicit_calls[ref] for ref in unmatched)
        if self.methods - self.functions.keys() or self.methods & self.writes:
            self.reasons.add("unknown_method")
        for key in self.exposed & self.functions.keys():
            if key in self.methods or self.functions[key].get("self"):
                self.reasons.add("ambiguous_receiver")
        if self.forwarded - self.explicit_calls.keys():
            self.reasons.add("external_argument")
        return self


def _receivers(root, policy, uses):
    found = {}
    preserved = PUBLIC | policy["preserve"]
    for statement in root["body"]:
        if statement["type"] != "AstStatLocal":
            continue
        for var, expr in zip(statement["vars"], statement["values"]):
            name = var["name"]
            if name not in policy["tables"]:
                continue
            if name in found:
                found[name].reasons.add("shadowed_root")
                continue
            receiver = found[name] = _Receiver(name, uses)
            origin = _table_origin(expr, preserved)
            if origin:
                receiver.inspect(var["location"], origin, preserved)
            else:
                receiver.reasons.add("unknown_origin")
            if name in preserved or name.startswith("LPH_") or var.get("luauType"):
                receiver.reasons.add("public_or_typed")
    return found


def _global_fields(uses, policy):
    receiver = _Receiver("_G", uses)
    for _, parent, edge, _ in uses["_G"]:
        if edge != "expr" or parent["type"] not in ("AstExprIndexName", "AstExprIndexExpr"):
            receiver.reasons.add("global_escape")
        else:
            receiver.record(parent)
    allowed = policy["private_globals"] - policy["preserve_globals"]
    for key in list(receiver.fields):
        if key not in allowed:
            receiver.fields.pop(key)
    return receiver


def _opaque(seed, table, key, occupied):
    for i in range(1000):
        payload = f"{table}:{key}:{i}".encode()
        candidate = "_" + hmac.new(seed, payload, hashlib.sha256).hexdigest()[:10]
        if candidate not in occupied:
            occupied.add(candidate)
            return candidate
    raise ValueError("Cannot allocate a unique field name")


def _add_fields(receivers, offsets, source, seed, edits):
    renamed, frozen = {}, {}
    skipped, protected, total = 0, 0, 0
    occupied = {key for recv in receivers.values() for key in recv.fields}
    for table, receiver in receivers.items():
        fields = receiver.fields
        if receiver.reasons:
            frozen[table] = sorted(receiver.reasons)
            skipped += len(fields)
            if receiver.reasons & {"public_alias", "public_or_typed"}:
                protected += len(fields)
            continue
        for key, sites in sorted(fields.items()):
            if (not IDENTIFIER.fullmatch(key) or key.startswith(("__", "LPH_"))
                    or key in PUBLIC):
                skipped += 1
                protected += 1
                continue
            alias = _opaque(seed, table, key, occupied)
            renamed.setdefault(table, {})[key] = alias
            for location, quoted in sites:
                left, right = offsets.span(location)
                raw = source[left:right]
                if quoted:
                    if (not raw or raw[0] not in "'\"`["
                            or string_value(Token("string", raw, 0, len(raw), 1)) != key):
                        raise ValueError("String index location mismatch")
                elif raw != key:
                    raise ValueError("Identifier location mismatch")
                edits[left] = (right, f'"{alias}"' if quoted else alias)
                total += 1
    return {"tables": renamed, "skipped": frozen}, {
        "keys_mangled": sum(map(len, renamed.values())),
        "key_sites": total,
        "keys_skipped": skipped,
        "keys_protected": protected,
        "tables_mangled": len(renamed),
        "tables_skipped": len(frozen),
        "guards": dict(Counter(reason for reasons in frozen.values() for reason in reasons)),
    }


def _debug_call(call, offsets, edits, interpolations):
    if (call["type"] != "AstExprCall" or call["func"].get("global") not in {"print", "warn"}
            or not call["args"]):
        return False
    args = call["args"]
    first = args[0]
    start, end = offsets.span(call["location"])
    if first["type"] == "AstExprConstantString" and first["value"].startswith("[DEBUG]"):
        if len(args) == 1:
            edits[start] = end, "do end "
            return True
        keep = args[1]
    elif first["type"] == "AstExprInterpString" and first["strings"][0].startswith("[DEBUG]"):
        # Retain evaluation and tostring side effects of interpolated arguments.
        keep = first
        left, right = offsets.span(first["location"])
        for expr in first["expressions"]:
            a, b = offsets.span(expr["location"])
            interpolations.append((left, a))
            left = b
        interpolations.append((left, right))
    else:
        return False
    # Keep evaluation order (including nested calls) without leaking a local
    # into the following statement or leaving an invalid if/else branch.
    edits[start] = offsets.span(keep["location"])[0], "do local _ = "
    edits[offsets.span(args[-1]["location"])[1]] = end, " end "
    return True


def _call_name(node):
    func = node.get("func", {})
    if func.get("type") == "AstExprGlobal":
        return func.get("global")
    if func.get("type") == "AstExprLocal":
        return func.get("local", {}).get("name")
    return None


def _walk_ast(node):
    if isinstance(node, list):
        for item in node:
            yield from _walk_ast(item)
    elif isinstance(node, dict):
        yield node
        for key, child in node.items():
            if key != "local" and isinstance(child, (dict, list)):
                yield from _walk_ast(child)


def _inject_macros(root, offsets, edits, key):
    """Replace the v15 ENCRYPT key placeholder inside LPH_ATTRIBUTES."""
    count = 0
    for call in _walk_ast(root):
        if call.get("type") != "AstExprCall" or _call_name(call) != "LPH_ATTRIBUTES":
            continue
        for attribute in call.get("args", []):
            if attribute.get("type") != "AstExprCall" or _call_name(attribute) != "ENCRYPT":
                continue
            args = attribute.get("args", [])
            first = args[0] if args else {}
            if first.get("type") != "AstExprConstantString" or first.get("value") != PLACEHOLDER:
                continue
            if len(args) != 2:
                raise ValueError("LPH_ATTRIBUTES ENCRYPT requires a key and runtime expression")
            left, right = offsets.span(first["location"])
            if left in edits:
                raise ValueError("Duplicate Luraph ENCRYPT key placeholder")
            edits[left] = right, f'"{key}"'
            count += 1
    return count


def _render(tokens, edits):
    """Edit token boundaries only. Collapse blank lines outside literal text."""
    pieces, spaces = [], []
    until = 0
    for tok in tokens:
        if tok.start < until:
            if tok.end > until:
                raise ValueError("AST edit ended inside a token")
            continue
        change = edits.pop(tok.start, None)
        if not change and tok.kind in ("space", "comment"):
            spaces.append(tok.text if tok.kind == "space" else ("\n" if "\n" in tok.text else " "))
            continue
        if spaces:
            trivia = "".join(spaces)
            if "\n" in trivia:
                trivia = "\n" + trivia.rsplit("\n", 1)[-1]
            if pieces:
                pieces.append(trivia)
            spaces.clear()
        if change:
            until, replacement = change
            pieces.append(replacement)
            if until > tok.start:
                continue
        pieces.append(tok.text)
    if tokens and tokens[-1].end in edits:
        pieces.append(edits.pop(tokens[-1].end)[1])
    if edits:
        raise ValueError("Overlapping AST edits or unsupported token boundaries")
    return "".join(pieces) + "\n"


def mangle(source: str, *, seed: str | None = None, drm: bool = True,
           header: str = "", ast_cli: str | None = None, tokens: list[Token] | None = None,
           func_key: str | None = None, policy: dict | Path | None = None) -> Result:
    """Transform a copy. The caller must compile it before use or submission."""
    if func_key is not None and not re.fullmatch(r"[a-fA-F0-9]{64}", func_key):
        raise ValueError("Expected a 64-digit hexadecimal function key")
    if len(header) > 160 or (header and not header.isprintable()):
        raise ValueError("Expected a single short printable header")
    policy = _policy(policy)
    seed_bytes = secrets.token_bytes(32) if seed is None else str(seed).encode("utf-8")
    if tokens is None:
        tokens = tokenize(source)
    offsets = _Offsets(source)
    root = parse_source(source, ast_cli)
    edits, uses, interpolations = {}, defaultdict(list), []
    debug = substitutions = 0
    for node, parent, edge, outer in _walk(root):
        kind = node.get("type")
        if kind == "AstExprLocal":
            uses[_local(node)].append((node, parent, edge, outer))
        elif kind == "AstExprGlobal" and node["global"] == "_G":
            uses["_G"].append((node, parent, edge, outer))
        elif kind == "AstStatExpr":
            debug += _debug_call(node["expr"], offsets, edits, interpolations)
    if func_key is not None:
        substitutions = _inject_macros(root, offsets, edits, func_key)
    if interpolations:
        spans = iter(sorted(interpolations))
        current = next(spans)
        for tok in tokens:
            if tok.kind == "interp" and current[0] <= tok.start < current[1]:
                edits[tok.start] = tok.end, tok.text[0] + tok.text[-1]
                current = next(spans, None)
                if current is None:
                    break
        if current:
            raise ValueError("Unexpected Luau interpolation boundaries")
    receivers = _receivers(root, policy, uses)
    if policy["private_globals"]:
        receivers["_G"] = _global_fields(uses, policy)
    sourcemap, stats = _add_fields(receivers, offsets, source, seed_bytes, edits)
    stats.update(comments_removed=sum(tok.kind == "comment" for tok in tokens),
                 debug_removed=debug, globals_mangled=len(sourcemap["tables"].get("_G", {})),
                 key_substitutions=substitutions)
    prefix = f"-- {header}\n" if header else ""
    if drm:
        prefix += 'do local _ = "getkarta.store" end\n'
    output = prefix + _render(tokens, edits)
    if func_key is not None and PLACEHOLDER in output:
        raise ValueError("Unresolved LPH_ATTRIBUTES ENCRYPT key placeholder")
    return Result(output, stats, sourcemap, substitutions)
