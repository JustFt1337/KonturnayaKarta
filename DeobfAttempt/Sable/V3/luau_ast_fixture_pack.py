"""Run a fixed synthetic parse-only fixture pack with trusted, pinned luau-ast.

Only use separately verified native builds. Linux executes the opened file
via /proc/self/fd; this is not a sandbox for malicious executables.
"""
import argparse
from contextlib import ExitStack
import hashlib
import json
import os
from pathlib import Path
import re
import stat
import subprocess

from luau_ast_observations import extract

LUAU_SOURCE_PIN = 'd991dad59c209f02ffa3579c2451dd45cc0255bb'
FIXTURES = (
    ('shadow', b'local x = ext\nlocal function f(x)\n return function() return x end\nend\nreturn x\n',
     0, 'accepted', (
        ('declaration', 'x', (0, 6, 0, 7), None, False),
        ('global', 'ext', (0, 10, 0, 13), None, False),
        ('declaration', 'f', (1, 15, 1, 16), None, False),
        ('declaration', 'x', (1, 17, 1, 18), None, False),
        ('local', 'x', (2, 26, 2, 27), (1, 17, 1, 18), False),
        ('local', 'x', (4, 7, 4, 8), (0, 6, 0, 7), False),
     )),
    ('not-executed', b'error("a parser must not execute this")\n',
     0, 'accepted', (('global', 'error', (0, 0, 0, 5), None, False),)),
    ('syntax-error', b'local =\n', 1, 'producer_failed', None),
    ('type-function-format', b'type function T() return types.number end\n',
     0, 'unsupported_statement', None),
    ('nonfinite-json', b'return 1e999\n', 0, 'nonfinite_number', None),
    ('non-utf8-json', b'return "\\255"\n', 0, 'invalid_utf8', None),
)
EXPECTED_ERRORS = {
    'unsupported statement in AST block': 'unsupported_statement',
    'nonfinite AST JSON number': 'nonfinite_number',
}


def _digest(data):
    return hashlib.sha256(data).hexdigest()


def _observe(stdout, status):
    if status != 0:
        return 'producer_failed', None
    try:
        return 'accepted', extract(stdout, producer_status=status)
    except UnicodeDecodeError:
        return 'invalid_utf8', None
    except json.JSONDecodeError:
        return 'invalid_json', None
    except ValueError as exc:
        return EXPECTED_ERRORS.get(str(exc), 'observer_rejected'), None


def _signature(rows):
    if rows is None:
        return None
    return tuple((r['kind'], r['name'], tuple(r['span']),
                  tuple(r['declaration_span']) if r['kind'] == 'local' else None,
                  r['in_type_syntax']) for r in rows)


def run_pack(executable: Path, expected_digest: str) -> dict:
    """Parse only the built-in bytes. Does not accept any other source input."""
    if not re.fullmatch(r'[0-9a-f]{64}', expected_digest):
        raise ValueError('expected a lowercase SHA-256 digest')
    path = executable.resolve(strict=True)
    with ExitStack() as stack:
        fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
        stack.callback(os.close, fd)
        info = os.fstat(fd)
        if not stat.S_ISREG(info.st_mode) or not info.st_mode & 0o111:
            raise ValueError('expected a regular executable')
        binary = stack.enter_context(os.fdopen(fd, 'rb', closefd=False))
        if binary.read(4) != b'\x7fELF':
            raise ValueError('expected a native ELF luau-ast executable')
        binary.seek(0)
        sha = hashlib.sha256()
        for data in iter(lambda: binary.read(1 << 20), b''):
            sha.update(data)
        actual = sha.hexdigest()
        if actual != expected_digest:
            raise ValueError('executable SHA-256 does not match the trusted pin')
        exe = f'/proc/self/fd/{fd}'
        rows = []
        for fixture, source, expected_exit, expected_result, expected_names in FIXTURES:
            proc = subprocess.run([exe, '-'], input=source, capture_output=True,
                                  env={'LC_ALL': 'C'}, cwd='/', pass_fds=(fd,),
                                  timeout=5, check=False)
            result, names = _observe(proc.stdout, proc.returncode)
            passed = (proc.returncode == expected_exit and result == expected_result
                      and _signature(names) == expected_names)
            rows.append(dict(fixture=fixture, source_sha256=_digest(source),
                             stdout_sha256=_digest(proc.stdout), stderr_sha256=_digest(proc.stderr),
                             producer_exit=proc.returncode, strict_result=result,
                             observations=names, passed=passed))
    return {'upstream_source_reference': LUAU_SOURCE_PIN, 'executable_sha256': actual,
            'fixtures': rows, 'all_passed': all(row['passed'] for row in rows)}


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('executable', type=Path)
    parser.add_argument('--sha256', required=True, help='independently trusted binary SHA-256')
    args = parser.parse_args()
    report = run_pack(args.executable, args.sha256)
    print(json.dumps(report, indent=2))
    return 0 if report['all_passed'] else 1


if __name__ == '__main__':
    raise SystemExit(main())
