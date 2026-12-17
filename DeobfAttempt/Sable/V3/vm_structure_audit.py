"""Audit the topology recorded in V2 graph.json without resolving any jump."""
from __future__ import annotations

import argparse
from collections import Counter, defaultdict, deque
import json
from pathlib import Path
import zipfile


BASE = Path(__file__).resolve().parents[1]
EDGE_MEMBER = 'graph.json'


def audit(prototypes: dict, selected: int) -> dict:
    absent_hits = []
    issues_totals = Counter()
    selected_details = None
    for vm_id, vm in prototypes.items():
        nodes = {}
        for row in vm['code']:
            key = tuple(row[:2])
            if key in nodes:
                raise ValueError(f'VM[{vm_id}]: duplicate graph node')
            nodes[key] = {tuple(target) for target in row[6]}
        known = set(nodes)
        flags = defaultdict(set)
        for row in vm['issues']:
            key, label = tuple(row[:2]), row[2]
            if label in flags[key]:
                raise ValueError(f'VM[{vm_id}]: duplicate issue label for one node')
            flags[key].add(label)
            issues_totals[label] += 1
        bounds = {}
        for mode, pos in known:
            low, high = bounds.get(mode, (pos, pos))
            bounds[mode] = min(low, pos), max(high, pos)
        incoming = Counter(target for successors in nodes.values() for target in successors)
        oob_keys = {key for key, labels in flags.items() if 'oob' in labels}
        for target in sorted(incoming.keys() - known):
            mode, pos = target
            envelope = bounds.get(mode)
            if envelope is None:
                placement = 'mode_not_observed'
            elif envelope[0] <= pos <= envelope[1]:
                placement = 'inside_observed_envelope'
            else:
                placement = 'outside_observed_envelope'
            absent_hits.append({
                'vm': int(vm_id),
                'recorded_oob': target in oob_keys,
                'placement': placement,
                'incoming_count': incoming[target],
            })
        if int(vm_id) != selected:
            continue
        reachable = set()
        entry_candidates = [key for key in known if key[1] == vm['entry']]
        entry_unique = len(entry_candidates) == 1
        queue = deque(entry_candidates if entry_unique else ())
        while queue:
            node = queue.popleft()
            if node not in known or node in reachable:
                continue
            reachable.add(node)
            queue.extend(nodes[node] - reachable)
        indirect = {key for key, labels in flags.items() if 'indirect' in labels}
        selected_details = {
            'vm': selected,
            'entry_unique_in_archive': entry_unique,
            'indirect_records': len(indirect),
            'indirect_present_in_archive': len(indirect & known),
            'indirect_reachable_in_recorded_graph': (
                len(indirect & reachable) if entry_unique else None
            ),
            'indirect_with_recorded_successors': sum(bool(nodes.get(key)) for key in indirect),
            'indirect_incoming_count_histogram': dict(sorted(Counter(
                incoming[key] for key in indirect
            ).items())),
        }
    if selected_details is None:
        raise ValueError(f'VM[{selected}] missing from archive')
    return {
        'scope': 'Archived topology only. An observed envelope is not a valid address range.',
        'issue_totals': dict(sorted(issues_totals.items())),
        'focus': selected_details,
        'absent_targets': sorted(absent_hits, key=lambda x: (
            x['vm'], x['placement'], x['recorded_oob'], x['incoming_count']
        )),
    }


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--archive', type=Path, default=BASE / 'Sable_v2.zip')
    parser.add_argument('--vm', type=int, default=156)
    args = parser.parse_args()
    with zipfile.ZipFile(args.archive) as archive:
        entries = [info for info in archive.infolist() if info.filename == EDGE_MEMBER]
        if len(entries) != 1 or entries[0].file_size > 32 * 1024 * 1024:
            raise ValueError('expected one reasonably sized graph.json')
        data = json.loads(archive.read(entries[0]))
    print(json.dumps(audit(data, args.vm), indent=2))


if __name__ == '__main__':
    main()
