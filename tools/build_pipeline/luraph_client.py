"""Luraph v1 REST client for v15 nodes. Only submit() can issue a billable request.

Persist its returned job ID before calling finish(). Both wait() and download()
can be called again for that ID, independently of the build and node schema.
Source macros use the v15 LPH_ATTRIBUTES(ENCRYPT(...), VM(NONE), ...) attributes.
Reference: https://lura.ph/dashboard/documents/apidoc
"""
from __future__ import annotations

import base64
from contextlib import contextmanager
import http.client
import json
import math
import os
from pathlib import Path
import re
import tempfile
import time
from urllib.parse import urlsplit

API_URL = "https://api.lura.ph/v1"
PROFILES = Path(__file__).with_name("luraph_profiles.json")
_MAX_JSON = 2 * 1024 * 1024
_MAX_SCRIPT = 50_000_000


class LuraphError(RuntimeError):
    """Do not surface raw server messages, source snippets or credentials."""


def _check(condition, reason):
    if not condition:
        raise LuraphError(reason)


def _unique(pairs):
    result = {}
    for key, value in pairs:
        _check(key not in result, "Duplicate JSON field")
        result[key] = value
    return result


def _object(raw, label):
    try:
        value = json.loads(raw, object_pairs_hook=_unique)
    except (ValueError, RecursionError):
        raise LuraphError(f"Invalid {label} JSON") from None
    _check(isinstance(value, dict), f"Invalid {label} object")
    return value


def _option_id(schema, name):
    if name in schema:
        return name
    # Profiles can refer to the v15 UI labels when a node uses different IDs.
    matches = [key for key, field in schema.items() if field.get("name") == name]
    _check(len(matches) == 1, f"Unknown or ambiguous Luraph option: {name}")
    return matches[0]


def _default(field):
    kind = field.get("type")
    if kind == "CHECKBOX":
        return False
    if kind == "TEXT":
        return ""
    if kind == "DROPDOWN":
        choices = field.get("choices")
        _check(isinstance(choices, list) and choices and all(type(v) is str for v in choices),
               "Expected nonempty dropdown choices")
        return choices[0]
    raise LuraphError("Unsupported Luraph option type")


def _validate(schema, values):
    _check(isinstance(values, dict) and values.keys() == schema.keys(),
           "Settings must match the complete option schema")
    for key, field in schema.items():
        default, value = _default(field), values[key]
        _check(type(value) is type(default), f"Invalid type for option {key}")
        if field["type"] == "DROPDOWN":
            _check(value in field["choices"], f"Unsupported choice for option {key}")
        if value == default:
            continue
        dependencies = field.get("dependencies", {})
        _check(isinstance(dependencies, dict), f"Invalid dependency schema for {key}")
        for other, accepted in dependencies.items():
            _check(other in values and isinstance(accepted, list)
                   and any(type(v) is type(values[other]) and values[other] == v for v in accepted),
                   f"Unmet dependency for {key}: {other}")


def resolve_options(schema, settings, overrides=()):
    """Translate a profile and repeated KEY=VALUE flags to validated node IDs."""
    _check(isinstance(schema, dict) and schema and all(isinstance(v, dict) for v in schema.values()),
           "Invalid option schema")
    _check(isinstance(settings, dict), "Invalid Luraph profile")
    values = {}
    for name, value in settings.items():
        key = _option_id(schema, name)
        _check(key not in values, f"Duplicate profile option {key}")
        values[key] = value
    for option in overrides:
        name, sep, value = option.partition("=")
        _check(sep and name.strip(), "Expected a Luraph option in KEY=VALUE form")
        key = _option_id(schema, name.strip())
        if schema[key].get("type") == "CHECKBOX":
            _check(value.lower() in ("true", "false"), f"Expected true or false for {key}")
            value = value.lower() == "true"
        values[key] = value
    for key, field in schema.items():
        if key not in values:
            _check(not field.get("required"), f"Explicit value required for {key}")
            values[key] = _default(field)
    _validate(schema, values)
    return values


def _job_id(value):
    _check(isinstance(value, str) and re.fullmatch(r"[a-zA-Z0-9_-]{1,256}", value),
           "Invalid Luraph job ID")
    return value


class LuraphClient:
    def __init__(self, api_key=None, *, base_url=API_URL, timeout=210):
        # A local test double must be given its own key. Never send the
        # environment credential to another host or follow an HTTP redirect.
        if base_url != API_URL:
            _check(api_key is not None and re.fullmatch(r"http://127\.0\.0\.1:\d{1,5}/v1", base_url),
                   "Only the Luraph API or an explicit loopback test server is allowed")
        self._url = urlsplit(base_url)
        if api_key is None:
            api_key = os.getenv("LURAPH_API_KEY")
        _check(isinstance(api_key, str) and re.fullmatch(r"[!-~]+", api_key),
               "Set LURAPH_API_KEY to a valid API key")
        _check(type(timeout) in (float, int) and 0 < timeout <= 3600 and math.isfinite(timeout),
               "Invalid Luraph timeout")
        self._api_key = api_key
        self.timeout = timeout
        self._schemas = {}

    @contextmanager
    def _request(self, route, payload=None, *, timeout=None):
        cls = http.client.HTTPSConnection if self._url.scheme == "https" else http.client.HTTPConnection
        conn = cls(self._url.hostname, self._url.port, timeout=timeout or self.timeout)
        headers = {"Luraph-API-Key": self._api_key}
        data = None
        if payload is not None:
            headers["Content-Type"] = "application/json"
            data = json.dumps(payload, separators=(",", ":"), allow_nan=False).encode("utf-8")
        try:
            conn.request("GET" if data is None else "POST", f"/v1/obfuscate/{route}", data, headers)
            with conn.getresponse() as response:
                if response.status not in (200, 201, 202, 204):
                    hint = {401: "authentication", 402: "insufficient tokens", 403: "access denied",
                            404: "not found", 410: "expired", 413: "size limit", 429: "quota or concurrency",
                            503: "unavailable"}.get(response.status, "request rejected")
                    raise LuraphError(f"Luraph HTTP {response.status}: {hint}")
                yield response
        except (OSError, http.client.HTTPException) as exc:
            reason = "timeout" if isinstance(exc, TimeoutError) else "I/O failure"
            if data is not None:
                reason += " during submission. Check the dashboard before submitting again"
            raise LuraphError(f"Luraph {reason}") from None
        finally:
            conn.close()

    def _json(self, route, payload=None, *, timeout=None):
        with self._request(route, payload, timeout=timeout) as response:
            raw = response.read(_MAX_JSON + 1)
            _check(len(raw) <= _MAX_JSON and response.length in (None, 0), "Invalid response length")
        obj = _object(raw.strip() or b"{}", "Luraph")
        _check(not obj.get("errors") and not obj.get("error"), "Luraph reported an error")
        return obj

    def get_nodes(self):
        listing = self._json("nodes")
        nodes = listing.get("nodes")
        _check(isinstance(nodes, dict) and nodes and all(isinstance(n, dict) for n in nodes.values()),
               "No usable Luraph nodes")
        return {"recommendedId": listing.get("recommendedId"), "nodes": nodes}

    def prepare(self, profile="stage2", overrides=(), *, node_id=None, profiles_path=None):
        """Read-only preflight. node_id="recommended" follows the node API hint."""
        try:
            profiles = _object(Path(profiles_path or PROFILES).read_bytes(), "profile")
        except OSError:
            raise LuraphError("Cannot read Luraph profiles") from None
        _check(profile in profiles, "Unknown Luraph profile")
        listing = self.get_nodes()
        if node_id in (None, "", "recommended"):
            node_id = listing["recommendedId"]
        _check(isinstance(node_id, str) and node_id and node_id in listing["nodes"],
               "Requested or recommended Luraph node is unavailable")
        node = listing["nodes"][node_id]
        schema = node.get("options")
        options = resolve_options(schema, profiles[profile], overrides)
        self._schemas[node_id] = schema
        return dict(node=node_id, version=node.get("version"), options=options, enforceSettings=True)

    def submit(self, script: bytes, file_name: str, plan: dict, *, use_tokens=True) -> str:
        """Submit once. Treat a network failure here as an unknown billing outcome."""
        _check(type(script) is bytes and 0 < len(script) <= _MAX_SCRIPT and script.strip(),
               "Script must be nonempty and at most 50 MB")
        _check(isinstance(file_name, str) and 0 < len(file_name) <= 255 and file_name.isprintable()
               and file_name.strip() and "/" not in file_name and "\\" not in file_name,
               "Expected a file name up to 255 characters")
        _check(type(use_tokens) is bool, "use_tokens must be boolean")
        _check(isinstance(plan, dict) and plan.get("enforceSettings") is True,
               "A validated Luraph plan is required")
        node = plan.get("node")
        _check(isinstance(node, str) and node in self._schemas, "Run prepare() before submission")
        _validate(self._schemas[node], plan.get("options"))
        result = self._json("new", dict(fileName=file_name, node=node, options=plan["options"],
                                        script=base64.b64encode(script).decode("ascii"),
                                        useTokens=use_tokens, enforceSettings=True))
        return _job_id(result.get("jobId"))

    def wait(self, job_id: str):
        """v1 normally long-polls and returns an empty response on success."""
        route = f"status/{_job_id(job_id)}"
        end = time.monotonic() + self.timeout
        while True:
            remaining = end - time.monotonic()
            _check(remaining > 0, "Luraph status timeout")
            result = self._json(route, timeout=remaining)
            status = result.get("status", "completed")
            _check(isinstance(status, str), "Invalid Luraph job status")
            if status.lower() in ("pending", "queued", "running", "processing"):
                time.sleep(min(1.0, max(0, end - time.monotonic())))
                continue
            _check(status.lower() in ("completed", "success", "done")
                   and result.get("success", True) is True, "Luraph job failed")
            return

    def download(self, job_id: str, output_path) -> Path:
        """Stream to a private sibling, then replace only after a complete response."""
        route = f"download/{_job_id(job_id)}"
        output = Path(output_path)
        output.parent.mkdir(parents=True, exist_ok=True)
        temporary = None
        try:
            with self._request(route) as response:
                mime = response.headers.get_content_type()
                _check(response.status == 200 and mime in ("text/x-lua", "text/plain", "text/x-luau",
                       "application/octet-stream", "application/x-lua"), "Invalid Luraph download type")
                with tempfile.NamedTemporaryFile(dir=output.parent, delete=False) as stream:
                    temporary = Path(stream.name)
                    nonempty = False
                    while block := response.read(64 * 1024):
                        stream.write(block)
                        nonempty = nonempty or bool(block.strip())
                    _check(nonempty and response.length in (None, 0), "Empty or incomplete Luraph download")
                    stream.flush()
                    os.fsync(stream.fileno())
            os.replace(temporary, output)
            return output
        finally:
            if temporary is not None:
                temporary.unlink(missing_ok=True)

    def finish(self, job_id: str, output_path) -> Path:
        self.wait(job_id)
        return self.download(job_id, output_path)
