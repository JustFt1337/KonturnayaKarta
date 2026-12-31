"""Lossless Luau tokens for inspecting source without executing it.

Offsets index the supplied Python string, with an exclusive end. The line
number starts at one. Interpolation delimiters belong to the surrounding
text chunks; expressions, including nested interpolations, use normal tokens.
See https://github.com/luau-lang/luau/blob/0.750/Ast/src/Lexer.cpp
"""

from dataclasses import dataclass, field
import re


@dataclass(frozen=True, slots=True)
class Token:
    kind: str
    text: str = field(repr=False)
    start: int
    end: int
    line: int


class LexerError(ValueError):
    """Report a location only. Source text can contain private material."""

    def __init__(self, line: int, reason: str):
        super().__init__(f"Luau line {line}: {reason}")
        self.line = line


# Contextual words such as type, export and continue remain legal names.
KEYWORDS = frozenset(
    "and break do else elseif end false for function if in local nil not or "
    "repeat return then true until while".split()
)
_SPACE = re.compile(r"[ \f\n\r\t\v]+")
_NAME = re.compile(r"[A-Za-z_][A-Za-z_0-9]*")
# Match the span consumed by Luau. The compiler checks numeric validity.
_NUMBER = re.compile(r"\.?[0-9][0-9_.]*(?:[eE][+-]?)?[a-zA-Z0-9_]*")
_OPERATOR = re.compile(r"\.\.\.|\.\.=|//=|//|\.\.|->|::|@\[|[=<>~+*/%^-]=")
_LONG_OPEN = re.compile(r"\[(=*)\[")
_LINE_END = re.compile(r"[\n\r]")
_QUOTES = {
    "'": re.compile(r"['\\\r\n]"),
    '"': re.compile(r'["\\\r\n]'),
    "`": re.compile(r"[`{\\\r\n]"),
}


def _long_end(source: str, opening: re.Match, line: int) -> int:
    closer = "]" + opening[1] + "]"
    close = source.find(closer, opening.end())
    if close < 0:
        raise LexerError(line, "unclosed long bracket")
    return close + len(closer)


def _quoted_end(source: str, start: int, quote: str, line: int) -> int:
    """Scan one quoted string, or the next literal part of a backtick string."""
    pos = start + 1
    while marker := _QUOTES[quote].search(source, pos):
        char = marker[0]
        pos = marker.end()
        if char == quote:
            return pos
        if char == "{":
            if source.startswith("{", pos):
                raise LexerError(line, "double opening brace in interpolation")
            return pos
        if char in "\r\n" or pos >= len(source):
            break
        # An escaped newline, \u{...} or \z followed by newlines must not
        # terminate a text chunk or begin an interpolation expression.
        if source.startswith("u{", pos) or source.startswith("\r\n", pos):
            pos += 2
        elif source[pos] == "z" and (spaces := _SPACE.match(source, pos + 1)):
            pos = spaces.end()
        else:
            pos += 1
    raise LexerError(line, "unclosed quoted string")


def tokenize(source: str) -> list[Token]:
    if "\0" in source:
        raise LexerError(1 + source.count("\n", 0, source.index("\0")), "NUL in source")
    tokens: list[Token] = []
    # Each active interpolation has its own table/type brace depth.
    depths: list[int] = []
    shared: dict[str, str] = {}
    pos, line = 0, 1
    while pos < len(source):
        start = pos
        ch = source[pos]
        if match := _NAME.match(source, pos):
            pos = match.end()
            kind = "keyword" if match[0] in KEYWORDS else "name"
        elif match := _SPACE.match(source, pos):
            kind, pos = "space", match.end()
        elif source.startswith("--", pos):
            kind = "comment"
            if opening := _LONG_OPEN.match(source, pos + 2):
                pos = _long_end(source, opening, line)
            else:
                end = _LINE_END.search(source, pos + 2)
                pos = end.start() if end else len(source)
        elif ch == "[" and (opening := _LONG_OPEN.match(source, pos)):
            kind, pos = "string", _long_end(source, opening, line)
        elif ch in "'\"":
            kind, pos = "string", _quoted_end(source, pos, ch, line)
        elif ch == "`" or (ch == "}" and depths and not depths[-1]):
            if ch == "}":
                depths.pop()
            kind, pos = "interp", _quoted_end(source, pos, "`", line)
            if source[pos - 1] == "{":
                depths.append(0)
        elif match := _NUMBER.match(source, pos):
            kind, pos = "number", match.end()
        elif ch == "@" and (attribute := _NAME.match(source, pos + 1)):
            kind, pos = "name", attribute.end()
        elif ch == "\ufeff" and pos == 0:
            kind, pos = "space", pos + 1
        else:
            if source.startswith("[=", pos):
                raise LexerError(line, "invalid long bracket")
            if not ch.isascii():
                raise LexerError(line, "unexpected non-ASCII character outside string or comment")
            if depths and ch in "{}":
                depths[-1] += 1 if ch == "{" else -1
            operator = _OPERATOR.match(source, pos)
            kind, pos = "symbol", operator.end() if operator else pos + 1

        text = source[start:pos]
        if kind in ("keyword", "name", "space") and len(text) <= 32:
            # Keep common names/indentation once per scan, never globally.
            text = shared.setdefault(text, text)
        tokens.append(Token(kind, text, start, pos, line))
        line += text.count("\n")
    if depths:
        raise LexerError(line, "unclosed interpolation")
    return tokens


_ESCAPES = {"a": "\a", "b": "\b", "f": "\f", "n": "\n", "r": "\r", "t": "\t", "v": "\v"}
_DECIMAL = re.compile(r"[0-9]{1,3}")
_HEX = re.compile(r"[0-9a-fA-F]{2}")
_UNICODE = re.compile(r"\{([0-9a-fA-F]{1,16})\}")


def string_value(token: Token) -> str:
    """Decode a plain Luau literal without evaluation.

    Luau stores strings as bytes. Escaped byte sequences are decoded together
    as UTF-8. Invalid bytes round-trip using Python's surrogateescape; reject
    those values for UTF-8-only outputs by encoding with strict UTF-8.
    """
    if token.kind != "string":
        raise TypeError("expected a plain Luau string token")
    raw = token.text
    if raw[0] == "[":
        width = raw.index("[", 1) + 1
        return raw[width:-width].replace("\r\n", "\n").removeprefix("\n")

    body = raw[1:-1]
    if "\\" not in body:
        return body
    data = bytearray()
    pos = 0
    while (slash := body.find("\\", pos)) >= 0:
        data.extend(body[pos:slash].encode("utf-8"))
        code = body[slash + 1]
        pos = slash + 2
        if code == "x":
            digits = _HEX.match(body, pos)
            if not digits:
                raise LexerError(token.line, "invalid hexadecimal escape")
            data.append(int(digits[0], 16))
            pos = digits.end()
        elif code == "u":
            digits = _UNICODE.match(body, pos)
            if not digits or int(digits[1], 16) > 0x10FFFF:
                raise LexerError(token.line, "invalid Unicode escape")
            data.extend(chr(int(digits[1], 16)).encode("utf-8", "surrogatepass"))
            pos = digits.end()
        elif code == "z":
            if spaces := _SPACE.match(body, pos):
                pos = spaces.end()
        elif code == "\r":
            data.append(10)
            if body.startswith("\n", pos):
                pos += 1
        elif digits := _DECIMAL.match(body, pos - 1):
            value = int(digits[0])
            if value > 255:
                raise LexerError(token.line, "invalid byte escape")
            data.append(value)
            pos = digits.end()
        else:
            data.extend(_ESCAPES.get(code, code).encode("utf-8"))
    data.extend(body[pos:].encode("utf-8"))
    return data.decode("utf-8", "surrogateescape")
