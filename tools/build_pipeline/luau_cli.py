"""Local, compile-only gates. Neither CLI path executes the supplied program."""
from __future__ import annotations

import json
from pathlib import Path
import shutil
import subprocess
import tempfile


def _program(name: str) -> str:
    path = shutil.which(name)
    if not path:
        raise ValueError(f"{Path(name).name} unavailable. Install the Luau CLI distribution.")
    return str(Path(path).resolve())


def _run(program: str, flags: list[str], source: str, *, capture=False) -> bytes:
    # Do not echo diagnostics or retain failed inputs. Even a single source
    # line in an error message could disclose the compile-time key.
    with tempfile.TemporaryDirectory(prefix="karta-luau-") as directory:
        path = Path(directory) / "check.luau"
        path.write_bytes(source.encode("utf-8"))
        try:
            proc = subprocess.run(
                [program, *flags, str(path)], cwd=directory, timeout=120,
                stdin=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                stdout=subprocess.PIPE if capture else subprocess.DEVNULL,
            )
        except (OSError, subprocess.TimeoutExpired):
            raise ValueError("Luau CLI failed to start or timed out") from None
        if proc.returncode:
            raise ValueError(f"{Path(program).name} rejected the input (exit {proc.returncode})")
        return proc.stdout or b""


def parse_source(source: str, ast_cli: str | None = None) -> dict:
    """Use Luau's parser and lexical binding locations, not name matching."""
    data = _run(_program(ast_cli or "luau-ast"), [], source, capture=True)
    try:
        # CLI string values represent Luau bytes, including escaped non-UTF8
        # bytes. They do not determine the offsets into the original file.
        doc = json.loads(data.decode("utf-8", "surrogateescape"), strict=False)
        root = doc["root"]
        if doc.get("errors") or root["type"] != "AstStatBlock":
            raise ValueError
        return root
    except (ValueError, KeyError, TypeError, RecursionError):
        raise ValueError("Invalid Luau AST. Check syntax and luau-ast version.") from None


def compile_source(source: str, compiler: str | None = None) -> None:
    program = _program(compiler or ("luau-compile" if shutil.which("luau-compile") else "luau"))
    if Path(program).stem.lower() != "luau":
        _run(program, ["--null"], source)
        return
    # The luau REPL would run a file passed directly. Feed the original as
    # data in an unambiguous long string, then discard the compiled function.
    eq = "="
    while "]" + eq + "]" in source:
        eq += "="
    wrapper = "local ok = loadstring([" + eq + "[\n" + source + "\n]" + eq + "])\nassert(ok)\n"
    _run(program, [], wrapper)
