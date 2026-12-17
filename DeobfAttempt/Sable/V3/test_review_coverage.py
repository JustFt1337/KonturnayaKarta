import unittest

from review_coverage import coverage


def body(i, *, alias=None, params=(), markers=()):
    return {'id': i, 'alias': alias, 'parameters': params, 'environment_markers': markers}


class CoverageTests(unittest.TestCase):
    def test_control_is_not_a_contract_or_unreviewed(self):
        rows = [body(1), body(2), body(3), body(4, params=('captures',), markers=('game',)),
                body(5, alias='helper')]
        registry = {'entries': [{'id': 1, 'evidence': 'reviewed_static'},
                                {'id': 2, 'evidence': 'opaque_negative_control'}]}
        report = coverage(rows, registry)
        self.assertEqual(report['total_bodies'], 4)
        counts = {(r['parameter_group'], r['lexical_group'], r['review_state']): r['count']
                  for r in report['rows']}
        groups = [state for (param, markers, state), n in counts.items()
                  if param == 'without_outer_parameters' and markers == 'no_lexical_markers' and n == 1]
        self.assertEqual(set(groups), {'reviewed_static', 'opaque_negative_control', 'unreviewed'})

    def test_unknown_and_duplicate_provenance_rejected(self):
        record = {'id': 1, 'evidence': 'reviewed_static'}
        with self.assertRaisesRegex(ValueError, 'lacks'):
            coverage([body(1, alias='helper')], {'entries': [record]})
        with self.assertRaisesRegex(ValueError, 'duplicate review'):
            coverage([body(1)], {'entries': [record, record]})
        with self.assertRaisesRegex(ValueError, 'duplicate Factory'):
            coverage([body(1), body(1)], {'entries': [record]})
