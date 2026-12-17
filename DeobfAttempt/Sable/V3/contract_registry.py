"""Validate provenance and non-duplicated static Factory contract entries."""
from __future__ import annotations

import argparse
from collections import Counter
import hashlib
import json
import re
from pathlib import Path

from sable_catalog import BASE, build_catalog


PIN = {
    'commit': '3473bf0103acc41424b07974d4787ed5f585600b',
    'path': 'DeobfAttempt/Sable/Sable_combined_v2.luau',
    'sha256': '8d402898096349600b5148c0a25ee1bdd22de664bdd0bccf4917c72628cd30da',
    'range_convention': '1-based-inclusive',
}
TIERS = {'reviewed_static', 'opaque_negative_control'}


def load_registry(raw: str) -> dict:
    def strict_object(pairs):
        obj = dict(pairs)
        if len(obj) != len(pairs):
            raise ValueError('duplicate registry JSON key')
        return obj

    def reject_constant(value):
        raise ValueError(f'nonfinite registry JSON constant: {value}')

    return json.loads(raw, object_pairs_hook=strict_object, parse_constant=reject_constant)


def validate_registry(manifest: dict, raw: bytes) -> dict[str, int]:
    if (not isinstance(manifest, dict) or type(manifest.get('schema_version')) is not int
            or manifest['schema_version'] != 1 or manifest.get('source') != PIN):
        raise ValueError('unsupported schema or source pin')
    if hashlib.sha256(raw).hexdigest() != PIN['sha256']:
        raise ValueError('source digest mismatch')
    rows = manifest.get('entries')
    if not isinstance(rows, list) or not all(isinstance(row, dict) for row in rows):
        raise ValueError('registry entries must be objects in a list')
    factories = {r['id']: (r['first_line'], r['last_line'])
                 for r in build_catalog(raw.decode('utf-8-sig')) if r['alias'] is None}
    counts = Counter()
    seen = set()
    for entry in rows:
        i, span = entry['id'], entry['range']
        if type(i) is not int or i not in factories:
            raise ValueError(f'not a Factory definition: {i!r}')
        if i in seen:
            raise ValueError(f'duplicate Factory ID: {i}')
        seen.add(i)
        if (type(span) is not list or len(span) != 2 or any(type(n) is not int for n in span)
                or tuple(span) != factories[i]):
            raise ValueError(f'range mismatch for Factory {i}')
        evidence = entry['evidence']
        if evidence not in TIERS:
            raise ValueError(f'unsupported evidence for Factory {i}')
        if entry['upstream_runtime'] != 'not_tested':
            raise ValueError(f'upstream runtime not tested for Factory {i}')
        if entry['independent_fixture'] not in ('not_attributed', 'passed'):
            raise ValueError(f'unsupported fixture status for Factory {i}')
        report = entry['first_report']
        if not isinstance(report, str) or not report:
            raise ValueError(f'missing report for Factory {i}')
        counts[evidence] += 1
    return dict(counts)


_ID_GROUP = re.compile(r'\d+(?:\s*/\s*\d+)*')
_ID_ONLY = re.compile(r'\x60?Factory\[(\d+)\]\x60?')
_SPANS = re.compile(r'\d+\s*[–-]\s*\d+(?:\s*/\s*\d+\s*[–-]\s*\d+)*')
_FENCE = re.compile(r'^ {0,3}(\x60{3,}|~{3,})(.*)$')
README_ID_ONLY = {0, 6327, 14679}
_INLINE = re.compile(r'\*\*(\d+)\*\*,\s*(?:строки\s+)?(\d+)\s*[–-]\s*(\d+)\b')


def documented_rows(report: str) -> dict[int, tuple[int, int] | None]:
    """Recognize only the three table formats used by the V3 contract reports."""
    result = {}

    def add(ident, span):
        if ident in result:
            raise ValueError(f'duplicate documented Factory {ident}')
        result[ident] = span

    fence = None
    for line in report.splitlines():
        mark = _FENCE.match(line)
        if mark:
            marker, tail = mark.groups()
            if fence is None:
                fence = marker
            elif marker[0] == fence[0] and len(marker) >= len(fence) and not tail.strip():
                fence = None
            continue
        if fence is not None or not line.startswith('|'):
            continue
        cells = [f.strip() for f in line.split('|')[1:]]
        if len(cells) < 2:
            continue
        ids, spans = cells[:2]
        compact = _ID_ONLY.fullmatch(ids)
        if compact:
            span = (tuple(map(int, re.findall(r'\d+', spans)))
                    if _SPANS.fullmatch(spans) and '/' not in spans else None)
            add(int(compact[1]), span)
        elif _ID_GROUP.fullmatch(ids) and _SPANS.fullmatch(spans):
            numbers = list(map(int, re.findall(r'\d+', ids)))
            bounds = list(map(int, re.findall(r'\d+', spans)))
            if len(bounds) != 2 * len(numbers):
                raise ValueError('documented Factory group and range counts disagree')
            for pos, ident in enumerate(numbers):
                add(ident, (bounds[2 * pos], bounds[2 * pos + 1]))
        else:
            for cell in cells[1:]:
                for item, lo, hi in _INLINE.findall(cell):
                    add(int(item), (int(lo), int(hi)))
    return result


def verify_report_rows(manifest: dict, directory: Path) -> None:
    expected = {}
    for entry in manifest['entries']:
        name = entry['first_report']
        if not isinstance(name, str) or Path(name).name != name or not name.endswith('.md'):
            raise ValueError('expected a local Markdown report name')
        expected.setdefault(name, {})[entry['id']] = tuple(entry['range'])
    for name, ids in expected.items():
        path = directory / name
        if not path.is_file():
            raise ValueError(f'missing report {name}')
        observed = documented_rows(path.read_text(encoding='utf-8'))
        if observed.keys() != ids.keys():
            missing = sorted(ids.keys() - observed.keys())
            extra = sorted(observed.keys() - ids.keys())
            raise ValueError(f'{name}: report IDs disagree (missing {missing}, extra {extra})')
        for ident, span in observed.items():
            if span is None and (name != 'README.md' or ident not in README_ID_ONLY):
                raise ValueError(f'{name}: report range required for Factory {ident}')
            if span is not None and span != ids[ident]:
                raise ValueError(f'{name}: report range disagrees for Factory {ident}')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--registry', type=Path,
                        default=Path(__file__).with_name('contract_registry.json'))
    parser.add_argument('--source', type=Path, default=BASE / 'Sable_combined_v2.luau')
    args = parser.parse_args()
    manifest = load_registry(args.registry.read_text(encoding='utf-8'))
    counts = validate_registry(manifest, args.source.read_bytes())
    verify_report_rows(manifest, args.registry.parent)
    print(json.dumps(counts, indent=2))


if __name__ == '__main__':
    main()
