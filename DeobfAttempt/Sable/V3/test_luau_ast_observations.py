import json
import unittest

from luau_ast_observations import MAX_BYTES, MAX_DEPTH, extract


def ast(kind, location='0,0 - 0,1', **fields):
    return {'type': kind, 'location': location, **fields}


def observe(*body, producer_status=0):
    root = ast('AstStatBlock', body=list(body))
    return extract(json.dumps({'root': root, 'commentLocations': []}).encode(),
                   producer_status=producer_status)


class LuauAstTests(unittest.TestCase):
    def test_local_binders_distinct_from_references(self):
        outer = ast('AstLocal', '0,6 - 0,7', name='x')
        inner = ast('AstLocal', '1,17 - 1,18', name='x')
        rows = observe(
            ast('AstStatLocal', vars=[outer], values=[]),
            ast('AstStatReturn', list=[
                ast('AstExprFunction', args=[inner], body=ast('AstStatBlock', body=[
                    ast('AstStatReturn', list=[
                        ast('AstExprLocal', '2,5 - 2,6', local=inner),
                        ast('AstExprGlobal', '2,8 - 2,9', **{'global': 'y'}),
                    ]),
                ])),
                ast('AstExprLocal', '3,0 - 3,1', local=outer),
            ]),
        )
        self.assertEqual([r['kind'] for r in rows], [
            'declaration', 'declaration', 'local', 'global', 'local',
        ])
        self.assertEqual(rows[2]['declaration_span'], (1, 17, 1, 18))
        self.assertEqual(rows[-1]['declaration_span'], (0, 6, 0, 7))

    def test_annotation_flag_and_no_repeat_from_reference_stub(self):
        annotation = ast('AstTypeTypeof', expr=ast('AstExprGlobal', **{'global': 'outer'}))
        declaration = ast('AstLocal', name='x', luauType=annotation)
        rows = observe(ast('AstStatLocal', vars=[declaration], values=[]),
                       ast('AstStatReturn', list=[ast('AstExprLocal', local=declaration)]))
        self.assertEqual([r['name'] for r in rows if r['in_type_syntax']], ['outer'])

    def test_parse_failure_and_unsupported_serialized_statement(self):
        with self.assertRaisesRegex(ValueError, 'success'):
            observe(producer_status=1)
        with self.assertRaisesRegex(ValueError, 'recovered'):
            observe(ast('AstStatError'))
        with self.assertRaisesRegex(ValueError, 'unsupported'):
            observe(ast('AstExprFunction'))

    def test_broken_location_and_unsafe_json(self):
        with self.assertRaisesRegex(ValueError, 'location'):
            observe(ast('AstStatReturn', list=[
                ast('AstExprGlobal', '2,0 - 1,0', **{'global': 'bad'}),
            ]))
        for raw in (b'{"root":{}, "root":{}}', b'{"value":NaN}', b'{"value":1e999}',
                    b'\xff', b'x' * (MAX_BYTES + 1)):
            with self.subTest(prefix=raw[:20]), self.assertRaises(ValueError):
                extract(raw, producer_status=0)

    def test_deep_input_is_bounded(self):
        nested = ast('AstExprGlobal', **{'global': 'x'})
        for _ in range(MAX_DEPTH + 3):
            nested = ast('AstExprGroup', expr=nested)
        with self.assertRaisesRegex(ValueError, 'budget'):
            observe(ast('AstStatReturn', list=[nested]))
