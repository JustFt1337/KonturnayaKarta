"""Read-only Python smoke checks for a clean V3 checkout (Python 3.10+)."""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import zipfile

BASE = Path(__file__).resolve().parents[1]
V2_COMMIT = '3473bf0103acc41424b07974d4787ed5f585600b'
V2_SHA = {
    'Sable_combined_v2.luau': '8d402898096349600b5148c0a25ee1bdd22de664bdd0bccf4917c72628cd30da',
    'Sable_strings_v2.txt': 'c47de053bb8a0b449c041e72c54733950fe55497ac581097d914105b75e56d64',
    'Sable_v2.zip': '9d73a0aedc3c4584e9e6b2bc775b8e25b2ac0f35cf0aafb56ce630647abead80',
    'summary.tsv': 'd7b12dc8c35364371dc12992d2cac9c536df1a53f1d70e1e8b3ded24539cd23a',
}
V2_FACTORY_COUNTS = {'assignments': 412, 'aliases': 2, 'without_parameters': 117}
V2_VM_TOTALS = {'positions': 21814, 'issues': 28, 'rewrites': 2329}
V2_ISSUES = {'indirect': 20, 'oob': 6, 'invalid': 2}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def verify_pins(base=BASE):
    for filename, expected in V2_SHA.items():
        sha = hashlib.sha256()
        with (base / filename).open('rb') as raw:
            for chunk in iter(lambda: raw.read(1 << 20), b''):
                sha.update(chunk)
        require(sha.hexdigest() == expected, f'V2 SHA-256 mismatch: {filename}')
    with zipfile.ZipFile(base / 'Sable_v2.zip') as archive:
        members = [member for member in archive.infolist() if member.filename == 'summary.tsv']
        require(len(members) == 1 and members[0].file_size <= (8 << 10),
                'expected one bounded archive summary.tsv')
        require(archive.read(members[0]) == (base / 'summary.tsv').read_bytes(),
                'standalone summary.tsv differs from archive')


def python_json(args, *, standard_input=None):
    # Inherited PYTHONIOENCODING can override UTF-8 even with -X utf8.
    command = [sys.executable, '-E', '-B', '-X', 'utf8', *args]
    proc = subprocess.run(command, cwd=BASE, input=standard_input, capture_output=True,
                          timeout=30, check=False)
    require(proc.returncode == 0, f'Python command failed ({proc.returncode}): {" ".join(args)}; '
            f'{proc.stderr.decode("utf-8", errors="replace").strip()[-400:]}')
    require(len(proc.stdout) <= (4 << 20), f'excessive JSON from {" ".join(args)}')
    return json.loads(proc.stdout)


def verify_coverage(factory, shape, registry, coverage):
    body_count = factory['assignments'] - factory['aliases']
    require(shape['bodies'] == coverage['total_bodies'] == body_count,
            'catalog, shape and coverage disagree on number of bodies')
    require(shape['aliases_excluded'] == factory['aliases'], 'shape alias count differs from catalog')
    grouped = Counter()
    no_outer_args = 0
    for row in coverage['rows']:
        grouped[row['review_state']] += row['count']
        if row['parameter_group'] == 'without_outer_parameters':
            no_outer_args += row['count']
    require(sum(grouped.values()) == body_count, 'coverage buckets do not total catalog bodies')
    require(no_outer_args == factory['without_parameters'], 'outer parameter counts disagree')
    unreviewed = grouped.pop('unreviewed', 0)
    require(dict(grouped) == registry and unreviewed == body_count - sum(registry.values()),
            'review coverage disagrees with registry')
    return unreviewed


def smoke():
    verify_pins()
    catalog = python_json(['V3/sable_catalog.py'])
    factories = catalog['factory_index']
    vm = catalog['vm_summary_v2']
    audit = catalog['archive_audit_v2']
    for key, value in V2_FACTORY_COUNTS.items():
        require(factories[key] == value, f'V2 reference factory count differs: {key}')
    require(vm['prototypes'] == 38 and vm['totals'] == V2_VM_TOTALS,
            'V2 archive summary differs from documented reference')
    require(audit['issue_kinds'] == V2_ISSUES and len(audit['links']) == 38,
            'V2 archived issue or link totals differ from reference')
    vm_check = python_json(['V3/vm_structure_audit.py'])
    require(vm_check['issue_totals'] == audit['issue_kinds'],
            'VM structure audit and catalog disagree on archived issue types')
    graph = python_json(['V3/evidence_graph.py'], standard_input=json.dumps(catalog).encode('utf-8'))
    kinds = Counter(row['evidence'] for row in graph['edges'])
    require(kinds['upstream_capture_record'] == len(audit['links'])
            and kinds['lexical_reference'] == factories['lexical_edges'],
            'graph and catalog disagree on edge provenance counts')
    declared = sum(row['declared_in_index'] for row in graph['nodes'])
    require(declared == factories['assignments'] + vm['prototypes'],
            'graph does not contain every declared factory and VM node')
    shape = python_json(['V3/shape_inventory.py', '--stats'])
    registry = python_json(['V3/contract_registry.py'])
    coverage = python_json(['V3/review_coverage.py'])
    unreviewed = verify_coverage(factories, shape, registry, coverage)
    verify_pins()
    return dict(status='passed', v2_reference_commit=V2_COMMIT,
                source_pins_checked=len(V2_SHA), archived_vm_prototypes=vm['prototypes'],
                archived_issues=vm['totals']['issues'], lexical_factory_bodies=shape['bodies'],
                registry_counts=registry, unreviewed_bodies=unreviewed,
                native_parser='not_invoked', upstream_runtime='not_tested')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.parse_args()
    try:
        report = smoke()
    except (OSError, ValueError, KeyError, TypeError, zipfile.BadZipFile,
            subprocess.TimeoutExpired) as exc:
        report = {'status': 'failed', 'error': str(exc)}
    print(json.dumps(report, indent=2))
    return 0 if report['status'] == 'passed' else 1


if __name__ == '__main__':
    raise SystemExit(main())
