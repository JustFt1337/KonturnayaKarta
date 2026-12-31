"""Build a local Luau release. Only --obfuscate-luraph submits a new job."""
from __future__ import annotations

import argparse
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path
import re
import secrets
import sys
import tempfile

if __package__ in (None, ""):  # Also support python tools/build_pipeline/pack_release.py
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
    __package__ = "tools.build_pipeline"

from .luau_cli import compile_source
from .luau_lexer import tokenize
from .luraph_client import LuraphClient, LuraphError
from .mangler import mangle
from .server_data import encode_server_data, extract_server_data

REPO = Path(__file__).resolve().parents[2]
MANIFEST = "build_manifest.json"
PREPARED = "prepared.luau"
DOWNLOAD = "download.luau"
SECRET = "func_key.secret.txt"
PLACEHOLDER = "__KARTA_LPH_FUNC_KEY__"
MAX_BYTES = 8 * 1024 * 1024


def _check(condition, message):
    if not condition:
        raise ValueError(message)


def _validate_key(value):
    _check(re.fullmatch(r"[a-fA-F0-9]{64}", value), "Expected a 64-digit hexadecimal function key")
    return value


def _key(value):
    if value is None:
        return secrets.token_hex(32)
    if value == "-":
        value = sys.stdin.readline(68).rstrip("\r\n")
    return _validate_key(value)


def _sha(data):
    return hashlib.sha256(data).hexdigest()


def _json(data):
    return (json.dumps(data, ensure_ascii=False, indent=2, allow_nan=False) + "\n").encode()


def _write(path, data):
    """Keep the previous recoverable state until the new bytes are durable."""
    fd, temporary = tempfile.mkstemp(dir=path.parent)
    try:
        with os.fdopen(fd, "wb") as stream:
            stream.write(data)
            stream.flush()
            os.fsync(stream.fileno())
        os.replace(temporary, path)
    finally:
        Path(temporary).unlink(missing_ok=True)


def _reserve(directory):
    directory.mkdir(mode=0o700, parents=True, exist_ok=True)
    _check(not directory.is_symlink() and not any(directory.iterdir()),
           "Use a fresh build directory or --resume a saved job")
    # Exclusive creation also serializes simultaneous builds using this path.
    with (directory / ".gitignore").open("x", encoding="ascii") as guard:
        guard.write("*\n")
    (directory / "private").mkdir(mode=0o700)


def _public(data, key=None):
    _check((not key or key.lower().encode() not in data.lower()) and PLACEHOLDER.encode() not in data,
           "Refusing to publish a function key or placeholder")
    api_key = os.getenv("LURAPH_API_KEY")
    _check(not api_key or api_key.encode() not in data, "Refusing to expose a Luraph credential")
    return data


def _save(directory, manifest, key):
    _write(directory / MANIFEST, _public(_json(manifest), key))


def _publish(directory, manifest, key, data, *, obfuscated):
    _check(data.strip() and len(data) <= MAX_BYTES, "Build is empty or exceeds 8 MiB")
    _write(directory / "final.luau", _public(data, key))
    manifest.update(state="ready", obfuscated=obfuscated, final_sha256=_sha(data), bytes=len(data))
    _save(directory, manifest, key)


def _finish(directory, manifest, key, client=None):
    """A downloaded job can be recovered offline, even if publishing failed."""
    job = manifest.get("luraph_job_id")
    _check(job, "No saved job ID. Check the Luraph dashboard before any new submission")
    cached = directory / "private" / DOWNLOAD
    _check(not cached.is_symlink(), "Invalid download path")
    if not cached.exists():
        (client or LuraphClient()).finish(job, cached)
    _publish(directory, manifest, key, cached.read_bytes(), obfuscated=True)


def _resume(directory):
    private = directory / "private"
    _check(not directory.is_symlink() and not private.is_symlink(), "Invalid build directory")
    manifest = json.loads((directory / MANIFEST).read_bytes())
    _check(isinstance(manifest, dict) and type(manifest.get("stage")) is int
           and manifest["stage"] in (1, 2), "Invalid manifest")
    key = _validate_key((private / SECRET).read_text(encoding="ascii").strip())
    prepared = (private / PREPARED).read_bytes()
    _check(manifest.get("pre_sha256") == _sha(prepared), "Prepared file does not match the saved job")
    _check(not manifest.get("key_substitutions") or key.encode() in prepared,
           "Function key does not match the prepared file")
    if manifest["stage"] == 2:
        data = (directory / "server_data.json").read_bytes()
        _check(manifest.get("server_data_sha256") == _sha(data),
               "Server data does not match the saved job")
    if manifest.get("state") == "ready":
        final = _public((directory / "final.luau").read_bytes(), key)
        _check(manifest.get("final_sha256") == _sha(final) and manifest.get("bytes") == len(final),
               "Final file does not match the saved manifest")
        return manifest
    _finish(directory, manifest, key)
    return manifest


def _print_plan(client, args, key=None):
    plan = client.prepare(args.luraph_profile or f"stage{args.stage}", args.luraph_option,
                          node_id=args.luraph_node)
    output = _public(_json(dict(plan, useTokens=args.use_tokens)), key)
    if args.luraph_dry_run:
        print(output.decode(), end="")
    return plan


def _require_v15_for_attributes(plan, prepared):
    """Refuse to submit v15 LPH_ATTRIBUTES syntax to a pre-v15 node."""
    if not re.search(rb"LPH_ATTRIBUTES\s*\(", prepared):
        return
    version = plan.get("version")
    match = re.match(r"\s*(\d+)(?:\.|$)", version) if isinstance(version, str) else None
    major = int(match.group(1)) if match else None
    if major is None or major < 15:
        raise ValueError(
            f"Luraph node {plan.get('node')!r} version {version!r} does not support "
            "LPH_ATTRIBUTES; use --luraph-node v15")


def _catalogs(args, source, tokens):
    """Stage 2 catalogs may live in the source or in the repository release.

    A hydrated core intentionally has no catalog literals. In that case use the
    explicit catalog input, or the repository release that produced it.
    """
    if args.catalog_input:
        return extract_server_data(args.catalog_input.read_bytes().decode("utf-8-sig"))
    hydrated = ("local planterInfo = _kkHydrated.planterInfo" in source
                and "local locations = _kkHydrated.locations" in source)
    if not hydrated:
        data = extract_server_data(source, tokens=tokens)
        if "planterInfo" in data or "locations" in data or "Profiles" in data:
            return data
    fallback = REPO / "release"
    if fallback.is_file():
        return extract_server_data(fallback.read_bytes().decode("utf-8-sig"))
    return {"schemaVersion": 1}


def _build(args):
    directory = args.out_dir
    key = _key(args.func_key)
    now = datetime.now(timezone.utc)
    version = args.version if args.version is not None else now.strftime("%Y%m%dT%H%M%SZ")
    _check(0 < len(version) <= 64 and version.isprintable() and version.strip() == version,
           "Invalid version, expected 1–64 printable characters")
    _check(not directory.exists() or directory.is_dir() and not any(directory.iterdir()),
           "Use a fresh build directory or --resume a saved job")
    source = args.input.read_bytes().decode("utf-8-sig")
    _check(source.strip(), "Empty source")
    tokens = tokenize(source)
    result = mangle(source, seed=args.seed, header=args.header, drm=not args.no_drm,
                    ast_cli=args.ast_cli, policy=args.policy, tokens=tokens, func_key=key)
    if PLACEHOLDER in source:
        _check(result.key_substitutions >= 1,
               "Luraph LPH_ATTRIBUTES ENCRYPT key placeholder was not replaced")
    _check(PLACEHOLDER not in result.source,
           "Unresolved LPH_ATTRIBUTES ENCRYPT key placeholder")
    data = b""
    if args.stage == 2:
        data = _public(encode_server_data(_catalogs(args, source, tokens)), key)
    # No HTTP request (even for nodes) is made before this gate.
    compile_source(result.source, args.compiler)
    prepared = result.source.encode()
    _check(prepared.strip(), "The prepared script is empty")
    manifest = dict(stage=args.stage, version=version, timestamp=now.isoformat(),
                    state="prepared", pre_sha256=_sha(prepared), final_sha256=None, bytes=None,
                    pre_bytes=len(prepared), obfuscated=False, luraph_job_id=None,
                    server_data_bytes=len(data), server_data_sha256=_sha(data) if data else None,
                    mangler_stats=result.stats, key_substitutions=result.key_substitutions)
    _public(_json(manifest), key)
    _reserve(directory)
    private = directory / "private"
    _write(private / SECRET, (key + "\n").encode("ascii"))
    _write(private / "private_sourcemap.json", _json(result.sourcemap))
    _write(private / PREPARED, prepared)
    if data:
        _write(directory / "server_data.json", data)
    _save(directory, manifest, key)
    if args.obfuscate_luraph or args.luraph_dry_run:
        client = LuraphClient()
        plan = _print_plan(client, args, key)
        _require_v15_for_attributes(plan, prepared)
        if args.obfuscate_luraph:
            # Even an ambiguous submission failure leaves a nonempty directory.
            # A second invocation cannot silently create another billable job.
            manifest.update(state="submitting", luraph_node=plan["node"], use_tokens=args.use_tokens)
            _save(directory, manifest, key)
            job = client.submit(prepared, f"stage{args.stage}.luau", plan, use_tokens=args.use_tokens)
            manifest.update(state="submitted", luraph_job_id=job)
            _save(directory, manifest, key)
            _finish(directory, manifest, key, client)
            return manifest
    if not result.key_substitutions and key.lower().encode() not in prepared.lower():
        _publish(directory, manifest, key, prepared, obfuscated=False)
    return manifest


def _parse(argv):
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument("--input", type=Path)
    parser.add_argument("--catalog-input", type=Path,
                        help="Stage 2 source with catalog literals (default: input, then repository release)")
    parser.add_argument("--stage", type=int, choices=(1, 2))
    parser.add_argument("--out-dir", type=Path)
    parser.add_argument("--version")
    parser.add_argument("--seed", help="Deterministic mangling only. The function key remains random.")
    parser.add_argument("--func-key", help="Pass - to read the 64 hex digits from stdin.")
    parser.add_argument("--policy", type=Path)
    parser.add_argument("--header", default="")
    parser.add_argument("--no-drm", action="store_true")
    parser.add_argument("--compiler", help="Path to luau-compile or luau")
    parser.add_argument("--ast-cli", help="Path to luau-ast")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--obfuscate-luraph", action="store_true", help="Submit one paid job")
    mode.add_argument("--luraph-dry-run", action="store_true", help="Validate the node settings only")
    mode.add_argument("--list-luraph-options", action="store_true", help="Read node metadata only")
    mode.add_argument("--resume", action="store_true", help="Recover --out-dir without a new submission")
    parser.add_argument("--luraph-profile", choices=("stage1", "stage2"))
    parser.add_argument("--luraph-node", default="v15",
                        help='Luraph node ID (default: v15); use "recommended" for the API recommendation')
    parser.add_argument("--luraph-option", action="append", default=[], metavar="KEY=VALUE")
    parser.add_argument("--use-tokens", action=argparse.BooleanOptionalAction, default=True,
                        help="Pay with Luraph Now tokens even with a subscription (default on)")
    args = parser.parse_args(argv)
    if args.resume:
        if (not args.out_dir or args.input or args.stage or args.func_key is not None
                or args.catalog_input):
            parser.error("--resume requires only the existing --out-dir")
    elif not args.list_luraph_options:
        if not args.stage:
            parser.error("--stage is required")
        if not (args.luraph_dry_run and not args.input and not args.out_dir):
            if not args.input or not args.out_dir:
                parser.error("--input and --out-dir are required for a build")
    return args


def main(argv=None):
    args = _parse(argv)
    try:
        if args.list_luraph_options:
            print(_public(_json(LuraphClient().get_nodes())).decode(), end="")
            return 0
        if args.luraph_dry_run and not args.input:
            _print_plan(LuraphClient(), args)
            return 0
        manifest = _resume(args.out_dir) if args.resume else _build(args)
        if manifest["state"] == "ready":
            print(f"final.luau: {manifest['bytes']} bytes, SHA-256 {manifest['final_sha256']}")
        else:
            print("Local preparation only. Keep private/prepared.luau and the function key private.")
        return 0
    except (ValueError, LuraphError) as exc:
        print(f"Build failed: {exc}", file=sys.stderr)
    except OSError as exc:
        print(f"Build I/O failed ({type(exc).__name__})", file=sys.stderr)
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
