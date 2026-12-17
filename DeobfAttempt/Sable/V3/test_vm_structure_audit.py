import unittest

from vm_structure_audit import audit


def row(mode, pos, *targets):
    return [mode, pos, 0, 0, 0, 0, targets]


class TopologyTests(unittest.TestCase):
    def test_only_archived_reachability_and_observed_envelope(self):
        result = audit({'5': {
            'entry': 1,
            'code': [row(3, 1, (3, 4), (3, 7), (3, 99), (5, 1)),
                     row(3, 4), row(3, 9)],
            'issues': [(3, 4, 'indirect'), (3, 9, 'indirect'),
                       (3, 99, 'oob'), (5, 1, 'oob')],
        }}, 5)
        self.assertEqual(result['focus']['indirect_present_in_archive'], 2)
        self.assertEqual(result['focus']['indirect_reachable_in_recorded_graph'], 1)
        self.assertEqual(result['focus']['indirect_incoming_count_histogram'], {0: 1, 1: 1})
        self.assertEqual(
            {r['placement']: r['recorded_oob'] for r in result['absent_targets']},
            {'inside_observed_envelope': False, 'outside_observed_envelope': True,
             'mode_not_observed': True},
        )

    def test_no_assumption_when_entry_does_not_match(self):
        result = audit({'5': {'entry': 7, 'code': [row(3, 4)], 'issues': []}}, 5)
        self.assertIsNone(result['focus']['indirect_reachable_in_recorded_graph'])

    def test_ambiguous_entry_mode_does_not_depend_on_row_order(self):
        for code in ([row(3, 1), row(4, 1)], [row(4, 1), row(3, 1)]):
            result = audit({'5': {'entry': 1, 'code': code, 'issues': []}}, 5)
            self.assertFalse(result['focus']['entry_unique_in_archive'])
            self.assertIsNone(result['focus']['indirect_reachable_in_recorded_graph'])

    def test_duplicate_node_rejected(self):
        with self.assertRaisesRegex(ValueError, 'duplicate graph node'):
            audit({'5': {'entry': 1, 'code': [row(3, 1), row(3, 1)], 'issues': []}}, 5)


if __name__ == '__main__':
    unittest.main()
