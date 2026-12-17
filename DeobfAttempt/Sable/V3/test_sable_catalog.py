import json
import subprocess
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path

from sable_catalog import BASE, archive_audit, build_catalog, mask_luau, vm_summary


class LexerTests(unittest.TestCase):
    def test_false_captures_and_environment_removed(self):
        src = ('Factory[1] = function(captures)\r\n'
               '    -- captures[99] and game\r\n'
               '    return "workspace", captures[1], captures[x]\r\nend')
        masked, opaque = mask_luau(src)
        self.assertEqual(len(masked), len(src))
        self.assertEqual(masked.count('\r\n'), src.count('\r\n'))
        self.assertFalse(opaque)
        row, = build_catalog(src)
        self.assertEqual(row['capture_indices'], {'captures': [1]})
        self.assertTrue(row['dynamic_capture_index'])
        self.assertEqual(row['environment_markers'], [])

    def test_long_brackets_hide_fake_declaration_and_end(self):
        src = ('-- #1  example\nFactory[1] = function(captures)\n'
               '--[==[\nFactory[99] = forward\nend\n]==]\n'
               '    local s = [=[a ]] captures[99] workspace\nend\n]=]\n'
               '    return captures[2]\nend\nFactory[2] = forward')
        row, alias = build_catalog(src)
        self.assertEqual((row['first_line'], row['last_line'], row['label']), (2, 11, 'example'))
        self.assertEqual(row['capture_indices'], {'captures': [2]})
        self.assertEqual(row['environment_markers'], [])
        self.assertEqual(alias['alias'], 'forward')

    def test_literal_does_not_glue_tokens_and_namespaces_stay_separate(self):
        src = ('Factory[3] = function(captures)\n'
               '    local s = "hello \\" world -- end"\n'
               '    return Factory[3], VM[3], K[3], K[3], captures[4]\n'
               'end')
        row, = build_catalog(src)
        self.assertEqual(row['lexical_references'],
                         [{'namespace': name, 'id': 3} for name in ('Factory', 'K', 'VM')])
        self.assertIn('@@', mask_luau(src)[0])

    def test_comments_are_trivia_between_lexical_tokens(self):
        src = 'Factory[1] = function(captures) -- decl\n    return captures --[=[comment]=] [2]\nend -- close'
        row, = build_catalog(src)
        self.assertEqual(row['capture_indices'], {'captures': [2]})

    def test_interpolation_is_deliberately_unanalysed(self):
        tick = chr(96)
        src = ('Factory[1] = function(captures)\n'
               f'    local v = {tick}game {{choose({{a = "}}"}}, {tick}{{captures[98]}}{tick})}}{tick}\n'
               '    return captures[2]\nend')
        row, = build_catalog(src)
        self.assertTrue(row['has_opaque_interpolation'])
        self.assertEqual(row['capture_indices'], {'captures': [2]})
        self.assertEqual(row['environment_markers'], [])

    def test_unclosed_literal_fails_instead_of_silently_truncating(self):
        for src in ('"--', '--[=[no close', '[==[no close', chr(96) + '{'):
            with self.subTest(src=src), self.assertRaises(ValueError):
                mask_luau(src)


class ArchiveTests(unittest.TestCase):
    def test_counts_are_checked_and_links_keep_provenance(self):
        graph = {'3': {'code': [[196, 0]], 'issues': [[196, 0, 'indirect']]}}
        captures = {'3': {'parent': None}, '5': {'parent': 3, 'triples': [1, 2, 0]}}
        summary = {'rows': [{'id': 3, 'positions': 1, 'issues': 1}]}
        with tempfile.TemporaryDirectory() as work:
            path = Path(work) / 'fixture.zip'
            with zipfile.ZipFile(path, 'w') as archive:
                archive.writestr('graph.json', json.dumps(graph))
                archive.writestr('captures.json', json.dumps(captures))
            audit = archive_audit(path, summary)
            self.assertEqual(audit['issue_kinds'], {'indirect': 1})
            self.assertEqual(audit['links'][0]['evidence'], 'upstream_capture_record')
            self.assertEqual(audit['links'][0]['target_kind'], 'upstream_non_vm')
            self.assertEqual(audit['links'][0]['descriptor_count'], 1)
            summary['rows'][0]['positions'] = 2
            with self.assertRaisesRegex(ValueError, 'graph counts disagree'):
                archive_audit(path, summary)

    def test_duplicate_summary_ids_are_rejected(self):
        with tempfile.TemporaryDirectory() as work:
            path = Path(work) / 'summary.tsv'
            path.write_text('id\tpositions\tissues\trewrites\n1\t2\t0\t0\n1\t4\t0\t0\n',
                            encoding='utf-8')
            with self.assertRaises(ValueError):
                vm_summary(path)

    def test_v2_cli(self):
        result = subprocess.run(
            [sys.executable, str(Path(__file__).with_name('sable_catalog.py')), '--stats'],
            cwd=BASE, capture_output=True, text=True, check=True,
        )
        stats = json.loads(result.stdout)
        self.assertEqual(stats['factory_index']['assignments'], 412)
        self.assertEqual(stats['factory_index']['without_parameters'], 117)
        self.assertEqual(stats['vm_summary_v2']['prototypes'], 38)
        self.assertEqual(stats['vm_summary_v2']['totals']['issues'], 28)
        self.assertEqual(stats['archive_audit_v2']['capture_link_count'], 38)


if __name__ == '__main__':
    unittest.main()
