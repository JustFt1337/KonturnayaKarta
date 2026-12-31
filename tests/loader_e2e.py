"""Real two-stage loader E2E against a local KKartaBot checkout.

Run from the repository root with KK_BOT_PATH pointing at the KKartaBot
checkout (dba575e), its Python dependencies, luau-web, Node and OpenSSL.
"""
import asyncio
import base64
import hashlib
import json
import os
from pathlib import Path
import secrets
import shutil
import ssl
import subprocess
import sys
import tempfile
import time
from unittest.mock import patch

import pyotp
from aiohttp import ClientSession, TCPConnector, web

REPO = Path(__file__).resolve().parents[1]
BOT = Path(os.getenv("KK_BOT_PATH", REPO.parent / "KKartaBot")).resolve()
sys.path.insert(0, str(BOT))

from kk.account_stats import AccountStats  # noqa: E402
from kk.accounts import Accounts, hashed, issue  # noqa: E402
from kk.api import application  # noqa: E402
from kk.cabinet import COOKIE, MemoryMail, install  # noqa: E402
from kk.pipeline import Local  # noqa: E402
from tests.test_telemetry import seed, token  # noqa: E402

PLACE = 1537690962
USER = 42
EXECUTOR = "KartaE2E"
EXPECTED_BOT_COMMIT = os.getenv("KK_BOT_COMMIT", "dba575e")


def pack_artifacts(root: Path):
    stage1 = root / "stage1"
    stage2 = root / "stage2"
    func_key = secrets.token_hex(32)
    subprocess.run(
        [sys.executable, "tools/build_pipeline/pack_release.py",
         "--input", "stage1_loader.luau", "--stage", "1",
         "--version", "e2e-stage1", "--out-dir", str(stage1)],
        cwd=REPO, check=True, capture_output=True,
    )
    subprocess.run(
        [sys.executable, "tools/build_pipeline/pack_release.py",
         "--input", "stage2_core.luau", "--stage", "2", "--func-key", "-",
         "--version", "e2e-stage2", "--out-dir", str(stage2)],
        cwd=REPO, input=func_key + "\n", text=True, check=True, capture_output=True,
    )
    stage1_bytes = (stage1 / "final.luau").read_bytes()
    stage2_bytes = (stage2 / "private" / "prepared.luau").read_bytes()
    server_data = (stage2 / "server_data.json").read_text(encoding="utf-8")
    return {
        "stage1_path": stage1 / "final.luau",
        "stage1": stage1_bytes,
        "stage1_update": stage1_bytes + b"\n-- e2e update\n",
        "stage2": stage2_bytes,
        "server_data": server_data,
        "func_key": func_key,
    }


def make_tls(root: Path):
    openssl = shutil.which("openssl") or r"C:\Program Files\Git\usr\bin\openssl.exe"
    cert, key = root / "cert.pem", root / "key.pem"
    subprocess.run(
        [openssl, "req", "-x509", "-newkey", "rsa:2048", "-nodes", "-days", "1",
         "-subj", "/CN=127.0.0.1", "-addext", "subjectAltName=IP:127.0.0.1",
         "-keyout", str(key), "-out", str(cert)],
        check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )
    context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    context.load_cert_chain(cert, key)
    return context, cert


def parse_result(path: Path):
    if not path.is_file():
        raise AssertionError("loader scenario did not write a result")
    return json.loads(path.read_text(encoding="utf-8"))


async def run_loader(origin, cert, stage1_path, mode, result_path, stale_path=None):
    args = [
        "node", "tests/loader_e2e_host.mjs", origin, str(cert), token(0),
        str(PLACE), str(USER), EXECUTOR, str(stage1_path), mode,
        str(stale_path) if stale_path else "", str(result_path),
    ]
    done = await asyncio.to_thread(
        subprocess.run, args, cwd=REPO, capture_output=True, text=True, timeout=240,
    )
    if done.returncode:
        raise AssertionError(
            f"loader E2E {mode} failed (exit {done.returncode}): {done.stderr.strip()[-2000:]}"
        )
    return parse_result(result_path)


async def post(session, origin, cookie, op, body=None, expected=200):
    headers = {
        "Cookie": f"{COOKIE}={cookie}",
        "Origin": origin,
        "X-CSRF": hashed("csrf:" + cookie),
    }
    async with session.post(origin + "/kk/v1/" + op, json=body or {}, headers=headers) as response:
        data = await response.json()
        if response.status != expected:
            raise AssertionError(f"{op} returned {response.status}: {data}")
        return data


async def upload(session, origin, cookie, stage, body, version, *,
                 activate=True, func_key=None, server_data=None):
    metadata = {
        "channel": "release", "stage": stage, "version": version,
        "changelog": "Loader E2E", "totalBytes": len(body),
        "sha256": hashlib.sha256(body).hexdigest(), "placeIds": [PLACE],
    }
    if stage == 2:
        metadata["funcKey"] = func_key
        metadata["serverDataJson"] = server_data
    started = await post(session, origin, cookie, "admin/releases/upload/start", metadata)
    upid = started["upid"]
    for index, offset in enumerate(range(0, len(body), 65536)):
        chunk = body[offset:offset + 65536]
        await post(session, origin, cookie, "admin/releases/upload/part", {
            "upid": upid, "partIndex": index,
            "dataB64": base64.b64encode(chunk).decode("ascii"),
        })
    finished = await post(session, origin, cookie, "admin/releases/upload/finish", {
        "upid": upid, "activate": activate,
    })
    return finished["rid"]


def alerts(db):
    with db.tx() as connection:
        rows = list(connection.execute(
            "SELECT signal_code, level, hits, status, executor FROM security_alert"))
    return {
        row["signal_code"]: {
            "level": row["level"], "hits": row["hits"], "status": row["status"],
            "executor": row["executor"],
        }
        for row in rows
    }


def sessions(db):
    with db.tx() as connection:
        return [dict(row) for row in connection.execute(
            "SELECT wid,kkid,did,pid,version,executor,place_id,roblox_user_id,channel "
            "FROM loader_session ORDER BY issued_at, rowid")]


def challenges(db):
    with db.tx() as connection:
        return connection.execute("SELECT count(*) FROM loader_challenge").fetchone()[0]


async def run(root: Path):
    artifacts = pack_artifacts(root)
    if len(artifacts["server_data"].encode("utf-8")) > 8192:
        raise AssertionError("server_data.json exceeds the upload contract")
    if '"schemaVersion":1' not in artifacts["server_data"]:
        raise AssertionError("server_data.json is not schema version 1")

    now = int(time.time())
    db = AccountStats(root / "accounts.sqlite", clock=lambda: now)
    seed(db, 1)
    secret = pyotp.random_base32()
    password = secrets.token_urlsafe(24)
    accounts = Accounts(db, MemoryMail(), mfa={"u0": secret})
    with db.tx() as connection:
        connection.execute("UPDATE users SET role='owner' WHERE uid='u0'")
        connection.execute("INSERT INTO credentials VALUES('u0',?)", (accounts.ph.hash(password),))
        cookie = issue(connection, "u0", "", now)["_cookie"]

    app = application(db, Local(), False)
    with patch.dict(os.environ, {
        "KK_MODE": "local", "KK_LOADER_ENABLED": "1", "KK_WEBSITE_W1": "0",
        "KK_ROBLOX_CACHE": "0", "KK_W2_PILOT": "0", "KK_W2_LAB": "0",
    }):
        install(app, accounts)
    tls, cert = make_tls(root)
    runner = web.AppRunner(app, access_log=None)
    await runner.setup()
    try:
        tcp = web.TCPSite(runner, "127.0.0.1", 0, ssl_context=tls)
        await tcp.start()
        origin = f"https://127.0.0.1:{runner.addresses[0][1]}"
        accounts.origin = origin
        async with ClientSession(connector=TCPConnector(ssl=False)) as session:
            await post(session, origin, cookie, "admin/releases/list", {
                "password": password, "otp": pyotp.TOTP(secret).at(now),
            })
            await upload(session, origin, cookie, 1, artifacts["stage1"], "e2e-stage1")
            await upload(session, origin, cookie, 2, artifacts["stage2"], "e2e-stage2",
                         func_key=artifacts["func_key"], server_data=artifacts["server_data"])

            result_path = root / "result.json"
            full = await run_loader(origin, cert, artifacts["stage1_path"], "full", result_path)
            active = sessions(db)
            if not active:
                raise AssertionError("Stage 2 did not create a loader session")
            latest = active[-1]
            if latest["executor"] != EXECUTOR or latest["version"] != "e2e-stage2":
                raise AssertionError("loader session metadata is wrong")
            if latest["kkid"] != 1000 or latest["did"] != "d0" or latest["pid"] != "p0":
                raise AssertionError("loader session identity is wrong")
            if full.get("watermark") != latest["wid"]:
                raise AssertionError("Stage 2 did not receive the delivered watermark")
            initial_alerts = alerts(db)
            if any(item["level"] in (1, 2) for item in initial_alerts.values()):
                raise AssertionError(f"clean loader raised a blocking or warning alert: {initial_alerts}")
            lookup = await post(session, origin, cookie, "admin/security/watermark",
                                {"watermarkId": latest["wid"]})
            if (lookup["kkid"] != 1000 or lookup["device"] != "lab"
                    or lookup["username"] != "u0" or lookup["executor"] != EXECUTOR
                    or lookup["channel"] != "release" or lookup["version"] != "e2e-stage2"):
                raise AssertionError("watermark lookup returned the wrong session")

            # A lost payload response must cause a fresh challenge, never a replay.
            before_sessions, before_challenges = len(active), challenges(db)
            retry = await run_loader(origin, cert, artifacts["stage1_path"], "retry", result_path)
            after = sessions(db)
            if len(after) != before_sessions + 2:
                raise AssertionError("retry did not create two server sessions")
            if challenges(db) != before_challenges + 2:
                raise AssertionError("retry did not request two fresh challenges")
            if retry.get("watermark") != after[-1]["wid"]:
                raise AssertionError("retry delivered the wrong watermark")
            if any(item["level"] in (1, 2) for item in alerts(db).values()):
                raise AssertionError("retry raised an unexpected alert")

            # An http_request Luau wrapper is Level 2: Stage 2 is still delivered.
            before_sessions = len(after)
            http_result = await run_loader(origin, cert, artifacts["stage1_path"],
                                           "tamper_http", result_path)
            after = sessions(db)
            if len(after) != before_sessions + 1:
                raise AssertionError("Level 2 blocked Stage 2")
            http_alert = alerts(db).get("http_hook")
            if not http_alert or http_alert["level"] != 2 or http_alert["status"] != "open":
                raise AssertionError("http_hook alert was not open at Level 2")

            # The rare timer reports one new Level 2 signal, then deduplicates it.
            before_hits = http_alert["hits"]
            before_sessions = len(after)
            timer = await run_loader(origin, cert, artifacts["stage1_path"], "timer", result_path)
            after = sessions(db)
            if len(after) != before_sessions + 1 or timer.get("reports") != "1":
                raise AssertionError("background report did not run exactly once")
            if alerts(db)["http_hook"]["hits"] != before_hits + 1:
                raise AssertionError("background report duplicated or missed the signal")

            # A wrapped loadstring is Level 1: block, no Stage 2, one alert.
            before_sessions = len(after)
            blocked = await run_loader(origin, cert, artifacts["stage1_path"],
                                       "tamper_loadstring", result_path)
            if len(sessions(db)) != before_sessions or not blocked.get("blocked"):
                raise AssertionError("Level 1 did not stop Stage 2")
            block_alert = alerts(db).get("loadstring_lclosure")
            if not block_alert or block_alert["level"] != 1:
                raise AssertionError("loadstring_lclosure alert was not Level 1")

            # Replaying a consumed cid stays a Level 1 server decision.
            before_sessions = len(sessions(db))
            replay = await run_loader(origin, cert, artifacts["stage1_path"], "replay", result_path)
            if len(sessions(db)) != before_sessions + 1 or not replay.get("replay"):
                raise AssertionError("replay did not behave as expected")
            replay_alert = alerts(db).get("challenge_replay")
            if not replay_alert or replay_alert["level"] != 1:
                raise AssertionError("challenge_replay alert was not Level 1")

            # A new active Stage 1 makes the old client hash update_required,
            # without a stage1_tamper alert.
            await upload(session, origin, cookie, 1, artifacts["stage1_update"], "e2e-stage1-next")
            before_sessions = len(sessions(db))
            update = await run_loader(origin, cert, artifacts["stage1_path"], "update",
                                      result_path, stale_path=artifacts["stage1_path"])
            if len(sessions(db)) != before_sessions or not update.get("update_required"):
                raise AssertionError("409 update_required did not stop Stage 2")
            if "stage1_tamper" in alerts(db):
                raise AssertionError("inactive Stage 1 produced a tamper alert")
            async with session.get(origin + "/release") as response:
                current = await response.read()
            if current != artifacts["stage1_update"]:
                raise AssertionError("the new Stage 1 is not active")

            print(
                f"Loader E2E OK: Stage 1 {len(artifacts['stage1'])} bytes, "
                f"Stage 2 {len(artifacts['stage2'])} bytes, "
                f"serverData {len(artifacts['server_data'].encode())} bytes"
            )
    finally:
        await runner.cleanup()


def main():
    commit = subprocess.run(
        ["git", "-C", str(BOT), "rev-parse", "--short", "HEAD"],
        capture_output=True, text=True,
    ).stdout.strip()
    if commit and not commit.startswith(EXPECTED_BOT_COMMIT):
        raise SystemExit(
            f"KK_BOT_PATH points at {commit}, expected {EXPECTED_BOT_COMMIT}"
        )
    with tempfile.TemporaryDirectory(prefix="karta-loader-e2e-") as temporary:
        asyncio.run(run(Path(temporary)))


if __name__ == "__main__":
    main()
