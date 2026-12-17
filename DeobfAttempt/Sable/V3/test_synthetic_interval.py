import unittest

from synthetic_interval import Block, Branch, BudgetExceeded, solve


class IntervalTests(unittest.TestCase):
    def test_loop_counter_benchmark_and_edge_reactivation(self):
        graph = {
            'entry': Block((('set', 'n', 0),), ('test',)),
            'test': Block(end=Branch('n', 'lt', 10000, 'step', 'exit')),
            'step': Block((('add', 'n', 1),), ('test',)), 'exit': Block(),
        }
        for options, visits, value in (({'widening': False}, 20003, (10000, 10000)),
                                       ({}, 6, (10000, None)),
                                       ({'thresholds': (10000, 1, 9999, 0)}, 9, (10000, 10000))):
            with self.subTest(options=options):
                res = solve(graph, 'entry', **options)
                self.assertEqual((res.evaluations, res.incoming['exit']['n']), (visits, value))
                self.assertIn(('test', 'no', 'exit'), res.edges)

    def test_widen_nested_cycle_and_never_report_partial_facts(self):
        graph = {'start': Block(end=('header',)),
                 'header': Block((('set', 'x', 0),), ('body',)),
                 'body': Block((('add', 'x', 1),), ('body', 'header'))}
        self.assertEqual(solve(graph, 'start', budget=4).incoming['body']['x'], (0, None))
        with self.assertRaisesRegex(BudgetExceeded, 'after 20 block evaluations'):
            solve(graph, 'start', widening=False, budget=20)

    def test_negative_thresholds(self):
        graph = {'start': Block((('set', 'x', 0),), ('test',)),
                 'test': Block(end=Branch('x', 'lt', -11, 'exit', 'step')),
                 'step': Block((('add', 'x', -1),), ('test',)), 'exit': Block()}
        self.assertEqual(solve(graph, 'start', thresholds=(-12, -11, 0)).incoming['exit']['x'],
                         (-12, -12))

    def test_unknown_barriers_guard_recovery_and_same_destination(self):
        graph = {
            'start': Block((('set', 'x', 0), ('set', 'safe', 3), ('forget', 'x')),
                           ('branch', 'global')),
            'branch': Block(end=Branch('x', 'eq', 0, 'join', 'join')),
            'global': Block((('havoc',),), ('test',)),
            'test': Block(end=Branch('x', 'eq', 0, 'positive', 'negative')),
            'join': Block(), 'positive': Block(), 'negative': Block(),
        }
        res = solve(graph, 'start')
        self.assertEqual(res.incoming['join'], {'safe': (3, 3)})
        self.assertEqual(res.incoming['positive'], {'x': (0, 0)})
        self.assertEqual(res.incoming['negative'], {})
        self.assertTrue({('branch', 'yes', 'join'), ('branch', 'no', 'join')} <= res.edges)

    def test_convex_hole_and_guard_impossibility(self):
        graph = {'start': Block(end=('left', 'right')),
                 'left': Block((('set', 'x', 0),), ('join',)),
                 'right': Block((('set', 'x', 2),), ('join',)),
                 'join': Block(end=Branch('x', 'eq', 1, 'hole', 'rest')),
                 'hole': Block(end=Branch('x', 'lt', 1, 'impossible', 'rest')),
                 'rest': Block(), 'impossible': Block()}
        res = solve(graph, 'start')
        self.assertEqual(res.incoming['hole']['x'], (1, 1))
        self.assertEqual(res.incoming['rest']['x'], (0, 2))
        self.assertNotIn('impossible', res.incoming)

    def test_invalid_inputs_rejected_before_solving(self):
        for graph in ({'a': Block(), 'unreachable': Block(end=('missing',))},
                      {'a': Block((('set', 'x', True),))},
                      {'a': Block((['set', 'x', 1],))},
                      {'a': Block(end=Branch('x', 'unknown', 0, 'a', 'a'))}):
            with self.subTest(graph=graph), self.assertRaises(ValueError):
                solve(graph, 'a')

    def test_stride_bound_does_not_restore_congruence(self):
        graph = {
            'entry': Block((('set', 'x', -2),), ('test',)),
            'test': Block(end=Branch('x', 'lt', 7, 'step', 'exit')),
            'step': Block((('add', 'x', 4),), ('test',)),
            'exit': Block(),
        }
        no_overshoot = solve(graph, 'entry', thresholds=(-2, 4, 6, 7))
        overshoot = solve(graph, 'entry', thresholds=(-2, 4, 6, 7, 10))
        self.assertEqual(no_overshoot.incoming['exit']['x'], (7, None))
        self.assertEqual(overshoot.incoming['exit']['x'], (7, 10))

    def test_convex_join_cannot_track_difference_between_two_variables(self):
        graph = {
            'entry': Block(end=('left', 'right')),
            'left': Block((('set', 'x', 0), ('set', 'y', 1)), ('join',)),
            'right': Block((('set', 'x', 10), ('set', 'y', 11)), ('join',)),
            'join': Block(end=Branch('x', 'lt', 5, 'test', 'exit')),
            'test': Block(end=Branch('y', 'lt', 6, 'exit', 'spurious')),
            'spurious': Block(), 'exit': Block(),
        }
        res = solve(graph, 'entry')
        self.assertEqual(res.incoming['spurious'], {'x': (0, 4), 'y': (6, 11)})

    def test_budget_limit_does_not_publish_a_queued_exit(self):
        graph = {
            'entry': Block((('set', 'x', 0),), ('test',)),
            'test': Block(end=Branch('x', 'lt', 2, 'step', 'exit')),
            'step': Block((('add', 'x', 1),), ('test',)), 'exit': Block(),
        }
        with self.assertRaises(BudgetExceeded):
            solve(graph, 'entry', widening=False, budget=6)
        result = solve(graph, 'entry', widening=False, budget=7)
        self.assertEqual((result.incoming['exit']['x'], result.evaluations), ((2, 2), 7))

    def test_widening_precision_can_depend_on_successor_order(self):
        graph = {
            'entry': Block(end=('left', 'right')),
            'left': Block((('set', 'x', 0),), ('head',)),
            'right': Block((('set', 'x', 2),), ('head',)),
            'head': Block(end=Branch('x', 'lt', 0, 'negative', 'gate')),
            'gate': Block(end=Branch('x', 'lt', 3, 'head', 'above')),
            'negative': Block(), 'above': Block(),
        }
        for order, expected, extra in ((('left', 'right'), (0, None), 'above'),
                                       (('right', 'left'), (None, 2), 'negative')):
            graph['entry'] = Block(end=order)
            widened = solve(graph, 'entry')
            self.assertEqual(widened.incoming['head']['x'], expected)
            self.assertIn(extra, widened.incoming)
            thresholded = solve(graph, 'entry', thresholds=(0, 2))
            self.assertEqual(thresholded.incoming['head']['x'], (0, 2))
            self.assertTrue({'negative', 'above'}.isdisjoint(thresholded.incoming))
