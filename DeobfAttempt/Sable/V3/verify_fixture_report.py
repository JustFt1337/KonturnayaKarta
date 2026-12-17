"""Check a synthetic fixture report for consistency, not authenticity."""
import argparse
import hashlib
import json
import re
import sys

from luau_ast_fixture_pack import FIXTURES, LUAU_SOURCE_PIN
from luau_ast_observations import NAME, finite_number, strict_object

MAX_REPORT_BYTES = 256 << 10
SHA = re.compile(r'[0-9a-f]{64}')
CASES = {case[0]: case[1:] for case in FIXTURES}
VERDICTS = {'accepted', 'producer_failed', 'unsupported_statement', 'nonfinite_number',
            'invalid_utf8', 'invalid_json', 'observer_rejected'}


def valid_sha(value):
    return isinstance(value, str) and bool(SHA.fullmatch(value))


def checked_binding_span(value, lines, name):
    if (not isinstance(value, list) or len(value) != 4
            or any(type(n) is not int or n < 0 for n in value)):
        raise ValueError('invalid identifier span')
    line, start, end_line, stop = value
    if (line != end_line or line >= len(lines) or stop > len(lines[line])
            or lines[line][start:stop] != name.encode('ascii')):
        raise ValueError('identifier span does not match fixture bytes')
    return tuple(value)


def signature(observations, source, accepted):
    if not accepted:
        if observations is not None:
            raise ValueError('rejected observation must be null')
        return None
    if not isinstance(observations, list) or len(observations) > 128:
        raise ValueError('expected bounded observation list')
    lines = source.split(b'\n')
    result = []
    for row in observations:
        if not isinstance(row, dict):
            raise ValueError('invalid observation row')
        kind, name = row.get('kind'), row.get('name')
        if (kind not in ('local', 'global', 'declaration') or not isinstance(name, str)
                or not NAME.fullmatch(name) or type(row.get('in_type_syntax')) is not bool):
            raise ValueError('invalid lexical observation')
        use = checked_binding_span(row.get('span'), lines, name)
        decl = checked_binding_span(row.get('declaration_span'), lines, name) if kind == 'local' else None
        result.append((kind, name, use, decl, row['in_type_syntax']))
    return tuple(result)


def verify_report(raw: bytes, trusted_sha: str) -> dict:
    if not valid_sha(trusted_sha):
        raise ValueError('expected a separately trusted lowercase executable SHA-256')
    if not isinstance(raw, bytes) or len(raw) > MAX_REPORT_BYTES:
        raise ValueError('expected a bounded UTF-8 report')
    try:
        doc = json.loads(raw.decode('utf-8'), object_pairs_hook=strict_object,
                         parse_constant=finite_number, parse_float=finite_number)
    except RecursionError as exc:
        raise ValueError('report exceeds JSON nesting limit') from exc
    if (not isinstance(doc, dict) or doc.get('executable_sha256') != trusted_sha
            or doc.get('upstream_source_reference') != LUAU_SOURCE_PIN):
        raise ValueError('report pin mismatch')
    fixtures, header_passed = doc.get('fixtures'), doc.get('all_passed')
    if not isinstance(fixtures, list) or len(fixtures) > len(CASES) or type(header_passed) is not bool:
        raise ValueError('invalid fixture report header')

    seen, failed = set(), []
    for row in fixtures:
        if not isinstance(row, dict) or not isinstance(case := row.get('fixture'), str):
            raise ValueError('invalid fixture row')
        if case in seen or case not in CASES:
            raise ValueError('unknown or duplicate fixture')
        seen.add(case)
        source, expected_exit, expected_result, expected_names = CASES[case]
        if (row.get('source_sha256') != hashlib.sha256(source).hexdigest()
                or not all(valid_sha(row.get(key)) for key in ('stdout_sha256', 'stderr_sha256'))):
            raise ValueError(f'{case}: source hash mismatch or malformed stream hashes')
        code, result = row.get('producer_exit'), row.get('strict_result')
        if (type(code) is not int or not isinstance(result, str) or result not in VERDICTS
                or (code != 0) != (result == 'producer_failed') or 'observations' not in row):
            raise ValueError(f'{case}: inconsistent producer and observer results')
        names = signature(row['observations'], source, result == 'accepted')
        passed = code == expected_exit and result == expected_result and names == expected_names
        if row.get('passed') is not passed:
            raise ValueError(f'{case}: reported pass flag disagrees with evidence')
        if not passed:
            failed.append(case)

    missing = sorted(CASES.keys() - seen)
    if (failed and header_passed) or (not missing and header_passed != (not failed)):
        raise ValueError('aggregate pass flag disagrees with rows')
    return dict(status='failed' if failed else ('partial' if missing else 'passed'),
                coverage='partial' if missing else 'complete', reported=len(seen),
                expected=len(CASES), missing=missing, failed=sorted(failed),
                evidence='synthetic_report_consistency', upstream_runtime='not_tested',
                stream_hashes='format_checked_not_verified')


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('--sha256', required=True, help='independently trusted binary SHA-256')
    args = parser.parse_args()
    try:
        report = verify_report(sys.stdin.buffer.read(MAX_REPORT_BYTES + 1), args.sha256)
    except ValueError as exc:
        report = {'status': 'invalid', 'error': str(exc)}
    print(json.dumps(report, indent=2))
    return {'passed': 0, 'failed': 1, 'invalid': 2, 'partial': 3}[report['status']]


if __name__ == '__main__':
    raise SystemExit(main())
