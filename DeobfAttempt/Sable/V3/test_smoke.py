import io
import os
from pathlib import Path
import unittest
from unittest.mock import patch

from smoke import python_json, verify_coverage, verify_pins


class SmokeTests(unittest.TestCase):
    def setUp(self):
        self.factory = {'assignments': 4, 'aliases': 1, 'without_parameters': 2}
        self.shape = {'bodies': 3, 'aliases_excluded': 1}
        self.registry = {'reviewed_static': 1}
        self.coverage = {'total_bodies': 3, 'rows': [
            {'parameter_group': 'without_outer_parameters', 'review_state': 'reviewed_static', 'count': 1},
            {'parameter_group': 'without_outer_parameters', 'review_state': 'unreviewed', 'count': 1},
            {'parameter_group': 'with_outer_parameters', 'review_state': 'unreviewed', 'count': 1},
        ]}

    def test_dynamic_registry_totals(self):
        self.assertEqual(verify_coverage(self.factory, self.shape, self.registry, self.coverage), 2)
        self.coverage['rows'][1]['review_state'] = 'opaque_negative_control'
        self.registry['opaque_negative_control'] = 1
        self.assertEqual(verify_coverage(self.factory, self.shape, self.registry, self.coverage), 1)

    def test_mismatch_is_not_silently_reported(self):
        with self.assertRaisesRegex(ValueError, 'disagrees with registry'):
            verify_coverage(self.factory, self.shape, {'reviewed_static': 2}, self.coverage)
        with self.assertRaisesRegex(ValueError, 'disagree on number'):
            verify_coverage(self.factory, {**self.shape, 'bodies': 4}, self.registry, self.coverage)

    def test_pin_mismatch_detects_bytes_without_rewriting(self):
        with patch('pathlib.Path.open', return_value=io.BytesIO(b'changed\r\n')) as reader:
            with self.assertRaisesRegex(ValueError, 'SHA-256 mismatch'):
                verify_pins(Path('/checkout'))
        reader.assert_called_once_with('rb')

    def test_child_json_does_not_inherit_stdio_encoding(self):
        code = 'import json; print(json.dumps({"value":"тест"}, ensure_ascii=False))'
        with patch.dict(os.environ, {'PYTHONIOENCODING': 'ascii', 'PYTHONUTF8': '0'}):
            self.assertEqual(python_json(['-c', code]), {'value': 'тест'})
