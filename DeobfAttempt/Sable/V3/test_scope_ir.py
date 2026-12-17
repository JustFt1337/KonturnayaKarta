import unittest

from scope_ir import (MAX_DEPTH, Access, Assign, Block, Call, Capture, Function,
                      Literal, Local, LocalFunction, Ref, Use, analyze)


class ScopeTests(unittest.TestCase):
    def test_initializer_then_same_block_shadowing(self):
        report = analyze(Block((Local('x', Ref('x')), Local('x', Ref('x')), Use(Ref('x')))))
        self.assertEqual(report.accesses, (Access(0, 'x', 'read', 'external', None),
                                           Access(0, 'x', 'read', 'local', 0),
                                           Access(0, 'x', 'read', 'local', 1)))

    def test_block_shadowing_does_not_escape(self):
        report = analyze(Block((Local('x'), Block((Local('x', Ref('x')), Use(Ref('x')))),
                                Use(Ref('x')))))
        self.assertEqual([access.binding for access in report.accesses], [0, 1, 0])

    def test_later_local_is_not_a_forward_declaration(self):
        report = analyze(Block((Use(Function((), Block((Use(Ref('later')),)))),
                                Local('later'), Use(Ref('later')))))
        self.assertEqual(report.accesses, (Access(1, 'later', 'read', 'external', None),
                                           Access(0, 'later', 'read', 'local', 0)))

    def test_recursive_local_function_and_plain_initializer_are_distinct(self):
        closure = Function((), Block((Use(Call(Ref('f'))),)))
        self.assertEqual(analyze(Block((LocalFunction('f', closure),))).captures,
                         (Capture(1, 0, True, False, False),))
        ordinary = analyze(Block((Local('f', closure),)))
        self.assertEqual(ordinary.captures, ())
        self.assertEqual(ordinary.accesses[0].resolution, 'external')

    def test_direct_and_forwarded_capture_flags_and_external_write(self):
        inner = Function((), Block((Assign('x', Ref('x')), Assign('out', Literal()))))
        middle = Function((), Block((Use(inner), Use(Ref('x')))))
        report = analyze(Block((Local('x'), Use(middle))))
        self.assertEqual(report.function_parents, (None, 0, 1))
        self.assertEqual(report.captures, (Capture(1, 0, True, False, True),
                                           Capture(2, 0, True, True, False)))
        self.assertIn(Access(2, 'out', 'write', 'external', None), report.accesses)

    def test_parameter_shadowing_and_capture_are_by_binding(self):
        inner = Function((), Block((Use(Ref('x')),)))
        middle = Function(('x',), Block((Use(Ref('x')), Use(inner))))
        report = analyze(Block((Local('x'), Use(middle))))
        self.assertEqual(report.bindings[1].origin, 'parameter')
        self.assertEqual(report.captures, (Capture(2, 1, True, False, False),))
        self.assertEqual(report.accesses[0], Access(1, 'x', 'read', 'local', 1))

    def test_forward_only_parent_and_sibling_not_promoted(self):
        inner = Function((), Block((Use(Ref('x')),)))
        report = analyze(Block((Local('x'), Use(Function((), Block((Use(inner),)))),
                                Use(Function((), Block())))))
        self.assertEqual(report.captures, (Capture(1, 0, False, False, True),
                                           Capture(2, 0, True, False, False)))

    def test_reject_bad_names_duplicate_parameters_and_bounds(self):
        with self.assertRaisesRegex(ValueError, 'invalid'):
            analyze(Block((Local('a.b'),)))
        with self.assertRaisesRegex(ValueError, 'duplicate'):
            analyze(Block((Use(Function(('x', 'x'), Block())),)))
        with self.assertRaisesRegex(ValueError, 'budget'):
            analyze(Block((Local('x'),)), max_nodes=1)
        with self.assertRaises(ValueError):
            analyze(Block(), max_nodes=True)
        program = Block()
        for _ in range(MAX_DEPTH + 2):
            program = Block((program,))
        with self.assertRaisesRegex(ValueError, 'nesting'):
            analyze(program)


if __name__ == '__main__':
    unittest.main()
