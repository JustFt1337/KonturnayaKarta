import unittest

from luau_ast_roles import BOTH, READ, ROLE_SHA256, WRITE, classify_fixture, expression


def node(tag, location, **fields):
    return {'type': tag, 'location': location, **fields}


class RoleTests(unittest.TestCase):
    def test_bare_compound_local_is_one_position_not_two_occurrences(self):
        binder = node('AstLocal', '0,6 - 0,7', name='x', luauType=None, isConst=False)
        use = node('AstExprLocal', '2,0 - 2,1', local=binder)
        rows = list(expression(use, BOTH, 'target', 'AstStatCompoundAssign', 'var'))
        self.assertEqual(len(rows), 1)
        self.assertEqual(rows[0]['syntactic_role'], BOTH)
        self.assertEqual(rows[0]['declaration_span'], (0, 6, 0, 7))

    def test_indexed_compound_slot_and_receiver_key_are_distinct(self):
        receiver = node('AstExprGlobal', '4,0 - 4,3', **{'global': 'map'})
        key = node('AstExprGlobal', '4,4 - 4,7', **{'global': 'key'})
        target = node('AstExprIndexExpr', '4,0 - 4,8', expr=receiver, index=key)
        rows = list(expression(target, BOTH, 'target', 'AstStatCompoundAssign', 'var'))
        self.assertEqual([(r['kind'], r['syntactic_role'], r['context']) for r in rows],
                         [('indexed_slot', BOTH, 'target'), ('global', READ, 'key'),
                          ('global', READ, 'receiver')])

    def test_dot_field_label_is_not_its_own_name_read(self):
        receiver = node('AstExprGlobal', '3,0 - 3,6', **{'global': 'object'})
        target = node('AstExprIndexName', '3,0 - 3,11', expr=receiver, index='slot',
                      indexLocation='3,7 - 3,11', op='.')
        rows = list(expression(target, WRITE, 'target', 'AstStatAssign', 'vars'))
        self.assertEqual(rows[0]['label'], 'slot')
        self.assertEqual([r.get('name') for r in rows], [None, 'object'])
        self.assertEqual(rows[1]['parent_node'], 'AstExprIndexName')

    def test_unsupported_node_and_wrong_fixture_are_rejected(self):
        with self.assertRaisesRegex(ValueError, 'unsupported'):
            list(expression(node('AstExprCall', '3,0 - 3,1'), READ, 'value', 'AstStatAssign', 'values'))
        with self.assertRaisesRegex(ValueError, 'fixed role fixture'):
            classify_fixture(b'{}', producer_status=0, fixture_sha256='0' * 64)
        with self.assertRaisesRegex(ValueError, 'success'):
            classify_fixture(b'{}', producer_status=1, fixture_sha256=ROLE_SHA256)
