import io
import os
from pathlib import Path
import unittest
from unittest.mock import patch

from smoke import (python_json, verify_coverage, verify_graph_inventory, verify_pins,
                   verify_shape_inventory, verify_vm_focus)


class SmokeTests(unittest.TestCase):
    def setUp(self):
        self.factory = {'assignments': 4, 'aliases': 1, 'without_parameters': 2}
        self.shape = {'bodies': 3, 'aliases_excluded': 1}
        self.registry = {'reviewed_static': 1}
        self.coverage = {'total_bodies': 3, 'rows': [
            {'parameter_group': 'without_outer_parameters', 'lexical_group': 'no_lexical_markers', 'review_state': 'reviewed_static', 'count': 1},
            {'parameter_group': 'without_outer_parameters', 'lexical_group': 'no_lexical_markers', 'review_state': 'unreviewed', 'count': 1},
            {'parameter_group': 'with_outer_parameters', 'lexical_group': 'no_lexical_markers', 'review_state': 'unreviewed', 'count': 1},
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

    def test_invalid_or_duplicate_coverage_buckets_are_rejected(self):
        for count in (-1, True, 0):
            with self.subTest(count=count), self.assertRaisesRegex(ValueError, 'invalid coverage'):
                self.coverage['rows'][0]['count'] = count
                verify_coverage(self.factory, self.shape, self.registry, self.coverage)
        self.coverage['rows'][0]['count'] = 1
        self.coverage['rows'].append(dict(self.coverage['rows'][0]))
        with self.assertRaisesRegex(ValueError, 'duplicate coverage'):
            verify_coverage(self.factory, self.shape, self.registry, self.coverage)

    def test_graph_node_and_edge_identity_checked(self):
        catalog = {
            'factory_index': {'entries': [{'id': 1, 'lexical_references': []}]},
            'vm_summary_v2': {'rows': [{'id': 8}]},
            'archive_audit_v2': {'links': [{'parent_vm': 8, 'target_kind': 'vm',
                                           'target_id': 8, 'descriptor_count': 2}]},
        }
        graph = {
            'nodes': [{'id': 'Factory:1', 'declared_in_index': True},
                      {'id': 'VM:8', 'declared_in_index': True}],
            'edges': [{'source': 'VM:8', 'target': 'VM:8', 'evidence': 'upstream_capture_record',
                       'descriptor_count': 2}],
        }
        verify_graph_inventory(catalog, graph)
        graph['nodes'][0]['id'] = 'Factory:2'
        with self.assertRaisesRegex(ValueError, 'node identity'):
            verify_graph_inventory(catalog, graph)
        graph['nodes'][0]['id'] = 'Factory:1'
        graph['edges'][0]['target'] = 'Factory:1'
        with self.assertRaisesRegex(ValueError, 'edge identity'):
            verify_graph_inventory(catalog, graph)

    def test_shape_group_detail_and_pinned_focus_verified(self):
        shape = {
            'entries': [{'id': i, 'body_text_sha256': 'shared', 'shape_sha256': None,
                         'simple_returned_headers': []} for i in (1, 2)],
            'counts': {'bodies_with_one_simple_returned_header': 0,
                       'exact_body_groups': 1, 'shape_candidate_groups': 0},
            'exact_body_groups': [[1, 2]], 'shape_candidate_groups': [],
        }
        entries = [{'id': i, 'alias': None} for i in (1, 2)]
        verify_shape_inventory(entries, shape)
        shape['exact_body_groups'] = [[1, 3]]
        with self.assertRaisesRegex(ValueError, 'grouping'):
            verify_shape_inventory(entries, shape)
        focus = {'focus': {'vm': 156, 'indirect_records': 14,
                           'indirect_with_recorded_successors': 0}}
        verify_vm_focus(focus)
        focus['focus']['vm'] = 999
        with self.assertRaisesRegex(ValueError, 'focus'):
            verify_vm_focus(focus)
