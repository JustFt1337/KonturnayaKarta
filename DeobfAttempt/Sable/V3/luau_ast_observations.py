"""Observe names from bounded pinned luau-ast JSON; never invoke or run Luau.

Records are syntax, not effects, resolved calls or upvalues. Locations give
zero-based lines and byte columns. Only the inspected schema is validated.
"""
import argparse
import json
from math import isfinite
import re
import sys

MAX_BYTES, MAX_DEPTH, MAX_ITEMS = 1 << 20, 64, 50_000
LOCATION = re.compile(r'([0-9]{1,9}),([0-9]{1,9}) - ([0-9]{1,9}),([0-9]{1,9})')
NAME = re.compile(r'[A-Za-z_][A-Za-z_0-9]*')
DECL = {
    'AstStatLocal': {'vars'}, 'AstStatLocalFunction': {'name'},
    'AstExprFunction': {'args', 'self'}, 'AstStatFor': {'var'}, 'AstStatForIn': {'vars'},
    'AstStatIf': {'conditionLocal'}, 'AstStatWhile': {'conditionLocal'},
    'AstExprIfElse': {'conditionLocal'},
}
ERRORS = {'AstStatError', 'AstExprError', 'AstTypeError'}


def strict_object(pairs):
    result = dict(pairs)
    if len(result) != len(pairs):
        raise ValueError('duplicate AST JSON key')
    return result


def finite_number(text):
    number = float(text)
    if not isfinite(number):
        raise ValueError('nonfinite AST JSON number')
    return number


def span(obj):
    text = obj.get('location')
    match = LOCATION.fullmatch(text) if isinstance(text, str) else None
    if match is None or (pos := tuple(map(int, match.groups())))[:2] > pos[2:]:
        raise ValueError('invalid AST location')
    return pos


def name(obj, key):
    value = obj.get(key)
    if not isinstance(value, str) or not NAME.fullmatch(value):
        raise ValueError('invalid AST identifier')
    return value


def kind(obj):
    return obj.get('type') if isinstance(obj, dict) else None


def extract(raw: bytes, *, producer_status: int):
    """Pass the actual luau-ast process status: it can print JSON on error."""
    if type(producer_status) is not int or producer_status != 0:
        raise ValueError('luau-ast did not report success')
    if not isinstance(raw, bytes) or len(raw) > MAX_BYTES:
        raise ValueError('expected bounded AST JSON bytes')
    try:
        doc = json.loads(raw.decode('utf-8'), object_pairs_hook=strict_object,
                         parse_constant=finite_number, parse_float=finite_number)
    except RecursionError as exc:
        raise ValueError('AST JSON nesting limit exceeded') from exc
    if not isinstance(doc, dict) or kind(root := doc.get('root')) != 'AstStatBlock':
        raise ValueError('missing luau-ast root block')
    if not isinstance(doc.get('commentLocations'), list):
        raise ValueError('missing luau-ast commentLocations')
    pending = [(root, 0, False, '', '')]
    rows = []
    items = 0
    while pending:
        obj, depth, in_type, parent, field = pending.pop()
        items += 1
        if items > MAX_ITEMS or depth > MAX_DEPTH:
            raise ValueError('AST traversal budget exceeded')
        if isinstance(obj, list):
            pending.extend((child, depth + 1, in_type, parent, field) for child in obj)
        if not isinstance(obj, dict):
            continue
        tag = kind(obj)
        if not isinstance(tag, str) or tag in ERRORS:
            raise ValueError('missing node type or recovered parser error')
        if tag == 'AstStatBlock':
            body = obj.get('body')
            if not isinstance(body, list) or not all(
                isinstance(t := kind(child), str) and t.startswith('AstStat') for child in body
            ):
                raise ValueError('unsupported statement in AST block')
        in_type = in_type or tag.startswith('AstType')
        if tag == 'AstExprLocal':
            local = obj.get('local')
            if kind(local) != 'AstLocal':
                raise ValueError('missing local declaration reference')
            rows.append(dict(kind='local', name=name(local, 'name'), span=span(obj),
                             declaration_span=span(local), in_type_syntax=in_type))
            continue
        if tag == 'AstExprGlobal':
            rows.append(dict(kind='global', name=name(obj, 'global'), span=span(obj),
                             in_type_syntax=in_type))
        if tag == 'AstLocal' and field in DECL.get(parent, ()):
            rows.append(dict(kind='declaration', name=name(obj, 'name'), span=span(obj),
                             in_type_syntax=in_type))
        pending.extend((v, depth + 1, in_type, tag, k) for k, v in obj.items()
                       if isinstance(v, (dict, list)))
    return sorted(rows, key=lambda row: (row['span'], row['kind'], row['name']))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('--producer-status', required=True, type=int)
    args = parser.parse_args()
    print(json.dumps(extract(sys.stdin.buffer.read(MAX_BYTES + 1),
                             producer_status=args.producer_status), indent=2))
