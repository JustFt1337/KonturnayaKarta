import unittest
from dataclasses import FrozenInstanceError
from unittest.mock import Mock

from generic_ttl import ExpiringEntry, read_live_entry


class TTLTests(unittest.TestCase):
    def test_missing_does_not_read_clock(self):
        clock = Mock(side_effect=AssertionError('unexpected clock read'))
        self.assertIsNone(read_live_entry({}, 'k', clock=clock))
        clock.assert_not_called()

    def test_strict_boundary_preserves_entry_and_never_evicts(self):
        entry = ExpiringEntry(None, 10)
        data = {'k': entry}
        for now, expected in ((9, entry), (10, None), (11, None)):
            clock = Mock(return_value=now)
            self.assertIs(read_live_entry(data, 'k', clock=clock), expected)
            clock.assert_called_once_with()
            self.assertIs(data['k'], entry)

    def test_shallow_immutable_view(self):
        value = []
        entry = ExpiringEntry(value, 0)
        with self.assertRaises(FrozenInstanceError):
            entry.expires_at = 1
        self.assertIs(read_live_entry({'k': entry}, 'k', clock=lambda: -1).value,
                      value)

    def test_large_integers_remain_exact(self):
        expiry = 1 << 100
        entry = ExpiringEntry(False, expiry)
        self.assertIs(read_live_entry({'k': entry}, 'k', clock=lambda: expiry - 1), entry)

    def test_reject_outside_domain(self):
        class SubDict(dict):
            pass
        class SubInt(int):
            pass
        entry = ExpiringEntry(0, 5)
        for val in (True, 4.0, '4', SubInt(4)):
            with self.subTest(val=val):
                with self.assertRaises(TypeError):
                    ExpiringEntry('x', val)
                with self.assertRaises(TypeError):
                    read_live_entry({'k': entry}, 'k', clock=lambda: val)
        for data, key in (({'k': None}, 'k'), ({}, False), (SubDict(), 'k')):
            with self.subTest(data=data, key=key):
                clock = Mock()
                with self.assertRaises(TypeError):
                    read_live_entry(data, key, clock=clock)
                clock.assert_not_called()

    def test_clock_exception_propagates_without_eviction(self):
        entry = ExpiringEntry('v', 5)
        data = {'k': entry}
        clock = Mock(side_effect=KeyError('from clock'))
        with self.assertRaisesRegex(KeyError, 'from clock'):
            read_live_entry(data, 'k', clock=clock)
        self.assertIs(data['k'], entry)
