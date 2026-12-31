"""Read the static Karta catalogs without executing Luau or rewriting the script."""

import json
import math
from collections.abc import Iterable

from .luau_lexer import Token, string_value, tokenize

MAX_SERVER_DATA_BYTES = 8192
PROFILE_LISTS = frozenset({"lobNames", "speedMethods", "rbcMasks", "rbcTools", "rbcComboBeeModes"})


def encode_server_data(data: dict) -> bytes:
    """Match the release upload contract, including compact UTF-8 byte length."""
    if type(data) is not dict:
        raise ValueError("server_data must be an object")

    def check_keys(value):
        # json.dumps would silently collapse distinct keys such as 1 and "1".
        if isinstance(value, dict):
            for name, item in value.items():
                if type(name) is not str:
                    raise ValueError
                check_keys(item)
        elif isinstance(value, (list, tuple)):
            for item in value:
                check_keys(item)

    try:
        check_keys(data)
        raw = json.dumps(data, ensure_ascii=False, allow_nan=False, separators=(",", ":")).encode("utf-8")
    except (ValueError, TypeError, RecursionError, OverflowError):
        raise ValueError("server_data must contain valid UTF-8 JSON") from None
    if len(raw) > MAX_SERVER_DATA_BYTES:
        raise ValueError(f"server_data is {len(raw)} bytes, limit is {MAX_SERVER_DATA_BYTES}")
    return raw


def _significant(tokens: Iterable[Token]):
    """Leave a barrier at interpolated strings, ignoring declarations in their expressions."""
    nesting = 0
    for tok in tokens:
        if tok.kind in ("space", "comment"):
            continue
        if tok.kind == "interp":
            if nesting == 0:
                yield tok
            if tok.text.startswith("`"):
                nesting += 1
            if tok.text.endswith("`"):
                nesting -= 1
        elif nesting == 0:
            yield tok


class _Literal:
    """Accept string-keyed records, dense lists, primitives and location vectors."""

    def __init__(self, tokens: list[Token], start: int):
        self.tokens = tokens
        self.i = start

    def error(self, reason: str) -> ValueError:
        line = self.tokens[min(self.i, len(self.tokens) - 1)].line
        return ValueError(f"server_data at line {line}: {reason}")

    def peek(self, offset: int = 0) -> str:
        i = self.i + offset
        return self.tokens[i].text if i < len(self.tokens) else ""

    def accept(self, expected: str) -> bool:
        if self.peek() != expected:
            return False
        self.i += 1
        return True

    def expect(self, expected: str) -> None:
        if not self.accept(expected):
            raise self.error(f"expected {expected!r}")

    def string(self) -> str:
        if self.i >= len(self.tokens) or self.tokens[self.i].kind != "string":
            raise self.error("expected a constant string")
        value = string_value(self.tokens[self.i])
        self.i += 1
        return value

    def number(self) -> int | float:
        negative = self.accept("-")
        if self.i >= len(self.tokens) or self.tokens[self.i].kind != "number":
            raise self.error("expected a constant number")
        raw = self.peek().replace("_", "").lower()
        try:
            if raw.startswith(("0x", "0b")):
                n = int(raw, 0)
            elif "." in raw or "e" in raw:
                n = float(raw)
            else:
                n = int(raw)
            if not math.isfinite(n) or (type(n) is int and abs(n) > 2**53 - 1):
                raise ValueError
        except (ValueError, OverflowError):
            raise self.error("invalid or imprecise number") from None
        self.i += 1
        return -n if negative else n

    def value(self, depth: int, vector: bool = False):
        if self.peek() == "{":
            return self.table(depth)
        if self.accept("true"):
            return True
        if self.accept("false"):
            return False
        if self.i < len(self.tokens) and self.tokens[self.i].kind == "string":
            return self.string()
        if vector and self.accept("Vector3"):
            self.expect(".")
            self.expect("new")
            self.expect("(")
            xyz = [self.number()]
            for _ in range(2):
                self.expect(",")
                xyz.append(self.number())
            self.expect(")")
            return xyz
        return self.number()

    def table(self, depth: int = 0, *, locations: bool = False) -> dict | list:
        if depth > 32:
            raise self.error("catalog nesting too deep")
        self.expect("{")
        record, array = {}, []
        while not self.accept("}"):
            key = None
            if self.accept("["):
                key = self.string()
                self.expect("]")
                self.expect("=")
            elif self.peek(1) == "=" and self.tokens[self.i].kind == "name":
                key = self.peek()
                self.i += 2
            if key is not None:
                if key in record:
                    raise self.error("duplicate catalog key")
                record[key] = self.value(depth + 1, vector=locations)
            else:
                array.append(self.value(depth + 1))
            if record and array:
                raise self.error("cannot encode mixed table and array")
            if not (self.accept(",") or self.accept(";")):
                self.expect("}")
                break
        return array or record

    def assignment(self, *, locations: bool = False) -> dict | list:
        value = self.table(locations=locations)
        # Reject the prefix of a dynamic or multi-value assignment.
        if self.peek() in {
            ",", ".", "[", ":", "(", "::", "+", "-", "*", "/", "//", "%", "^", "..",
            "and", "or", "==", "~=", "<", ">", "<=", ">=",
        }:
            raise self.error("expected one static table")
        return value


def extract_server_data(source: str, *, tokens: Iterable[Token] | None = None) -> dict:
    """Copy the original literal initializers, preserving runtime references for Step 3.

    A source without catalogs yields just the schema version. Ambiguous assignments,
    computed fields and values that cannot fit the upload contract are errors.
    """
    stream = list(_significant(tokenize(source) if tokens is None else tokens))
    result, profiles = {"schemaVersion": 1}, {}

    def add_profile(name: str, items, reader: _Literal):
        if name in profiles:
            raise reader.error("duplicate Profiles list")
        if items == {}:
            items = []
        if not isinstance(items, list) or not all(isinstance(item, str) for item in items):
            raise reader.error("expected a Profiles list of strings")
        profiles[name] = items

    for i, token in enumerate(stream):
        if token.text == "local" and i + 3 < len(stream):
            name = stream[i + 1].text
            if name not in ("planterInfo", "locations", "Profiles") or stream[i + 2].text != "=":
                continue
            if name == "Profiles" and stream[i + 3].text != "{":
                # A nested UI view binds local Profiles = api.env.profiles.
                continue
            reader = _Literal(stream, i + 3)
            table = reader.assignment(locations=name == "locations")
            if not isinstance(table, dict):
                raise reader.error("expected a catalog record")
            if name == "Profiles":
                for field, value in table.items():
                    if field in PROFILE_LISTS:
                        add_profile(field, value, reader)
                continue
            if name in result:
                raise reader.error("ambiguous catalog declaration")
            if name == "planterInfo":
                # The initializer reserves an empty table for the user's timers.
                table.pop("timers", None)
            result[name] = table
        elif token.text == "Profiles" and i + 3 < len(stream):
            if i and stream[i - 1].text in (".", ":"):
                continue
            field = stream[i + 2].text
            if stream[i + 1].text == "." and field in PROFILE_LISTS and stream[i + 3].text == "=":
                reader = _Literal(stream, i + 4)
                add_profile(field, reader.assignment(), reader)

    if profiles:
        result["Profiles"] = profiles
    encode_server_data(result)
    return result
