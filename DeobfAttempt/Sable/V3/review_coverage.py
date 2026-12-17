"""Measure static review coverage; lexical markers are not evidence of purity."""
from __future__ import annotations

import argparse
from collections import Counter
import json
from pathlib import Path

from contract_registry import BASE, load_registry, validate_registry
from sable_catalog import build_catalog


def coverage(catalog: list[dict], manifest: dict) -> dict:
    by_id = {r['id']: r['evidence'] for r in manifest['entries']}
    if len(by_id) != len(manifest['entries']):
        raise ValueError('duplicate review entry')
    summary = Counter()
    seen = set()
    for entry in catalog:
        if entry['alias'] is not None:
            continue
        i = entry['id']
        if i in seen:
            raise ValueError('duplicate Factory definition')
        seen.add(i)
        parameters = 'without_outer_parameters' if not entry['parameters'] else 'with_outer_parameters'
        markers = 'has_lexical_markers' if entry['environment_markers'] else 'no_lexical_markers'
        state = by_id.get(i, 'unreviewed')
        summary[parameters, markers, state] += 1
    if by_id.keys() - seen:
        raise ValueError('review entry lacks a matching definition')
    return {
        'scope': 'coverage of static text review, not runtime or purity',
        'total_bodies': len(seen),
        'rows': [{'parameter_group': p, 'lexical_group': m, 'review_state': s, 'count': count}
                 for (p, m, s), count in sorted(summary.items())],
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--registry', type=Path,
                        default=Path(__file__).with_name('contract_registry.json'))
    parser.add_argument('--source', type=Path, default=BASE / 'Sable_combined_v2.luau')
    a = parser.parse_args()
    manifest = load_registry(a.registry.read_text(encoding='utf-8'))
    raw = a.source.read_bytes()
    validate_registry(manifest, raw)
    print(json.dumps(coverage(build_catalog(raw.decode('utf-8-sig')), manifest), indent=2))


if __name__ == '__main__':
    main()
