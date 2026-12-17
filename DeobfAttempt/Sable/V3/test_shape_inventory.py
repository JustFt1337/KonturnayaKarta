import unittest

from shape_inventory import MAX_INPUT, inventory


def factory(ident, body, args=''):
    return f'Factory[{ident}] = function({args})\n{body}\nend\n'


class ShapeInventoryTests(unittest.TestCase):
    def test_exact_body_match_does_not_ignore_literal_changes(self):
        src = ''.join(factory(i, f'    return "{value}"')
                      for i, value in [(3, 'two'), (2, 'one'), (1, 'one')])
        out = inventory(src)
        self.assertEqual(out['exact_body_groups'], [[1, 2]])
        self.assertEqual(out['shape_candidate_groups'], [[1, 2, 3]])
        self.assertEqual(out['counts']['bodies'], 3)
        self.assertEqual(out, inventory(src.replace('\n', '\r\n')))

    def test_shape_does_not_conflate_keywords_or_capture_profiles(self):
        src = (factory(1, '    return x') + factory(2, '    local x') +
               factory(3, '    return captures[1]', 'captures') +
               factory(4, '    return captures[2]', 'captures') +
               'Factory[5] = forward\n')
        out = inventory(src)
        self.assertEqual(out['shape_candidate_groups'], [])
        self.assertEqual(out['counts']['aliases_excluded'], 1)
        self.assertEqual(out['entries'][2]['catalog_hints']['capture_indices'], {'captures': [1]})

    def test_hints_ignore_comments_literals_comparisons_and_declarations(self):
        out = inventory(factory(1, (
            '    -- fake(); return; a[1] = 2\n'
            '    local s = "fake(); return; object.field = 2"\n'
            '    local t = {[x] = 3}\n'
            '    function Object:scan() end\n'
            '    obj.a += 3\n'
            '    data[i[1]] = 5\n'
            '    return obj.a == real(t)'
        )))
        hints = out['entries'][0]['lexical_hints']
        self.assertEqual(hints['return_keyword_count'], 1)
        self.assertEqual(hints['member_assignment_syntax_count'], 2)
        self.assertEqual(hints['named_call_syntax_count'], 1)

    def test_opaque_interpolation_excluded_from_shape_groups(self):
        src = factory(1, '    return \x60{f()}\x60') + factory(2, '    return \x60{f()}\x60')
        out = inventory(src)
        self.assertEqual(out['exact_body_groups'], [[1, 2]])
        self.assertEqual(out['shape_candidate_groups'], [])
        self.assertIsNone(out['entries'][0]['shape_sha256'])

    def test_factories_with_different_outer_arity_not_same_shape(self):
        out = inventory(factory(1, '    return 3') + factory(2, '    return 3', 'arg'))
        self.assertEqual(out['exact_body_groups'], [[1, 2]])
        self.assertEqual(out['shape_candidate_groups'], [])

    def test_returned_header_has_own_parameters_and_can_be_variadic(self):
        src = factory(1, '    return function(a, b, ...)\n        return a\n    end')
        out = inventory(src)
        row = out['entries'][0]
        self.assertEqual(row['factory_parameter_count'], 0)
        self.assertEqual(row['simple_returned_headers'], [
            {'named_parameter_count': 2, 'variadic': True}
        ])

    def test_reject_oversized_input(self):
        with self.assertRaisesRegex(ValueError, 'limit'):
            inventory(' ' * (MAX_INPUT + 1))


if __name__ == '__main__':
    unittest.main()
