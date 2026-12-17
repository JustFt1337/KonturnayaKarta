import unittest
from collections import UserDict

from generic_presence import get_or, is_marked


class PresenceTests(unittest.TestCase):
    def test_absence_uses_fallback_by_identity(self):
        record, fallback = {'other': None}, object()
        self.assertIs(get_or(record, 'missing', fallback), fallback)
        self.assertEqual(record, {'other': None})

    def test_present_values_preserve_identity_including_none(self):
        for value in (None, False, 0, '', [], {}, object()):
            with self.subTest(value=value):
                record = {'k': value}
                self.assertIs(get_or(record, 'k', object()), value)
                self.assertIs(record['k'], value)

    def test_fallback_is_not_invoked(self):
        def fallback():
            self.fail('fallback must be returned without calling it')
        self.assertIs(get_or({}, 'k', fallback), fallback)

    def test_strict_true_does_not_test_truthiness(self):
        class TruthinessTrap:
            def __bool__(self):
                raise AssertionError('must not evaluate truthiness')
        self.assertTrue(is_marked({'k': True}, 'k'))
        self.assertFalse(is_marked({}, 'k'))
        for value in (False, None, 0, 1, 1.0, 'true', [], [1], TruthinessTrap()):
            self.assertFalse(is_marked({'k': value}, 'k'))

    def test_unsupported_record_and_key_are_rejected(self):
        class SubDict(dict):
            pass
        class SubStr(str):
            pass
        for record, key in ((UserDict(), 'k'), (SubDict(), 'k'), ({}, False),
                            ({}, 0), ({}, SubStr('k'))):
            with self.subTest(record=record, key=key):
                with self.assertRaises(TypeError):
                    get_or(record, key, None)
                with self.assertRaises(TypeError):
                    is_marked(record, key)
