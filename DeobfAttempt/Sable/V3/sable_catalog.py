#!/usr/bin/env python3
"""Read the preserved Sable V2 artifacts as text; never execute Luau."""
from __future__ import annotations

import argparse
from collections import Counter
import csv
import json
import re
import sys
import zipfile
from dataclasses import asdict
from pathlib import Path

BASE = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(BASE))
from sable_index import HEADER, index_source  # noqa: E402

LINE = re.compile(r'[^\r\n]*')
LONG_OPEN = re.compile(r'\[(=*)\[')
TOKEN = re.compile(r'(?<![\w.:])(?P<space>Factory|VM|K)\s*\[\s*(?P<id>[0-9]+)\s*\]')
TICK = chr(96)


def mask_luau(source: str) -> tuple[str, set[int]]:
    """Preserve positions; remove comments and hide literal contents.

    Interpolated strings are opaque, including their expressions. Return their
    zero-based opening offsets so callers can flag incomplete evidence.
    """
    out = list(source)
    opaque: set[int] = set()
    n = len(source)

    def long_end(i: int) -> int | None:
        opened = LONG_OPEN.match(source, i)
        if opened is None:
            return None
        close = ']' + opened[1] + ']'
        j = source.find(close, opened.end())
        if j < 0:
            raise ValueError(f'unclosed long bracket at offset {i}')
        return j + len(close)

    def comment_end(i: int) -> int:
        j = long_end(i + 2)
        if j is not None:
            return j
        return LINE.match(source, i).end()

    def quoted_end(i: int) -> int:
        quote = source[i]
        j = i + 1
        while j < n:
            c = source[j]
            if c == '\\':
                j += 2
            elif c == quote:
                return j + 1
            else:
                j += 1
        raise ValueError(f'unclosed literal at offset {i}')

    def interpolation_end(i: int) -> int:
        j = i + 1
        while j < n:
            c = source[j]
            if c == '\\':
                if source.startswith('\\u{', j):
                    close = source.find('}', j + 3)
                    if close < 0:
                        raise ValueError(f'unclosed Unicode escape at offset {j}')
                    j = close + 1
                else:
                    j += 2
            elif c == TICK:
                return j + 1
            elif c == '{':
                j = expression_end(j + 1)
            else:
                j += 1
        raise ValueError(f'unclosed interpolated literal at offset {i}')

    def expression_end(j: int) -> int:
        depth = 1
        while j < n:
            c = source[j]
            if source.startswith('--', j):
                j = comment_end(j)
                continue
            if c in ('"', "'"):
                j = quoted_end(j)
                continue
            if c == TICK:
                j = interpolation_end(j)
                continue
            if c == '[':
                end = long_end(j)
                if end is not None:
                    j = end
                    continue
            if c == '{':
                depth += 1
            elif c == '}':
                depth -= 1
                if depth == 0:
                    return j + 1
            j += 1
        raise ValueError('unclosed interpolation expression')

    def replace(i: int, j: int, *, literal: bool) -> None:
        for k in range(i, j):
            if source[k] not in '\r\n':
                out[k] = '@' if literal else ' '

    i = 0
    while i < n:
        c = source[i]
        if source.startswith('--', i):
            j = comment_end(i)
            replace(i, j, literal=False)
        elif c in ('"', "'"):
            j = quoted_end(i)
            replace(i, j, literal=True)
        elif c == TICK:
            opaque.add(i)
            j = interpolation_end(i)
            replace(i, j, literal=True)
        elif c == '[':
            j = long_end(i)
            if j is None:
                i += 1
                continue
            replace(i, j, literal=True)
        else:
            i += 1
            continue
        i = j
    return ''.join(out), opaque


def build_catalog(source: str) -> list[dict]:
    masked, opaque = mask_luau(source)
    # Trim spaces from masked trailing comments without altering line numbers.
    lines = masked.splitlines()
    raw = source.splitlines()
    opaque_lines = {source.count('\n', 0, i) + 1 for i in opaque}
    result = []
    for entry in index_source('\n'.join(line.rstrip() for line in lines)):
        data = asdict(entry)
        previous = raw[entry.first_line - 2] if entry.first_line > 1 else ''
        header = HEADER.fullmatch(previous)
        if header is not None and int(header[1]) == entry.id:
            data['label'] = header[2]
        # Skip the declaration itself so it is not misfiled as a self-reference.
        body = '\n'.join(lines[entry.first_line:entry.last_line])
        refs = {(m['space'], int(m['id'])) for m in TOKEN.finditer(body)}
        data['lexical_references'] = [
            {'namespace': space, 'id': ident} for space, ident in sorted(refs)
        ]
        data['has_opaque_interpolation'] = any(
            entry.first_line <= line <= entry.last_line for line in opaque_lines
        )
        result.append(data)
    return result


def vm_summary(path: Path) -> dict:
    with path.open(encoding='utf-8-sig', newline='') as stream:
        read = csv.DictReader(stream, delimiter='\t')
        fields = ['id', 'positions', 'issues', 'rewrites']
        if read.fieldnames != fields:
            raise ValueError(f'unexpected summary columns: {read.fieldnames}')
        rows = []
        seen = set()
        for row in read:
            if None in row or any(row[k] is None for k in fields):
                raise ValueError(f'invalid summary row {read.line_num}')
            item = {key: int(row[key]) for key in fields}
            if min(item.values()) < 0 or item['id'] in seen:
                raise ValueError(f'invalid summary row {read.line_num}')
            seen.add(item['id'])
            rows.append(item)
    return {
        'prototypes': len(rows),
        'totals': {key: sum(item[key] for item in rows) for key in fields[1:]},
        'rows': sorted(rows, key=lambda x: (-x['issues'], x['id'])),
    }


def archive_audit(path: Path, summary: dict) -> dict:
    """Audit the saved V2 graph; do not infer missing jumps or execute bytecode."""
    with zipfile.ZipFile(path) as archive:
        def read(name: str) -> dict:
            entries = [item for item in archive.infolist() if item.filename == name]
            if len(entries) != 1 or entries[0].file_size > 32 * 1024 * 1024:
                raise ValueError(f'expected one reasonably sized {name}')
            data = json.loads(archive.read(entries[0]))
            if not isinstance(data, dict):
                raise ValueError(f'expected a JSON object in {name}')
            return data

        graph, captures = read('graph.json'), read('captures.json')

    rows = {str(r['id']): r for r in summary['rows']}
    if graph.keys() != rows.keys():
        raise ValueError('prototype IDs differ between graph and summary')
    categories: Counter[str] = Counter()
    for ident, prototype in graph.items():
        code, issues = prototype['code'], prototype['issues']
        counts = len({(row[0], row[1]) for row in code}), len(issues)
        if counts != (rows[ident]['positions'], rows[ident]['issues']):
            raise ValueError(f'graph counts disagree with summary for VM[{ident}]')
        categories.update(issue[2] for issue in issues)

    links = []
    roots = []
    for ident, entry in sorted(captures.items(), key=lambda item: int(item[0])):
        parent = entry['parent']
        if parent is None:
            if ident not in graph:
                raise ValueError(f'capture root {ident} is not in the VM graph')
            roots.append(int(ident))
        else:
            if str(parent) not in graph:
                raise ValueError(f'capture parent {parent} is not in the VM graph')
            if len(entry['triples']) % 3:
                raise ValueError(f'incomplete capture tuple for {ident}')
            links.append({
                'parent_vm': parent,
                'target_id': int(ident),
                'target_kind': 'vm' if ident in graph else 'upstream_non_vm',
                'descriptor_count': len(entry['triples']) // 3,
                'evidence': 'upstream_capture_record',
            })

    return {
        'issue_kinds': dict(sorted(categories.items())),
        'roots': roots,
        'links': links,
        'vm_ids_without_capture_record': sorted(map(int, graph.keys() - captures.keys())),
    }


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--source', type=Path, default=BASE / 'Sable_combined_v2.luau')
    parser.add_argument('--summary', type=Path, default=BASE / 'summary.tsv')
    parser.add_argument('--archive', type=Path, default=BASE / 'Sable_v2.zip')
    parser.add_argument('--stats', action='store_true', help='omit per-factory and per-VM rows')
    args = parser.parse_args()
    source = args.source.read_text(encoding='utf-8-sig')
    entries = build_catalog(source)
    vm = vm_summary(args.summary)
    audit = archive_audit(args.archive, vm)
    index = {
        'assignments': len(entries),
        'aliases': sum(e['alias'] is not None for e in entries),
        'without_parameters': sum(not e['parameters'] and e['alias'] is None for e in entries),
        'lexical_edges': sum(len(e['lexical_references']) for e in entries),
        'opaque_interpolation': sum(e['has_opaque_interpolation'] for e in entries),
    }
    if args.stats:
        del vm['rows']
        audit['capture_link_count'] = len(audit.pop('links'))
    else:
        index['entries'] = entries
    print(json.dumps({'factory_index': index, 'vm_summary_v2': vm, 'archive_audit_v2': audit}, ensure_ascii=False, indent=2))


if __name__ == '__main__':
    main()
