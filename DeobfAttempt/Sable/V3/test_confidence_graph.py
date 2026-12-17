import hashlib
import unittest
from unittest.mock import patch

from confidence_graph import PINNED_COMMIT, add_confidence, confidence_graph


class ConfidenceTests(unittest.TestCase):
    def setUp(self):
        self.catalog = {
            'factory_index': {'entries': [
                {'id': 5093, 'first_line': 3385, 'last_line': 3403,
                 'lexical_references': [{'namespace': 'K', 'id': 1}]},
                {'id': 11776, 'first_line': 7736, 'last_line': 7768, 'lexical_references': []},
                {'id': 10684, 'first_line': 6957, 'last_line': 6967, 'lexical_references': []},
                {'id': 11153, 'first_line': 7200, 'last_line': 7207, 'lexical_references': []},
                {'id': 12223, 'first_line': 8027, 'last_line': 8036, 'lexical_references': []},
                {'id': 13330, 'first_line': 8730, 'last_line': 8740, 'lexical_references': []},
            ]},
            'vm_summary_v2': {'rows': [{'id': 5093}, {'id': 2}]},
            'archive_audit_v2': {'links': [
                {'parent_vm': 5093, 'target_id': 2, 'target_kind': 'vm',
                 'slot_count': 1, 'evidence': 'upstream_capture_record'},
            ]},
        }

    def test_baseline_labels_and_isolates(self):
        out = confidence_graph(self.catalog)
        self.assertEqual(out['scope'], 'static_provenance_only')
        self.assertEqual(len(out['edges']), 2)
        lexical, archived = out['edges']
        self.assertEqual(lexical['confidence_tier'], 'lexical_hint')
        self.assertEqual(archived['confidence_tier'], 'archived_candidate')
        nodes = {entry['id'] for entry in out['nodes']}
        self.assertTrue({'VM:5093', 'Factory:5093', 'Factory:11776'} <= nodes)
        self.assertNotIn('confidence_tier', self.catalog['archive_audit_v2']['links'][0])

    def test_reviewed_edges_are_undirected_deterministic_and_pin_source(self):
        source = b'synthetic fixture, not real reviewed text'
        with patch('confidence_graph.PINNED_SHA256', hashlib.sha256(source).hexdigest()):
            out = confidence_graph(self.catalog, source)
            self.catalog['factory_index']['entries'].reverse()
            self.assertEqual(out, confidence_graph(self.catalog, source))
        reviews = [edge for edge in out['edges'] if edge['confidence_tier'] == 'reviewed_static']
        self.assertEqual(len(reviews), 4)
        self.assertTrue(all(not edge['directed'] for edge in reviews))
        self.assertTrue(all(edge['review_basis']['commit'] == PINNED_COMMIT for edge in reviews))
        self.assertIn('matching_body', {edge['relationship'] for edge in reviews})

    def test_wrong_bytes_fail_closed(self):
        with self.assertRaisesRegex(ValueError, 'byte-exact'):
            confidence_graph(self.catalog, b'wrong source')

    def test_wrong_catalog_evidence_fails_closed(self):
        source = b'synthetic fixture'
        with patch('confidence_graph.PINNED_SHA256', hashlib.sha256(source).hexdigest()):
            self.catalog['factory_index']['entries'][0]['first_line'] -= 1
            with self.assertRaisesRegex(ValueError, 'range disagrees'):
                confidence_graph(self.catalog, source)

    def test_unknown_evidence_and_conflicting_tier(self):
        with self.assertRaisesRegex(ValueError, 'unsupported'):
            add_confidence({'evidence': 'call'})
        with self.assertRaisesRegex(ValueError, 'conflicts'):
            add_confidence({'evidence': 'lexical_reference', 'confidence_tier': 'reviewed_static'})


if __name__ == '__main__':
    unittest.main()
