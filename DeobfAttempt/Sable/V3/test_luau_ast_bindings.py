import json
import unittest

from luau_ast_bindings import binding_inventory


def ast(tag, i, **fields):
    return {'type': tag, 'location': f'0,{i} - 0,{i+1}', **fields}


def pack(*statements):
    return json.dumps({'root': ast('AstStatBlock', 0, body=statements),
                       'commentLocations': []}).encode()


class BindingInventoryTests(unittest.TestCase):
    def test_shadow_by_span_and_lexical_ancestry(self):
        outer = ast('AstLocal', 1, name='x')
        param = ast('AstLocal', 3, name='y')
        shadow = ast('AstLocal', 5, name='x')
        f = ast('AstExprFunction', 2, args=[param], body=ast('AstStatBlock', 4, body=[
            ast('AstStatLocal', 5, vars=[shadow], values=[ast('AstExprLocal', 6, local=outer)]),
            ast('AstStatReturn', 7, list=[
                ast('AstExprLocal', 8, local=shadow), ast('AstExprLocal', 9, local=param),
            ]),
        ]))
        out = binding_inventory(pack(ast('AstStatLocal', 1, vars=[outer], values=[]),
                                     ast('AstStatReturn', 2, list=[f])), producer_status=0)
        self.assertEqual([(r['owner'], r['declaration_kind']) for r in out['declarations']],
                         [(0, 'local'), (1, 'parameter'), (1, 'local')])
        self.assertEqual([(r['declaration'], r['relation']) for r in out['local_uses']],
                         [(0, 'outer_function_reference'), (2, 'same_function'),
                          (1, 'same_function')])

    def test_member_call_is_only_syntax_and_globals_are_not_locals(self):
        receiver = ast('AstExprGlobal', 1, **{'global': 'table'})
        target = ast('AstExprIndexName', 2, expr=receiver, index='find')
        call = ast('AstExprCall', 3, func=target, args=[])
        out = binding_inventory(pack(ast('AstStatReturn', 4, list=[call])), producer_status=0)
        self.assertEqual([r['name'] for r in out['global_uses']], ['table'])
        self.assertEqual(out['calls'][0]['syntax_name'], 'table.find')
        self.assertFalse(out['calls'][0]['runtime_target_verified'])

    def test_grouped_and_direct_calls_join_the_same_outer_binding(self):
        # Projection of pinned parser output for:
        # local cb=choose
        # return function() return (cb)(),cb() end
        binder = dict(type='AstLocal', location='0,6 - 0,8', name='cb')
        grouped_use = dict(type='AstExprLocal', location='1,26 - 1,28', local=binder)
        direct_use = dict(type='AstExprLocal', location='1,32 - 1,34', local=binder)
        group = dict(type='AstExprGroup', location='1,25 - 1,29', expr=grouped_use)
        result = ast('AstStatReturn', 2, list=[
            ast('AstExprCall', 3, func=group, args=[]),
            ast('AstExprCall', 4, func=direct_use, args=[]),
        ])
        closure = ast('AstExprFunction', 5, args=[], body=ast('AstStatBlock', 6, body=[result]))
        out = binding_inventory(pack(ast('AstStatLocal', 0, vars=[binder], values=[]),
                                     ast('AstStatReturn', 1, list=[closure])), producer_status=0)
        grouped, direct = out['calls']
        self.assertEqual(grouped['callee_span'], (1, 25, 1, 29))
        self.assertEqual(grouped['effective_callee_span'], (1, 26, 1, 28))
        self.assertEqual(direct['callee_span'], (1, 32, 1, 34))
        self.assertNotIn('effective_callee_span', direct)
        uses = {(row['owner'], row['span']): row for row in out['local_uses']}
        origins = []
        for call in (grouped, direct):
            self.assertEqual((call['form'], call['syntax_name']), ('local_callee', 'cb'))
            self.assertFalse(call['runtime_target_verified'])
            key = (call['owner'], call.get('effective_callee_span', call['callee_span']))
            self.assertEqual(uses[key]['relation'], 'outer_function_reference')
            origins.append(uses[key]['declaration'])
        self.assertEqual(origins, [0, 0])

    def test_reject_unsupported_shape_and_nonzero_status(self):
        with self.assertRaisesRegex(ValueError, 'unsupported statement'):
            binding_inventory(pack(ast('AstExprFunction', 1)), producer_status=0)
        with self.assertRaisesRegex(ValueError, 'report success'):
            binding_inventory(pack(), producer_status=1)

    def test_dangling_local_is_not_a_global(self):
        stub = ast('AstLocal', 1, name='x')
        raw = pack(ast('AstStatReturn', 2, list=[ast('AstExprLocal', 3, local=stub)]))
        with self.assertRaisesRegex(ValueError, 'declaration absent'):
            binding_inventory(raw, producer_status=0)

    def test_unary_length_operand_is_still_a_local_use(self):
        record = ast('AstLocal', 1, name='list')
        length = ast('AstExprUnary', 3, op='Len', expr=ast('AstExprLocal', 4, local=record))
        out = binding_inventory(pack(ast('AstStatLocal', 1, vars=[record], values=[]),
                                     ast('AstStatReturn', 2, list=[length])), producer_status=0)
        self.assertEqual([(r['name'], r['relation']) for r in out['local_uses']],
                         [('list', 'same_function')])

    def test_only_empty_table_constructor_is_supported(self):
        empty = ast('AstStatReturn', 1, list=[ast('AstExprTable', 2, items=[])])
        self.assertEqual(binding_inventory(pack(empty), producer_status=0)['local_uses'], [])
        nonempty = ast('AstStatReturn', 1, list=[ast('AstExprTable', 2, items=[{}])])
        with self.assertRaisesRegex(ValueError, 'only empty table'):
            binding_inventory(pack(nonempty), producer_status=0)
