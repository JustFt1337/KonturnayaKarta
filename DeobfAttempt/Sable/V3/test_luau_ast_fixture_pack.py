import errno
import hashlib
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

from luau_ast_fixture_pack import FIXTURES, run_pack


@unittest.skipUnless(sys.platform.startswith('linux'), 'native ELF fixture runner is Linux-only')
class FixturePackTests(unittest.TestCase):
    def setUp(self):
        # Only used as a readable native ELF fixture. subprocess.run is mocked.
        self.executable = Path(sys.executable)
        self.sha = hashlib.sha256(self.executable.read_bytes()).hexdigest()

    @patch('luau_ast_fixture_pack.subprocess.run')
    def test_hash_mismatch_never_spawns(self, run):
        with self.assertRaisesRegex(ValueError, 'trusted pin'):
            run_pack(self.executable, '0' * 64)
        run.assert_not_called()

    @patch('luau_ast_fixture_pack.subprocess.run')
    def test_only_bundled_sources_and_records_hashes(self, run):
        run.return_value = subprocess.CompletedProcess(['fixture'], 1, b'', b'parse failure')
        report = run_pack(self.executable, self.sha)
        self.assertEqual(report['executable_sha256'], self.sha)
        self.assertFalse(report['all_passed'])
        self.assertEqual(run.call_count, len(FIXTURES))
        for (case, source, *_), action, row in zip(FIXTURES, run.call_args_list, report['fixtures']):
            args = action.args[0]
            self.assertTrue(args[0].startswith('/proc/self/fd/'))
            self.assertEqual(args[1:], ['-'])
            self.assertEqual(action.kwargs['input'], source)
            self.assertEqual(action.kwargs['env'], {'LC_ALL': 'C'})
            self.assertEqual(row['fixture'], case)
            self.assertEqual(row['source_sha256'], hashlib.sha256(source).hexdigest())
            self.assertEqual(row['stderr_sha256'], hashlib.sha256(b'parse failure').hexdigest())
            self.assertEqual(row['passed'], case == 'syntax-error')

    @patch('luau_ast_fixture_pack.subprocess.run')
    def test_timeout_not_misreported_as_parse_failure(self, run):
        run.side_effect = subprocess.TimeoutExpired(['fixture'], timeout=5)
        with self.assertRaises(subprocess.TimeoutExpired):
            run_pack(self.executable, self.sha)

    @patch('luau_ast_fixture_pack.subprocess.run')
    def test_directory_is_rejected_without_leaking_descriptor(self, run):
        opened = []
        real_open = os.open

        def recording_open(*args, **kwargs):
            result = real_open(*args, **kwargs)
            opened.append(result)
            return result

        directory = Path(tempfile.gettempdir())
        with patch('luau_ast_fixture_pack.os.open', side_effect=recording_open):
            with self.assertRaisesRegex(ValueError, 'regular executable'):
                run_pack(directory, '0' * 64)
        run.assert_not_called()
        self.assertEqual(len(opened), 1)
        with self.assertRaises(OSError) as exc:
            os.fstat(opened[0])
        self.assertEqual(exc.exception.errno, errno.EBADF)
