from collections import defaultdict
import random
import unittest

from generic_text import DigitRun, first_ascii_digit_run, lookup_first_digit_run


class DigitRunTests(unittest.TestCase):
    def test_leading_zeros_ascii_only_and_code_point_offsets(self):
        text = '💡١٢x007９8'
        run = first_ascii_digit_run(text)
        self.assertEqual(run, DigitRun('007', 4, 7))
        self.assertEqual(text[run.start:run.stop], run.text)

    def test_missing_and_no_implicit_coercion(self):
        for text in (None, '', 'é١٢９'):
            self.assertIsNone(first_ascii_digit_run(text))
        for value in (17, b'17', False):
            with self.subTest(value=value), self.assertRaises(TypeError):
                first_ascii_digit_run(value)

    def test_long_digit_run_is_not_converted_to_int(self):
        digits = '0' * 6_000 + '1'
        self.assertEqual(first_ascii_digit_run(digits), DigitRun(digits, 0, len(digits)))

    def test_against_character_scanning(self):
        source = random.Random(23)
        digits = set('0123456789')
        for _ in range(600):
            text = ''.join(source.choices('ab ０٩-💡0129', k=source.randrange(70)))
            start = next((i for i, char in enumerate(text) if char in digits), None)
            if start is None:
                self.assertIsNone(first_ascii_digit_run(text))
                continue
            stop = next((i for i in range(start, len(text)) if text[i] not in digits), len(text))
            self.assertEqual(first_ascii_digit_run(text), DigitRun(text[start:stop], start, stop))

    def test_present_falsy_values_are_not_missing(self):
        for payload in (None, False, 0, '', []):
            with self.subTest(payload=payload):
                result = lookup_first_digit_run('x007', {'007': payload})
                self.assertEqual(result[0], DigitRun('007', 1, 4))
                self.assertIs(result[1], payload)

    def test_lookup_does_not_skip_first_run_or_insert_defaults(self):
        values = defaultdict(lambda: 'new', {'8': 'later', '7': 'no zero padding'})
        self.assertIsNone(lookup_first_digit_run('x007 8', values))
        self.assertNotIn('007', values)

    def test_no_mapping_access_without_a_run(self):
        class Values(dict):
            def get(self, *args):
                raise AssertionError('lookup was not expected')

        self.assertIsNone(lookup_first_digit_run('é💡١٢', Values()))
