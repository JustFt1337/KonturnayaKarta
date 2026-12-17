import random
import unittest

from synthetic_dataflow import Block, Op, solve


class DataflowTests(unittest.TestCase):
    def test_merge_requires_same_value_on_every_path(self):
        for other, expected in ((7, {'x': 7}), (9, {})):
            result = solve({
                'start': Block((), ('left', 'right')),
                'left': Block((Op('const', 'x', (7,)),), ('join',)),
                'right': Block((Op('const', 'x', (other,)),), ('join',)),
                'join': Block(()),
                'unreachable': Block((Op('const', 'x', (55,)),), ('join',)),
            }, 'start')
            self.assertEqual(result.incoming['join'], expected)
            self.assertNotIn('unreachable', result.incoming)

    def test_missing_and_killed_are_not_zero(self):
        result = solve({
            'start': Block((Op('const', 'x', (0,)),), ('a', 'b')),
            'a': Block((Op('forget', 'x'),), ('join',)),
            'b': Block((), ('join',)),
            'join': Block((Op('copy', 'y', ('x',)), Op('add', 'z', ('x', 'y')))),
        }, 'start')
        self.assertEqual(result.outgoing['join'], {})

    def test_backedge_weakens_entry_fact(self):
        result = solve({
            'entry': Block((), ('loop',)),
            'loop': Block((Op('const', 'one', (1,)), Op('add', 'x', ('x', 'one'))),
                          ('entry', 'done')),
            'done': Block(()),
        }, 'entry', {'x': 2})
        self.assertNotIn('x', result.incoming['entry'])
        self.assertEqual(result.outgoing['done']['one'], 1)

    def test_incomplete_graph_is_rejected(self):
        with self.assertRaisesRegex(ValueError, 'unknown successor'):
            solve({'entry': Block((), ('missing',))}, 'entry')
        with self.assertRaisesRegex(ValueError, 'invalid operation'):
            solve({'entry': Block((Op('const', 'x', (True,)),))}, 'entry')

    def test_random_dags_against_exhaustive_path_intersection(self):
        rng = random.Random(5291)
        for trial in range(100):
            names = 'abcdef'
            successors = {
                n: tuple(later for later in names[i + 1:] if rng.randrange(3) != 0)
                for i, n in enumerate(names)
            }
            writes = {
                n: {k: rng.randint(-3, 3) for k in ('x', 'y') if rng.randrange(2)}
                for n in names
            }
            graph = {n: Block(tuple(Op('const', k, (v,)) for k, v in writes[n].items()),
                              successors[n]) for n in names}
            paths = {}

            def enumerate_paths(node, before):
                paths.setdefault(node, []).append(before)
                for successor in successors[node]:
                    enumerate_paths(successor, before | writes[node])

            enumerate_paths('a', {})
            oracle = {n: {k: v for k, v in envs[0].items()
                          if all(e.get(k) == v for e in envs)} for n, envs in paths.items()}
            self.assertEqual(solve(graph, 'a').incoming, oracle, f'seed=5291 trial={trial}')


if __name__ == '__main__':
    unittest.main()
