#!/usr/bin/env python3
"""Static, format-specific navigator for Sable_combined_v2.luau; never executes Luau."""
from __future__ import annotations

import argparse
import json
import re
from dataclasses import asdict, dataclass
from pathlib import Path


DEFAULT = Path(__file__).with_name('Sable_combined_v2.luau')
FACTORY = re.compile(r'^Factory\[(\d+)\] = (?:function\(([^)]*)\)|([A-Za-z_]\w*))$')
HEADER = re.compile(r'^-- #(\d+)\s+(.*)$')
CAPTURE = re.compile(r'\b(captures|u|runtime)\s*\[\s*([^\]]+)\s*\]')
# Only an indicator, not a complete global/dependency analysis.
ENVIRONMENT = re.compile(r'\b(game|workspace|Instance|Vector[23]|CFrame|Enum|task|os|debug|buffer|bit32|_G|script)\b')


@dataclass(frozen=True)
class Entry:
    id: int
    first_line: int
    last_line: int
    label: str
    parameters: tuple[str, ...]
    alias: str | None
    capture_indices: dict[str, list[int]]
    dynamic_capture_index: bool
    environment_markers: list[str]


def index_source(source: str) -> list[Entry]:
    lines = source.splitlines()
    result = []
    seen = set()
    for i, line in enumerate(lines):
        match = FACTORY.fullmatch(line)
        if match is None:
            continue
        ident, params, alias = match.groups()
        ident = int(ident)
        if ident in seen:
            raise ValueError(f'duplicate Factory[{ident}] at line {i + 1}')
        seen.add(ident)
        # In this specific generated V2 file, the outer end is unindented.
        # Fail rather than silently swallow a neighboring definition.
        end = i
        if not alias:
            for j in range(i + 1, len(lines)):
                if lines[j] in ('end', 'end;'):
                    end = j
                    break
                if FACTORY.fullmatch(lines[j]):
                    raise ValueError(f'unclosed Factory[{ident}] at line {i + 1}')
            else:
                raise ValueError(f'unclosed Factory[{ident}] at line {i + 1}')
        parameters = tuple(part.strip() for part in (params or '').split(',') if part.strip())
        label_match = HEADER.fullmatch(lines[i-1]) if i else None
        label = label_match[2] if label_match and int(label_match[1]) == ident else ''
        code = '\n'.join(lines[i:end+1])
        hits: dict[str, set[int]] = {}
        dynamic = False
        for name, value in CAPTURE.findall(code):
            if name not in parameters:
                continue
            if value.strip().isdigit():
                hits.setdefault(name, set()).add(int(value))
            else:
                dynamic = True
        result.append(Entry(ident, i+1, end+1, label, parameters, alias,
                            {name: sorted(values) for name, values in sorted(hits.items())},
                            dynamic, sorted(set(ENVIRONMENT.findall(code)))))
    if not result:
        raise ValueError('no factories found; expected the generated Sable V2 layout')
    return result


def snippet(source: str, entry: Entry) -> str:
    return '\n'.join(source.splitlines()[entry.first_line - 1:entry.last_line])


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--source', type=Path, default=DEFAULT)
    group = parser.add_mutually_exclusive_group()
    group.add_argument('--find', metavar='TEXT', help='case-insensitive literal search in label AND body')
    group.add_argument('--show', type=int, metavar='ID', help='print original factory assignment (not a standalone module)')
    group.add_argument('--stats', action='store_true', help='print declaration counts')
    parser.add_argument('--no-params', action='store_true', help='filter out parameterized factories and aliases')
    args = parser.parse_args()
    source = args.source.read_text(encoding='utf-8-sig')
    entries = index_source(source)
    if args.stats:
        print(json.dumps({'assignments': len(entries),
                          'function_bodies': sum(e.alias is None for e in entries),
                          'aliases': sum(e.alias is not None for e in entries),
                          'no_parameters': sum(not e.parameters and e.alias is None for e in entries)}, indent=2))
        return
    if args.no_params:
        entries = [e for e in entries if not e.parameters and e.alias is None]
    if args.show is not None:
        entry = next((e for e in entries if e.id == args.show), None)
        if entry is None:
            parser.error(f'Factory[{args.show}] not found in selection')
        print(f'-- Factory[{entry.id}], source lines {entry.first_line}..{entry.last_line}; inspect dependencies before reuse')
        print(snippet(source, entry))
        return
    if args.find is not None:
        needle = args.find.casefold()
        entries = [e for e in entries if needle in (e.label+'\n'+snippet(source, e)).casefold()]
    print(json.dumps([asdict(e) for e in entries], ensure_ascii=False, indent=2))


if __name__ == '__main__':
    main()
