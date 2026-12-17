from fractions import Fraction
import math
import random
import unittest

from generic_numeric import finite_or, is_finite_scalar, round_integer


class NumericTests(unittest.TestCase):
    def test_signed_ties_distinguish_all_policies(self):
        values = [-2.5, -1.5, -0.5, 0.5, 1.5, 2.5]
        for rule, expected in [('positive', [-2, -1, 0, 1, 2, 3]),
                               ('away', [-3, -2, -1, 1, 2, 3]),
                               ('even', [-2, -2, 0, 0, 2, 2])]:
            self.assertEqual([round_integer(x, ties=rule) for x in values], expected)

    def test_nextafter_is_not_a_tie(self):
        for val, expected in [(math.nextafter(0.5, 0), 0), (math.nextafter(0.5, 1), 1),
                              (math.nextafter(-0.5, 0), 0), (math.nextafter(-0.5, -1), -1)]:
            for rule in ('positive', 'away', 'even'):
                self.assertEqual(round_integer(val, ties=rule), expected)

    def test_no_loss_for_huge_integer_and_exact_float(self):
        self.assertEqual(round_integer(10**400 + 1, ties='even'), 10**400 + 1)
        self.assertEqual(round_integer(1e308, ties='away'), int(1e308))
        self.assertEqual(round_integer(-0.0, ties='positive'), 0)

    def test_invalid_inputs(self):
        for x in (True, '2', None):
            with self.assertRaises(TypeError):
                round_integer(x, ties='away')
        for x in (math.inf, -math.inf, math.nan):
            with self.assertRaises(ValueError):
                round_integer(x, ties='away')
        with self.assertRaises(ValueError):
            round_integer(1, ties='invalid')

    def test_seeded_fraction_oracle(self):
        rng = random.Random(11521)
        for _ in range(1200):
            x = math.ldexp(float(rng.randrange(-2000, 2001)), rng.randrange(-8, 8))
            q = Fraction(x)
            n = math.floor(q)
            for rule in ('positive', 'away', 'even'):
                tie_key = (
                    (lambda m: -m) if rule == 'positive' else
                    (lambda m: -abs(m)) if rule == 'away' else (lambda m: m % 2)
                )
                expected = min((n, n + 1), key=lambda m: (abs(q - m), tie_key(m)))
                self.assertEqual(round_integer(x, ties=rule), expected)

    def test_finite_scalar_policy_avoids_coercion_and_preserves_identity(self):
        class IntSubclass(int):
            pass
        class FloatSubclass(float):
            pass
        fallback = object()
        for value in (10 ** 400, -0.0, math.ulp(0.0), -1.5):
            self.assertTrue(is_finite_scalar(value))
            self.assertIs(finite_or(value, fallback), value)
        for value in (True, '1', None, math.inf, math.nan, IntSubclass(1), FloatSubclass(1)):
            self.assertFalse(is_finite_scalar(value))
            self.assertIs(finite_or(value, fallback), fallback)
