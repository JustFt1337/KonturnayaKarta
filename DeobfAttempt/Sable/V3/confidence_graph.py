"""Add provenance tiers to the V3 evidence graph without inferring execution."""
import argparse
import hashlib
import json
from pathlib import Path
import sys

from evidence_graph import graph

TIERS = {
    'lexical_reference': 'lexical_hint',
    'upstream_capture_record': 'archived_candidate',
    'reviewed_generic_contract': 'reviewed_static',
}
TIER_MEANINGS = {
    'lexical_hint': 'A lexical mention; not resolved to a symbol or call.',
    'archived_candidate': 'An upstream archived candidate; not an observed link.',
    'reviewed_static': 'Complementary contracts or matching bodies in pinned source; '
                       'not evidence of shared runtime state or a call.',
}
PINNED_COMMIT = '3473bf0103acc41424b07974d4787ed5f585600b'
PINNED_SOURCE_PATH = 'DeobfAttempt/Sable/Sable_combined_v2.luau'
PINNED_SHA256 = '8d402898096349600b5148c0a25ee1bdd22de664bdd0bccf4917c72628cd30da'
REVIEWED = (
    ('min_heap', 'complementary_operations', ((5093, 3385, 3403), (11776, 7736, 7768))),
    ('ordered_unique_list', 'complementary_operations', ((10684, 6957, 6967), (11153, 7200, 7207))),
    ('ordered_unique_list', 'complementary_operations', ((10684, 6957, 6967), (12223, 8027, 8036))),
    ('ordered_unique_list', 'matching_body', ((10684, 6957, 6967), (13330, 8730, 8740))),
)


def reviewed_edges(catalog, source):
    digest = hashlib.sha256(source).hexdigest()
    if digest != PINNED_SHA256:
        raise ValueError('reviewed links require the byte-exact pinned V2 source')
    index = {entry['id']: entry for entry in catalog['factory_index']['entries']}
    for family, relationship, members in REVIEWED:
        for ident, start, end in members:
            entry = index.get(ident)
            if not entry or (entry.get('first_line'), entry.get('last_line')) != (start, end):
                raise ValueError(f'catalog line range disagrees with review for Factory:{ident}')
        yield {
            'source': f'Factory:{members[0][0]}',
            'target': f'Factory:{members[1][0]}',
            'evidence': 'reviewed_generic_contract',
            'family': family,
            'relationship': relationship,
            'directed': False,
            'review_basis': {
                'commit': PINNED_COMMIT,
                'path': PINNED_SOURCE_PATH,
                'sha256': digest,
                'ranges': {f'Factory:{n}': [start, end] for n, start, end in members},
            },
        }


def add_confidence(edge):
    tier = TIERS.get(edge.get('evidence'))
    if tier is None:
        raise ValueError('unsupported graph evidence')
    if 'confidence_tier' in edge and edge['confidence_tier'] != tier:
        raise ValueError('confidence tier conflicts with evidence')
    return {**edge, 'confidence_tier': tier}


def confidence_graph(catalog, reviewed_source=None):
    base = graph(catalog)
    edges = list(base['edges'])
    if reviewed_source is not None:
        edges.extend(reviewed_edges(catalog, reviewed_source))
    return {
        'scope': 'static_provenance_only',
        'tiers': TIER_MEANINGS,
        'nodes': base['nodes'],
        'edges': [add_confidence(edge) for edge in sorted(
            edges, key=lambda e: (e['source'], e['target'], e['evidence'],
                                  e.get('descriptor_count', 0), e.get('family', ''),
                                  e.get('relationship', '')))],
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--reviewed-source', type=Path,
                        help='opt in to known generic pairings using byte-exact V2 Luau')
    args = parser.parse_args()
    source = None if args.reviewed_source is None else args.reviewed_source.read_bytes()
    print(json.dumps(confidence_graph(json.load(sys.stdin), source), indent=2))


if __name__ == '__main__':
    main()
