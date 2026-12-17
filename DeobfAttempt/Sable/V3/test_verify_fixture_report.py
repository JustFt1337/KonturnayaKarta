import hashlib
import json
import unittest

from luau_ast_fixture_pack import FIXTURES, LUAU_SOURCE_PIN
from verify_fixture_report import MAX_REPORT_BYTES, verify_report


SHA = 'a' * 64


def verify(rows, all_passed=True):
    return verify_report(json.dumps({
        'executable_sha256': SHA, 'upstream_source_reference': LUAU_SOURCE_PIN,
        'fixtures': rows, 'all_passed': all_passed,
    }).encode(), SHA)


def case_row(ident):
    source, code, result, _ = next(case[1:] for case in FIXTURES if case[0] == ident)
    return dict(fixture=ident, source_sha256=hashlib.sha256(source).hexdigest(),
                stdout_sha256=SHA, stderr_sha256=SHA, producer_exit=code,
                strict_result=result, observations=None, passed=True)


class VerifyReportTests(unittest.TestCase):
    def test_partial_report_is_not_complete_even_with_true_header(self):
        outcome = verify([case_row('syntax-error')])
        self.assertEqual((outcome['status'], outcome['coverage']), ('partial', 'partial'))
        self.assertEqual(outcome['reported'], 1)
        self.assertEqual(len(outcome['missing']), 5)
        self.assertEqual(outcome['stream_hashes'], 'format_checked_not_verified')

    def test_failed_partial_separately_reports_both(self):
        row = dict(case_row('syntax-error'), producer_exit=2, passed=False)
        outcome = verify([row], all_passed=False)
        self.assertEqual(outcome['status'], 'failed')
        self.assertEqual(outcome['coverage'], 'partial')
        self.assertEqual(outcome['failed'], ['syntax-error'])

    def test_invalid_claims_and_duplicates_fail_closed(self):
        row = case_row('syntax-error')
        for change in (dict(source_sha256=SHA), dict(producer_exit=True), dict(passed=False),
                       dict(observations=[]), dict(strict_result='accepted')):
            with self.subTest(change=change), self.assertRaises(ValueError):
                verify([{**row, **change}])
        with self.assertRaisesRegex(ValueError, 'duplicate'):
            verify([row, row])

    def test_identifier_observation_spans_resolve_to_fixture_bytes(self):
        row = case_row('not-executed')
        row['observations'] = [
            dict(kind='global', name='error', span=[0, 0, 0, 5], in_type_syntax=False),
        ]
        self.assertEqual(verify([row])['status'], 'partial')
        row['observations'][0]['span'] = [0, 1, 0, 6]
        with self.assertRaisesRegex(ValueError, 'does not match'):
            verify([row])

    def test_raw_json_bounds_and_duplicates(self):
        for raw in (b'x' * (MAX_REPORT_BYTES + 1), b'{"a":1,"a":2}', b'{"n":NaN}'):
            with self.assertRaises(ValueError):
                verify_report(raw, SHA)

    def test_expectations_include_context_and_exact_use_span(self):
        row = case_row('not-executed')
        row['observations'] = [
            dict(kind='global', name='error', span=[0, 0, 0, 5], in_type_syntax=True),
        ]
        with self.assertRaisesRegex(ValueError, 'pass flag'):
            verify([row])

        row = case_row('shadow')
        expected = next(case[4] for case in FIXTURES if case[0] == 'shadow')
        row['observations'] = [dict(kind=kind, name=name, span=list(use),
                                    declaration_span=None if decl is None else list(decl),
                                    in_type_syntax=in_type)
                               for kind, name, use, decl, in_type in expected]
        self.assertEqual(verify([row])['status'], 'partial')
        row['observations'][4]['span'] = row['observations'][4]['declaration_span']
        with self.assertRaisesRegex(ValueError, 'pass flag'):
            verify([row])
