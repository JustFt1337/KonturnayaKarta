"""Offline kk-1 profile preflight. No file discovery, network, or game startup."""
import hashlib
import json
import sys
import unicodedata
from decimal import Decimal, InvalidOperation

LIMIT = 65_536
FIELDS = {
    "autofarm": {"fieldinterval": (1, 60), "autosprinkler": bool, "autodig": bool},
    "rbc": {"preset": ("Blue", "Red", "White"), "maxround": (4, 25), "passcooldown": (0, 15)},
    "hive": {"amount": (1, 200)},
    "misc": {"dapperslots": (1, 5)},
    "autoBlender": {"count": (1, 10_000)},
}
BLOCKED_KEYS = {"__proto__", "prototype", "constructor"}
BIDI = set("\u061c\u200e\u200f\u202a\u202b\u202c\u202d\u202e\u2066\u2067\u2068\u2069")


class InvalidProfile(ValueError):
    """Fixed diagnostic codes only; never interpolate submitted keys or values."""


def fail(code):
    raise InvalidProfile(code)


def text_ok(value):
    if any(ch in BIDI or unicodedata.category(ch) in {"Cc", "Cs"} for ch in value):
        fail("invalid_text")


def pairs(items):
    result = {}
    for key, value in items:
        text_ok(key)
        if key in BLOCKED_KEYS or len(key.encode("utf-8")) > 64:
            fail("invalid_key")
        if key in result:
            fail("duplicate_key")
        result[key] = value
    return result


def decode(raw):
    if type(raw) is not bytes or len(raw) > LIMIT:
        fail("profile_size")
    try:
        source = raw.decode("utf-8", errors="strict")
        # Bound recursion before the stdlib decoder builds containers. It still
        # validates all JSON syntax, including escaped characters and pairs.
        depth, quoted, escaped = 0, False, False
        for char in source:
            if quoted:
                if escaped:
                    escaped = False
                elif char == "\\":
                    escaped = True
                elif char == '"':
                    quoted = False
            elif char == '"':
                quoted = True
            elif char in "[{":
                depth += 1
                if depth > 16:
                    fail("depth_limit")
            elif char in "]}":
                depth -= 1
                if depth < 0:
                    fail("invalid_json")
        data = json.loads(source, object_pairs_hook=pairs, parse_int=Decimal,
                          parse_float=Decimal, parse_constant=lambda _: fail("invalid_number"))
    except (UnicodeDecodeError, json.JSONDecodeError, InvalidOperation, RecursionError):
        raise InvalidProfile("invalid_json") from None
    pending = [data]
    nodes = 0
    while pending:
        item = pending.pop()
        nodes += 1
        if nodes > 4096:
            fail("node_limit")
        if type(item) is dict:
            pending.extend(item.values())
        elif type(item) is list:
            if len(item) > 256:
                fail("array_limit")
            pending.extend(item)
        elif type(item) is str:
            text_ok(item)
        elif item is None:
            fail("unexpected_null")
    return data


def integer(value, low, high):
    # Decimal avoids silently accepting a fractional input rounded by a float.
    if type(value) is not Decimal or not value.is_finite() or not (low <= value <= high):
        fail("invalid_integer")
    result = int(value)
    if value != result:
        fail("invalid_integer")
    return result


def canonical_profile(raw, *, project=False):
    """Validate a portable profile, or explicitly project a named K.export copy."""
    data = decode(raw)
    if type(data) is not dict or set(data) != {"version", "settings"}:
        fail("invalid_envelope")
    integer(data["version"], 1, 1)
    settings = data["settings"]
    if type(settings) is not dict or not settings:
        fail("invalid_settings")
    clean = {}
    for group, values in settings.items():
        rules = FIELDS.get(group)
        if rules is None:
            if project:
                continue
            fail("unsupported_group")
        if type(values) is not dict or (not values and not project):
            fail("invalid_group")
        for key, value in values.items():
            rule = rules.get(key)
            if rule is None:
                if project:
                    continue
                fail("unsupported_field")
            if rule is bool:
                if type(value) is not bool:
                    fail("invalid_boolean")
            elif type(rule[0]) is str:
                if type(value) is not str or value not in rule:
                    fail("invalid_enum")
            else:
                value = integer(value, *rule)
            clean.setdefault(group, {})[key] = value
    if not clean:
        fail("no_portable_fields")
    # Equivalent to JCS for this closed output only: ASCII keys and enum,
    # booleans and small integers. This is not a general RFC 8785 library.
    result = json.dumps({"version": 1, "settings": clean}, sort_keys=True,
                        ensure_ascii=True, separators=(",", ":"), allow_nan=False).encode("ascii")
    if len(result) > LIMIT:
        fail("profile_size")
    return result


def main():
    if len(sys.argv) != 2 or sys.argv[1] not in {"check", "project"}:
        print("usage: cloud_kk1.py {check|project} < profile.json", file=sys.stderr)
        return 2
    mode = sys.argv[1]
    try:
        result = canonical_profile(sys.stdin.buffer.read(LIMIT + 1), project=mode == "project")
    except InvalidProfile as exc:
        print("kk-1: " + str(exc), file=sys.stderr)
        return 1
    if mode == "check":
        print(hashlib.sha256(result).hexdigest())
    else:
        sys.stdout.buffer.write(result)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
