"""Lexer checks use only the standard library and local synthetic source."""

import unittest

from tools.build_pipeline.luau_lexer import LexerError, string_value, tokenize


class LexerTests(unittest.TestCase):
    def scan(self, source):
        tokens = tokenize(source)
        offset, line = 0, 1
        for token in tokens:
            self.assertEqual((token.start, token.line), (offset, line))
            self.assertEqual(token.text, source[offset:token.end])
            self.assertGreater(token.end, offset)
            offset = token.end
            line += token.text.count("\n")
        self.assertEqual(offset, len(source))
        return [t for t in tokens if t.kind != "space"]

    def test_long_bracket_widths_comments_and_crlf(self):
        src = (
            "--!strict\r\n--[=[ fake ]==] ' ]=] local s=[==[\r\n"
            "Unicode ☀\r\n--[[a]] ]=] [[x]]]==] -- line [==[\r\n"
            "local t=[[--inline]]--[[block]]return t"
        )
        tokens = self.scan(src)
        self.assertEqual([t.text for t in tokens if t.kind == "comment"], [
            "--!strict", "--[=[ fake ]==] ' ]=]", "-- line [==[", "--[[block]]",
        ])
        self.assertEqual([string_value(t) for t in tokens if t.kind == "string"], [
            "Unicode ☀\n--[[a]] ]=] [[x]]", "--inline",
        ])
        self.assertEqual(tokens[-1].line, 5)
        self.assertEqual(tokenize(""), [])

    def test_nested_interpolation_with_literals_comments_and_type_braces(self):
        src = (
            r"`literal \{ \` \u{1F41D} {a.b} / {({v = `{b.n}:{c}`, "
            + "s = '}', t = [=[}]=] -- ignored }\n"
            + "} :: {v: string}).v} end`"
        )
        tokens = self.scan(src)
        self.assertEqual([t.text for t in tokens if t.kind == "interp"], [
            r"`literal \{ \` \u{1F41D} {", "} / {", "`{", "}:{", "}`", "} end`",
        ])
        self.assertEqual([t.text for t in tokens if t.kind == "name"],
                         ["a", "b", "v", "b", "n", "c", "s", "t", "v", "string", "v"])
        self.assertEqual([t.text for t in tokens if t.kind == "symbol" and t.text in "{}"],
                         ["{", "}", "{", "}"])
        self.assertEqual(self.scan("`simple --x`")[0].kind, "interp")
        self.assertEqual(len(self.scan("`a\\z \r\n b`")), 1)

    def test_numeric_spans_types_methods_and_operators(self):
        src = (
            "export type F<T> = (T, ...number) -> (string | nil)\n"
            "@native local function f(obj: T): number\n"
            "  local x: number = obj:read(0xB_A, 0b_0101, 1_000, .25, 2.e+2, .5E-02) :: number\n"
            "  x //= 3; return x // 2 end"
        )
        tokens = self.scan(src)
        self.assertEqual([t.text for t in tokens if t.kind == "number"],
                         ["0xB_A", "0b_0101", "1_000", ".25", "2.e+2", ".5E-02", "3", "2"])
        self.assertEqual([t.text for t in tokens if t.kind == "keyword"],
                         ["nil", "local", "function", "local", "return", "end"])
        self.assertEqual([t.text for t in tokens if t.kind == "symbol" and len(t.text) > 1],
                         ["...", "->", "::", "//=", "//"])
        self.assertIn("@native", [t.text for t in tokens])
        ops = "+= -= *= /= //= %= ^= ..= == ~= <= >= -> :: // .. ... & | ? @[".split()
        self.assertEqual([t.text for t in self.scan(" ".join(ops))], ops)
        self.assertEqual([t.kind for t in self.scan("continue type export const")], ["name"] * 4)

    def test_escape_values_and_opaque_string_contents(self):
        cases = [
            (r'''"--[[not a comment]] \" \\ \' \a\b\f\n\r\t\v"''',
             "--[[not a comment]] \" \\ ' \a\b\f\n\r\t\v"),
            (r"'\91DEBUG\x5D \u{1F41D}\xC3\169'", "[DEBUG] 🐝é"),
            ("'abc\\\r\ndef\\z\n \t ghi'", "abc\ndefghi"),
            ("[=[\n\nabc\\z]=]", "\nabc\\z"),
            (r'"\000\x01\q"', "\0\1q"),
        ]
        for literal, expected in cases:
            token, = self.scan(literal)
            self.assertEqual(string_value(token), expected)
        binary, = self.scan(r'"\255\128"')
        self.assertEqual(string_value(binary).encode("utf-8", "surrogateescape"), b"\xff\x80")
        with self.assertRaises(TypeError):
            string_value(self.scan("identifier")[0])

    def test_lexical_errors_are_local_and_redacted(self):
        for src in ('"private', "'private\n'", "--[=[private]]", "[==[private]=]",
                    "`private{x", "`private{{x}}`", "`private{x}", "private\x00"):
            with self.assertRaises(LexerError) as caught:
                tokenize(src)
            self.assertNotIn("private", str(caught.exception))
        for bad in (r'"\x0"', r'"\999"', r'"\u{}"', r'"\u{110000}"'):
            with self.assertRaises(LexerError):
                string_value(tokenize(bad)[0])

    def test_interpolation_stack_does_not_depend_on_python_recursion_limit(self):
        count = 1100
        tokens = self.scan("`{" * count + "x" + "}`" * count)
        self.assertEqual(len(tokens), 2 * count + 1)
        self.assertEqual(tokens[count].text, "x")


if __name__ == "__main__":
    unittest.main()
