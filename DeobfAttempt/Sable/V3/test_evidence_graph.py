import unittest

from evidence_graph import graph


class GraphTests(unittest.TestCase):
    def setUp(self):
        self.link = dict(parent_vm=1, target_id=2, evidence='upstream_capture_record',
                         slot_count=1, target_kind='upstream_non_vm')
        self.entry = dict(id=2, lexical_references=[dict(namespace='K', id=2)])
        self.data = {'factory_index': {'entries': [self.entry]},
                     'vm_summary_v2': {'rows': [{'id': 1}, {'id': 3}]},
                     'archive_audit_v2': {'links': [self.link]}}

    def test_namespace_collision_and_isolated_node(self):
        result = graph(self.data)
        self.assertEqual([n['id'] for n in result['nodes']],
                         ['Factory:2', 'K:2', 'UpstreamNonVM:2', 'VM:1', 'VM:3'])
        ref, capture = result['edges']
        self.assertEqual(ref['evidence'], 'lexical_reference')
        self.assertEqual(capture['descriptor_count'], 1)
        self.assertEqual(capture['target'], 'UpstreamNonVM:2')
        self.assertNotIn('slot_count', capture)

    def test_reject_mislabelled_or_dangling_capture(self):
        for invalid in ({'target_kind': 'vm'}, {'parent_vm': 9},
                        {'target_id': True}, {'evidence': 'call'}, {'slot_count': -1},
                        {'descriptor_count': 2}):
            with self.subTest(invalid=invalid), self.assertRaises(ValueError):
                graph({**self.data, 'archive_audit_v2': {'links': [self.link | invalid]}})

    def test_deterministic_order_and_legacy_alias(self):
        self.entry['lexical_references'].append(dict(namespace='VM', id=1))
        expected = graph(self.data)
        self.entry['lexical_references'].reverse()
        self.link['descriptor_count'] = self.link.pop('slot_count')
        self.data['vm_summary_v2']['rows'].reverse()
        self.assertEqual(graph(self.data), expected)

    def test_no_stats_or_duplicate_vm(self):
        with self.assertRaisesRegex(ValueError, 'full catalog'):
            graph({})
        self.data['vm_summary_v2']['rows'].append({'id': 3})
        with self.assertRaisesRegex(ValueError, 'duplicate'):
            graph(self.data)


if __name__ == '__main__':
    unittest.main()
