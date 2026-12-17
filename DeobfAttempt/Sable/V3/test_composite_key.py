import random
import unittest

from composite_key import MAX_PARTS, MAX_SIZE, decode, encode


class CompositeKeyTests(unittest.TestCase):
    def test_colon_collision_is_not_possible(self):
        left, right = ('a:b', 'c'), ('a', 'b:c')
        self.assertEqual(':'.join(left), ':'.join(right))
        self.assertNotEqual(encode(left), encode(right))
        self.assertEqual(decode(encode(left)), left)
        self.assertEqual(decode(encode(right)), right)

    def test_byte_length_and_empty_parts(self):
        self.assertEqual(encode(('é',)), b'K1:2:\xc3\xa9,')
        self.assertEqual(decode(encode(('', '\0', '你,🙂', ''))), ('', '\0', '你,🙂', ''))
        self.assertNotEqual(encode(()), encode(('',)))

    def test_random_roundtrip(self):
        rng = random.Random(776621)
        for _ in range(500):
            value = tuple(''.join(rng.choices('a42🙂é,:\0', k=rng.randrange(9)))
                          for _ in range(rng.randrange(9)))
            key = encode(value)
            self.assertEqual(decode(key), value)
            self.assertEqual(encode(decode(key)), key)

    def test_reject_noncanonical_lengths_truncation_or_bytes(self):
        for key in (b'K1:01:a,', b'K1:1:', b'K1:+1:a,', b'K1:1:\xff,', b'K1:1:ax',
                    b'K1:12345678:a,', b'K0:', b'K1:0,,'):
            with self.subTest(key=key), self.assertRaises(ValueError):
                decode(key)

    def test_bounds_and_types(self):
        with self.assertRaises(ValueError):
            encode(('',) * (MAX_PARTS + 1))
        with self.assertRaises(ValueError):
            decode(b'K1:' + b'0:,' * (MAX_PARTS + 1))
        with self.assertRaises(ValueError):
            encode(('a' * MAX_SIZE,))
        with self.assertRaises(TypeError):
            encode((None,))

    def test_str_subclasses_cannot_override_the_encoding(self):
        class Rogue(str):
            def encode(self, *args):
                return b'\xff'

        with self.assertRaisesRegex(TypeError, 'plain str'):
            encode((Rogue('safe'),))
