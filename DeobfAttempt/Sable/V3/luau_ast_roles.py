"""Classify syntactic positions in one fixed synthetic luau-ast fixture.

Not a general AST visitor, type checker or Luau parser. These are positions,
not actual writes, effects or verified runtime behavior.
"""
import hashlib
import json

from luau_ast_observations import finite_number, kind, name, span, strict_object

ROLE_SOURCE = (b'local x = initial\nx = y\nx += step\nobject.slot = x\n'
               b'map[key] += bonus\nmap[key].inner = other[index]\nreturn x, other.slot\n')
ROLE_SHA256 = hashlib.sha256(ROLE_SOURCE).hexdigest()
READ, WRITE, BOTH, DECLARE = ('read_position', 'write_position',
                              'read_write_position', 'declaration_position')
FIELDS = {
    'AstStatBlock': {'body', 'hasEnd'}, 'AstStatLocal': {'vars', 'values'},
    'AstStatAssign': {'vars', 'values'}, 'AstStatCompoundAssign': {'var', 'value', 'op'},
    'AstStatReturn': {'list'}, 'AstLocal': {'name', 'luauType', 'isConst'},
    'AstExprLocal': {'local'}, 'AstExprGlobal': {'global'},
    'AstExprIndexName': {'expr', 'index', 'indexLocation', 'op'},
    'AstExprIndexExpr': {'expr', 'index'},
}
STATEMENT_TAGS = ('AstStatLocal', 'AstStatAssign', 'AstStatCompoundAssign',
                  'AstStatAssign', 'AstStatCompoundAssign', 'AstStatAssign',
                  'AstStatReturn')


def checked_node(node):
    tag = kind(node)
    if not isinstance(tag, str) or tag not in FIELDS or set(node) != {'type', 'location'} | FIELDS[tag]:
        raise ValueError(f'unsupported AST node or fields: {tag!r}')
    return tag


def named_span(node, field='location', *, identifier):
    location = span({'location': node.get(field)})
    a, start, b, stop = location
    lines = ROLE_SOURCE.split(b'\n')
    if a != b or a >= len(lines) or stop > len(lines[a]) or lines[a][start:stop] != identifier.encode('ascii'):
        raise ValueError('identifier span does not match fixed fixture')
    return location


def local(node):
    if checked_node(node) != 'AstLocal' or node['luauType'] is not None or node['isConst'] is not False:
        raise ValueError('only unannotated local binders are supported')
    identifier = name(node, 'name')
    return identifier, named_span(node, identifier=identifier)


def rows_of(node, field):
    rows = node[field]
    if not isinstance(rows, list) or not all(isinstance(row, dict) for row in rows):
        raise ValueError(f'{field} must be an AST node list')
    return rows


def expression(node, role, context, parent, field, *, depth=0):
    if depth > 12:
        raise ValueError('fixed fixture expression depth exceeded')
    tag = checked_node(node)
    row = dict(syntactic_role=role, context=context, parent_node=parent, parent_field=field)
    if tag == 'AstExprLocal':
        identifier, declaration = local(node['local'])
        yield dict(row, kind='local', name=identifier, declaration_span=declaration,
                   span=named_span(node, identifier=identifier))
    elif tag == 'AstExprGlobal':
        identifier = name(node, 'global')
        yield dict(row, kind='global', name=identifier, span=named_span(node, identifier=identifier))
    elif tag in ('AstExprIndexName', 'AstExprIndexExpr'):
        if tag == 'AstExprIndexExpr':
            yield dict(row, kind='indexed_slot', span=span(node))
            yield from expression(node['index'], READ, 'key', tag, 'index', depth=depth + 1)
        else:
            if node['op'] != '.':
                raise ValueError('only dot selectors are supported')
            identifier = name(node, 'index')
            yield dict(row, kind='named_slot', label=identifier, span=span(node),
                       label_span=named_span(node, 'indexLocation', identifier=identifier))
        yield from expression(node['expr'], READ, 'receiver', tag, 'expr', depth=depth + 1)
    else:
        raise ValueError(f'unsupported expression in fixed fixture: {tag!r}')


def classify_fixture(raw: bytes, *, producer_status: int, fixture_sha256: str) -> dict:
    """Observe trusted parse output for ROLE_SOURCE only; hash is not attestation."""
    if type(producer_status) is not int or producer_status != 0:
        raise ValueError('luau-ast did not report success')
    if fixture_sha256 != ROLE_SHA256 or not isinstance(raw, bytes) or len(raw) > (16 << 10):
        raise ValueError('expected bounded JSON for the fixed role fixture')
    try:
        box = json.loads(raw.decode('utf-8'), object_pairs_hook=strict_object,
                         parse_constant=finite_number, parse_float=finite_number)
    except RecursionError as exc:
        raise ValueError('fixture JSON nesting limit exceeded') from exc
    if not isinstance(box, dict) or set(box) != {'root', 'commentLocations'} or box['commentLocations'] != []:
        raise ValueError('unexpected fixed fixture envelope')
    root = box['root']
    if checked_node(root) != 'AstStatBlock' or root['hasEnd'] is not True:
        raise ValueError('expected complete fixture block')
    statements = rows_of(root, 'body')
    if tuple(kind(item) for item in statements) != STATEMENT_TAGS:
        raise ValueError('unexpected statements in fixed fixture')
    rows = []
    for node in statements:
        tag = checked_node(node)
        if tag == 'AstStatLocal':
            for binding in rows_of(node, 'vars'):
                identifier, location = local(binding)
                rows.append(dict(kind='declaration', name=identifier, span=location,
                                 syntactic_role=DECLARE, context='binding',
                                 parent_node=tag, parent_field='vars'))
            contexts = [('values', READ, 'initializer')]
        elif tag == 'AstStatAssign':
            contexts = [('vars', WRITE, 'target'), ('values', READ, 'value')]
        elif tag == 'AstStatCompoundAssign':
            if node['op'] != 'Add':
                raise ValueError('fixture expects additive compound assignment')
            rows.extend(expression(node['var'], BOTH, 'target', tag, 'var'))
            rows.extend(expression(node['value'], READ, 'value', tag, 'value'))
            continue
        else:
            contexts = [('list', READ, 'return_value')]
        for field, role, context in contexts:
            for expr in rows_of(node, field):
                rows.extend(expression(expr, role, context, tag, field))
    if len(rows) != 23:
        raise ValueError('incomplete fixed fixture observations')
    return dict(scope='syntactic_position_only', fixture_sha256=ROLE_SHA256,
                upstream_runtime='not_tested', observations=sorted(
                    rows, key=lambda row: (row['span'], row['kind'], row['syntactic_role'])))
