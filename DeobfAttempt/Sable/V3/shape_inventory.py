"""Static text and shape inventory for generated V2 factory bodies.

Lexical hints, not parsing or proof of purity, effects or equivalence.
Exact body hashes use logical line breaks and exclude the declaration.
Shape hashes preserve token order/keywords/punctuation but abstract names and
literals. A write/call/return hint can occur within nested or unreachable code.
"""
from __future__ import annotations

import argparse
from collections import defaultdict
import hashlib
import json
from pathlib import Path
import re

from sable_catalog import BASE, build_catalog, mask_luau

MAX_INPUT = 8 * 1024 * 1024
KEYWORDS = set('and break continue do else elseif end false for function if in local nil '
               'not or repeat return then true until while'.split())
TOKEN = re.compile(
    r'(?P<name>[A-Za-z_][A-Za-z_0-9]*)|(?P<literal>@+)|'
    r'(?P<number>0[xX][0-9a-fA-F_]+|0[bB][01_]+|'
    r'(?:[0-9][0-9_]*(?:\.(?!\.)[0-9_]*)?|\.[0-9][0-9_]*)(?:[eE][+-]?[0-9_]+)?)|'
    r'(?P<symbol>\.\.=|//=|\.\.\.|\.\.|==|~=|<=|>=|::|//|[+\-*/%^]=|\S)'
)
RETURNED_HEADER = re.compile(
    r'^ {4}return[ \t]+function[ \t]*\(([ \tA-Za-z0-9_,.]*)\)[ \t]*$', re.MULTILINE
)
NAME = re.compile(r'[A-Za-z_][A-Za-z_0-9]*')
ASSIGNS = {'=', '+=', '-=', '*=', '/=', '//=', '%=', '^=', '..='}


def digest(parts):
    encoded = json.dumps(parts, ensure_ascii=False, separators=(',', ':'), sort_keys=True)
    return hashlib.sha256(encoded.encode('utf-8')).hexdigest()


def is_name(tokens, index):
    return index >= 0 and tokens[index][0] == 'name' and tokens[index][1] not in KEYWORDS


def body_shape(masked_body):
    tokens = [(m.lastgroup, m[0]) for m in TOKEN.finditer(masked_body)]
    returns = calls = writes = 0
    opens = []
    bracket_starts = {}
    skeleton = []
    for i, (kind, token) in enumerate(tokens):
        if kind == 'name' and token == 'return':
            returns += 1
        if token == '[':
            opens.append(i)
        elif token == ']' and opens:
            bracket_starts[i] = opens.pop()
        elif token in ASSIGNS:
            field = is_name(tokens, i - 1) and i >= 3 and tokens[i - 2][1] == '.'
            if field or (i - 1 in bracket_starts and (j := bracket_starts[i - 1]) > 0
                         and (is_name(tokens, j - 1) or tokens[j - 1][1] in (']', ')'))):
                writes += 1
        elif token == '(' and is_name(tokens, i - 1):
            j = i - 1
            while j >= 2 and tokens[j - 1][1] in ('.', ':') and is_name(tokens, j - 2):
                j -= 2
            if j == 0 or tokens[j - 1][1] != 'function':
                calls += 1

        if kind == 'symbol' or (kind == 'name' and token in KEYWORDS):
            skeleton.append((kind, token))
        else:
            skeleton.append((kind,))
    return skeleton, {
        'token_count': len(tokens),
        'return_keyword_count': returns,
        'named_call_syntax_count': calls,
        'member_assignment_syntax_count': writes,
    }


def simple_returned_headers(masked_body):
    """Recognize the generated four-space return-function header, if present."""
    headers = []
    for match in RETURNED_HEADER.finditer(masked_body):
        params = [x.strip() for x in match[1].split(',')] if match[1].strip() else []
        variadic = bool(params and params[-1] == '...')
        named = params[:-1] if variadic else params
        if all(NAME.fullmatch(arg) for arg in named):
            headers.append({'named_parameter_count': len(named), 'variadic': variadic})
    return headers


def inventory(source):
    if len(source) > MAX_INPUT:
        raise ValueError('source exceeds inventory character limit')
    source = source.removeprefix('\ufeff')
    entries = build_catalog(source)
    raw = source.splitlines()
    masked = mask_luau(source)[0].splitlines()
    rows = []
    exact = defaultdict(list)
    shapes = defaultdict(list)
    for entry in sorted(entries, key=lambda row: row['id']):
        if entry['alias'] is not None:
            continue
        bounds = slice(entry['first_line'], entry['last_line'])
        marker = {
            'capture_indices': entry['capture_indices'],
            'dynamic_capture_index': entry['dynamic_capture_index'],
            'environment_markers': entry['environment_markers'],
        }
        masked_body = '\n'.join(masked[bounds])
        skeleton, counts = body_shape(masked_body)
        body_hash = digest(raw[bounds])
        shape_hash = None
        ident = entry['id']
        exact[body_hash].append(ident)
        if not entry['has_opaque_interpolation']:
            shape_hash = digest([len(entry['parameters']), marker, skeleton])
            shapes[shape_hash].append(ident)
        rows.append({
            'id': ident,
            'factory_parameter_count': len(entry['parameters']),
            'body_text_sha256': body_hash,
            'shape_sha256': shape_hash,
            'has_opaque_interpolation': entry['has_opaque_interpolation'],
            'lexical_hints': counts,
            'simple_returned_headers': simple_returned_headers(masked_body),
            'catalog_hints': marker,
        })

    def overlapping(groups):
        return sorted((ids for ids in groups.values() if len(ids) > 1),
                      key=lambda group: (-len(group), group))

    exact_groups = overlapping(exact)
    shape_groups = overlapping(shapes)
    return {
        'scope': 'lexical_inventory_not_semantic_equivalence',
        'counts': {
            'bodies': len(rows),
            'aliases_excluded': len(entries) - len(rows),
            'bodies_with_one_simple_returned_header': sum(
                len(row['simple_returned_headers']) == 1 for row in rows),
            'exact_body_groups': len(exact_groups),
            'shape_candidate_groups': len(shape_groups),
        },
        'exact_body_groups': exact_groups,
        'shape_candidate_groups': shape_groups,
        'entries': rows,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('--source', type=Path, default=BASE / 'Sable_combined_v2.luau')
    parser.add_argument('--stats', action='store_true', help='show counts only')
    args = parser.parse_args()
    with args.source.open('rb') as raw:
        data = raw.read(MAX_INPUT + 1)
    if len(data) > MAX_INPUT:
        parser.error('source exceeds inventory byte limit')
    result = inventory(data.decode('utf-8-sig'))
    print(json.dumps(result['counts'] if args.stats else result, indent=2))


if __name__ == '__main__':
    main()
