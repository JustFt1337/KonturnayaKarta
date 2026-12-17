"""Convert a full V3 catalog to a deterministic evidence graph, not a call graph."""
import json
import sys


def number(value):
    if type(value) is not int or value < 0:
        raise ValueError(f'expected a nonnegative integer, got {value!r}')
    return value


def graph(catalog):
    try:
        entries = catalog['factory_index']['entries']
        rows = catalog['vm_summary_v2']['rows']
        links = catalog['archive_audit_v2']['links']
    except KeyError as exc:
        raise ValueError('full catalog required; omit --stats') from exc

    vm = {number(row['id']) for row in rows}
    factories = {number(e['id']) for e in entries}
    if len(vm) != len(rows) or len(factories) != len(entries):
        raise ValueError('duplicate declaration in one namespace')
    declared = {f'VM:{n}' for n in vm} | {f'Factory:{n}' for n in factories}
    nodes = declared.copy()
    edges = []
    for e in entries:
        for ref in e['lexical_references']:
            ns = ref['namespace']
            if ns not in ('Factory', 'VM', 'K'):
                raise ValueError('unknown lexical namespace')
            target = f"{ns}:{number(ref['id'])}"
            nodes.add(target)
            edges.append(dict(source=f"Factory:{e['id']}", target=target,
                              evidence='lexical_reference'))
    for link in links:
        parent, ident = number(link['parent_vm']), number(link['target_id'])
        if parent not in vm or link['evidence'] != 'upstream_capture_record':
            raise ValueError('invalid capture parent or evidence')
        kind = 'vm' if ident in vm else 'upstream_non_vm'
        if link['target_kind'] != kind:
            raise ValueError('capture target conflicts with VM inventory')
        ns = 'VM' if kind == 'vm' else 'UpstreamNonVM'
        target = f'{ns}:{ident}'
        nodes.add(target)
        # Accept the first draft's field name, but a range is still one descriptor.
        count = number(link.get('descriptor_count', link.get('slot_count')))
        if 'descriptor_count' in link and 'slot_count' in link:
            if count != number(link['slot_count']):
                raise ValueError('conflicting descriptor counts')
        edges.append(dict(source=f'VM:{parent}', target=target,
                          evidence=link['evidence'], descriptor_count=count))
    return {
        'nodes': [{'id': node, 'declared_in_index': node in declared}
                  for node in sorted(nodes)],
        'edges': sorted(edges, key=lambda e: (e['source'], e['target'], e['evidence'],
                                             e.get('descriptor_count', 0))),
    }


if __name__ == '__main__':
    print(json.dumps(graph(json.load(sys.stdin)), indent=2))
