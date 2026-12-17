from copy import deepcopy
import hashlib
import unittest
from unittest.mock import patch

from contract_registry import PIN, load_registry, validate_registry


class RegistryTests(unittest.TestCase):
    def setUp(self):
        self.raw = b'Factory[7] = function()\n    return 3\nend\nFactory[8] = forward\n'
        self.pin = {**PIN, 'sha256': hashlib.sha256(self.raw).hexdigest()}
        self.fixture = {'schema_version': 1, 'source': self.pin, 'entries': [{
            'id': 7, 'range': [1, 3], 'evidence': 'reviewed_static',
            'upstream_runtime': 'not_tested', 'independent_fixture': 'passed',
            'first_report': 'fixture.md',
        }]}

    def test_passing_fixture_does_not_promote_upstream_runtime(self):
        with patch('contract_registry.PIN', self.pin):
            self.assertEqual(validate_registry(self.fixture, self.raw), {'reviewed_static': 1})
            self.fixture['entries'][0]['upstream_runtime'] = 'observed'
            with self.assertRaisesRegex(ValueError, 'upstream runtime'):
                validate_registry(self.fixture, self.raw)

    def test_reject_duplicate_alias_wrong_range_and_unknown_evidence(self):
        for changes, error in (({'id': 8}, 'not a Factory'),
                               ({'id': True}, 'not a Factory'),
                               ({'range': [1, 2]}, 'range mismatch'),
                               ({'evidence': 'confirmed'}, 'unsupported evidence')):
            data = deepcopy(self.fixture)
            data['entries'][0].update(changes)
            with self.subTest(changes=changes), patch('contract_registry.PIN', self.pin):
                with self.assertRaisesRegex(ValueError, error):
                    validate_registry(data, self.raw)
        self.fixture['entries'] *= 2
        with patch('contract_registry.PIN', self.pin), self.assertRaisesRegex(ValueError, 'duplicate'):
            validate_registry(self.fixture, self.raw)

    def test_reject_mismatch_and_boolean_schema(self):
        with patch('contract_registry.PIN', self.pin):
            with self.assertRaisesRegex(ValueError, 'digest mismatch'):
                validate_registry(self.fixture, self.raw + b'\n')
            self.fixture['schema_version'] = True
            with self.assertRaisesRegex(ValueError, 'unsupported schema'):
                validate_registry(self.fixture, self.raw)

    def test_strict_json_rejects_duplicate_and_nonfinite_tokens(self):
        for raw in ('{"entries": [], "entries": []}', '{"evidence": Infinity}'):
            with self.subTest(raw=raw), self.assertRaises(ValueError):
                load_registry(raw)

    def test_entries_must_be_a_list_of_objects(self):
        with patch('contract_registry.PIN', self.pin):
            for entries in (None, {}, [False]):
                with self.subTest(entries=entries), self.assertRaisesRegex(ValueError, 'entries'):
                    validate_registry({**self.fixture, 'entries': entries}, self.raw)
