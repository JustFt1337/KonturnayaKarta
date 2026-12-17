"""Synthetic-only controls for the closed kk-1 profile preflight."""
import hashlib
import json
import pathlib
import subprocess
import sys
import unittest

from cloud_kk1 import InvalidProfile, LIMIT, canonical_profile

HERE = pathlib.Path(__file__).resolve().parent
ALL = {
    "autofarm": {"fieldinterval": 1, "autosprinkler": True, "autodig": False},
    "rbc": {"preset": "White", "maxround": 25, "passcooldown": 0},
    "hive": {"amount": 200}, "misc": {"dapperslots": 5}, "autoBlender": {"count": 10_000},
}


def profile(settings):
    return json.dumps({"version": 1, "settings": settings}).encode()


class ProfileTests(unittest.TestCase):
    def test_published_vector_and_order(self):
        raw = b'{"version":1,"settings":{"autofarm":{"fieldinterval":10}}}'
        canonical = b'{"settings":{"autofarm":{"fieldinterval":10}},"version":1}'
        self.assertEqual(canonical_profile(raw), canonical)
        self.assertEqual(hashlib.sha256(canonical).hexdigest(),
                         "1ee6b6b19ca915b40935045e2b7cd475de645dcdb3c574a18ca4076495141b37")
        self.assertEqual(canonical_profile(canonical), canonical)
        self.assertEqual(canonical_profile(raw.replace(b":10", b":1e1")), canonical)

    def test_all_nine_and_projection(self):
        full = {k: v.copy() for k, v in ALL.items()}
        full["webhook"] = {"key": "SYNTHETIC_OMIT"}
        full["misc"]["follow"] = "SYNTHETIC_OMIT"
        full["rbc"]["unrelated"] = {"show": [0.5, False, "SYNTHETIC_OMIT"]}
        projected = canonical_profile(profile(full), project=True)
        self.assertEqual(json.loads(projected)["settings"], ALL)
        self.assertNotIn(b"SYNTHETIC_OMIT", projected)
        self.assertEqual(canonical_profile(projected), projected)
        with self.assertRaises(InvalidProfile):
            canonical_profile(profile(full))

    def test_closed_envelope_and_paths(self):
        for raw in [b"{}", b"[]", b'{"version":true,"settings":{}}',
                    b'{"version":1,"settings":{"hive":{"amount":1}},"extra":false}',
                    profile({}), profile({"hive": {}}), profile({"hive.amount": 1}),
                    profile({"hive": {"nested": {"amount": 1}}}), profile({"Hive": {"amount": 1}}),
                    profile({"rbc": {"preset": "Blue", "extra": "SYNTHETIC_OMIT"}})]:
            with self.subTest(raw=raw), self.assertRaises(InvalidProfile):
                canonical_profile(raw)
        with self.assertRaises(InvalidProfile):
            canonical_profile(profile({"unrelated": {"count": 1}}), project=True)
        for group in [False, [], "Red", None]:
            with self.subTest(group=group), self.assertRaises(InvalidProfile):
                canonical_profile(profile({"hive": group}), project=True)

    def test_bounds_and_types(self):
        bounds = [("autofarm","fieldinterval",1,60), ("rbc","maxround",4,25),
                  ("rbc","passcooldown",0,15), ("hive","amount",1,200),
                  ("misc","dapperslots",1,5), ("autoBlender","count",1,10_000)]
        for group, key, low, high in bounds:
            for n in [low, high]:
                with self.subTest(group=group,key=key,n=n):
                    self.assertEqual(json.loads(canonical_profile(profile({group: {key: n}})))["settings"][group][key], n)
            for bad in [low - 1, high + 1, True, 4.5, "12", [1], {"v": 1}]:
                with self.subTest(group=group,key=key,bad=bad), self.assertRaises(InvalidProfile):
                    canonical_profile(profile({group: {key: bad}}), project=True)
        for raw in [profile({"autofarm":{"autodig":1}}), profile({"autofarm":{"autosprinkler":"true"}}),
                    profile({"rbc":{"preset":"blue"}}), profile({"rbc":{"preset":"SYNTHETIC_OMIT"}}),
                    b'{"version":1,"settings":{"hive":{"amount":1.00000000000000000001}}}']:
            with self.assertRaises(InvalidProfile):
                canonical_profile(raw)
        for value in ["Red", "White", "Blue"]:
            self.assertEqual(json.loads(canonical_profile(profile({"rbc": {"preset": value}})))["settings"]["rbc"]["preset"], value)

    def test_strict_json(self):
        raws = [b'{"version":1,"version":1,"settings":{}}',
                br'{"version":1,"settings":{"hive":{"amount":1,"\u0061mount":2}}}',
                b"not-json", b"\xff", b"{}\x00", profile({"constructor": {"foo": True}}),
                profile({"misc": {"x" * 65: 1}}), profile({"misc": {"unused": "\u202e"}}),
                profile({"hive": {"amount": "\ud800"}}), profile({"misc": {"unused": None}}),
                profile({"rbc": {"x": [1] * 257}}), b'{"version":NaN,"settings":{}}',
                b'{"version":Infinity,"settings":{}}',
                b'{"version":1,"settings":'+b'{"x":'*17+b'1'+b'}'*18,
                profile({"hive": {"amount": 1}, "large": [[0] * 200 for _ in range(25)]})]
        for raw in raws:
            with self.subTest(head=raw[:40]), self.assertRaises(InvalidProfile):
                canonical_profile(raw, project=True)

    def test_size_and_cli_never_echoes_submitted_values(self):
        raw = profile({"hive": {"amount": 1}})
        canonical_profile(raw + b" " * (LIMIT - len(raw)))
        with self.assertRaises(InvalidProfile):
            canonical_profile(raw + b" " * (LIMIT - len(raw) + 1))
        proc = subprocess.run([sys.executable, "-B", str(HERE / "cloud_kk1.py"), "check"],
                              input=profile({"hive": {"amount": "SYNTHETIC_PRIVATE_SENTINEL"}}),
                              capture_output=True, check=False)
        self.assertEqual(proc.returncode, 1)
        self.assertEqual(proc.stdout, b"")
        self.assertNotIn(b"SYNTHETIC_PRIVATE", proc.stderr)
        self.assertIn(b"invalid_integer", proc.stderr)


if __name__ == "__main__":
    unittest.main()
