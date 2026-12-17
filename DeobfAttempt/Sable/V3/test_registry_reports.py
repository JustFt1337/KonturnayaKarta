import tempfile
import unittest
from pathlib import Path

from contract_registry import documented_rows, verify_report_rows


class ReportRegistryTests(unittest.TestCase):
    def test_only_documented_table_formats_are_read(self):
        report = (
            'Ignore Factory[100], 1–9 in arbitrary prose.\n'
            '| 8 / 30 | 311–317 / 442–446 | a |\n'
            '| \x60Factory[0]\x60 | name | a |\n'
            '| label | **87**, строки 627–633: a. **85**, 620–624: b. |\n'
        )
        self.assertEqual(documented_rows(report), {
            8: (311, 317), 30: (442, 446), 0: None, 87: (627, 633), 85: (620, 624),
        })

    def test_substituted_report_and_wrong_range_are_rejected(self):
        manifest = {'entries': [{'id': 8, 'range': [311, 317], 'first_report': 'a.md'}]}
        with tempfile.TemporaryDirectory() as work:
            folder = Path(work)
            report = folder / 'a.md'
            report.write_text('| 8 | 311–317 | a |\n', encoding='utf-8')
            verify_report_rows(manifest, folder)
            report.write_text('# Neighbor report\n', encoding='utf-8')
            with self.assertRaisesRegex(ValueError, 'missing \\[8\\]'):
                verify_report_rows(manifest, folder)
            report.write_text('| 8 | 311–318 | a |\n', encoding='utf-8')
            with self.assertRaisesRegex(ValueError, 'range disagrees'):
                verify_report_rows(manifest, folder)

    def test_duplicate_and_unpaired_ranges_rejected(self):
        with self.assertRaisesRegex(ValueError, 'duplicate'):
            documented_rows('| 8 | 311–317 | a |\n| 8 | 311–317 | b |\n')
        with self.assertRaisesRegex(ValueError, 'counts disagree'):
            documented_rows('| 8 / 30 | 311–317 | a |\n')
