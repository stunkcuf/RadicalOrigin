"""Synthetic transport regression; no network or deployment."""
import hashlib
import json
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "scripts"))
from verify_windows_feed import check, ROOT, ORDINARY, OWNER, REPO_ID

SHA = "a" * 40
IMMUTABLE = ROOT + SHA + "/updates/windows/"


def payload(build, pack):
    descriptor = dict(format="eldryth-win64-godot48-v1", build=build, bytes=len(pack),
                      sha256=hashlib.sha256(pack).hexdigest())
    return json.dumps(descriptor).encode(), pack


OLD = payload(3255, b"GDPC" + b"old bridge")
NEW = payload(3257, b"GDPC" + b"new bridge")
WRONG = b"GDPC" + b"bad bridge"  # deliberately same length as NEW


class Transport:
    def __init__(self, ordinary):
        self.requests = []
        self.responses = {OWNER: json.dumps({"id": REPO_ID}).encode(),
                          ORDINARY + "channel.json": ordinary[0],
                          ORDINARY + "game.pck": ordinary[1],
                          IMMUTABLE + "channel.json": NEW[0],
                          IMMUTABLE + "game.pck": NEW[1],
                          ROOT + SHA + "/game.pck": NEW[1]}

    def get(self, url, limit, timeout):
        self.requests.append(url)
        result = self.responses[url]
        if isinstance(result, Exception):
            raise result
        return result


class FeedGate(unittest.TestCase):
    def test_pre_exact_fixed_paths(self):
        f = Transport(OLD)
        self.assertEqual([v["build"] for v in check("pre", SHA, NEW, OLD, f.get)],
                         [3255, 3257])
        self.assertNotIn(ROOT + SHA + "/game.pck", f.requests)

    def test_post_exact_fixed_paths(self):
        f = Transport(NEW)
        result = check("post", SHA, NEW, get=f.get)
        self.assertEqual([v["scope"] for v in result],
                         ["immutable-published", "ordinary-published"])
        self.assertTrue(all(v["exactBytes"] for v in result))

    def test_root_correct_fixed_stale(self):
        f = Transport(OLD)
        f.responses[IMMUTABLE + "game.pck"] = OLD[1]
        with self.assertRaisesRegex(ValueError, "immutable-candidate: delivered pack"):
            check("pre", SHA, NEW, OLD, f.get)

    def test_ordinary_stale_channel(self):
        with self.assertRaisesRegex(ValueError, "ordinary-published: advertised"):
            check("post", SHA, NEW, get=Transport(OLD).get)

    def test_ordinary_stale_pack(self):
        f = Transport(NEW)
        f.responses[ORDINARY + "game.pck"] = OLD[1]
        with self.assertRaisesRegex(ValueError, "ordinary-published: delivered pack"):
            check("post", SHA, NEW, get=f.get)

    def test_same_size_corruption(self):
        f = Transport(NEW)
        f.responses[ORDINARY + "game.pck"] = WRONG
        self.assertEqual(len(WRONG), len(NEW[1]))
        with self.assertRaisesRegex(ValueError, "SHA256 mismatch"):
            check("post", SHA, NEW, get=f.get)

    def test_local_expected_mismatch(self):
        with self.assertRaisesRegex(ValueError, "Local bridge"):
            check("post", SHA, (NEW[0], OLD[1]), get=Transport(NEW).get)

    def test_wrong_publisher_and_non_forward(self):
        f = Transport(NEW)
        f.responses[OWNER] = b'{"id":1}'
        with self.assertRaisesRegex(ValueError, "Publisher"):
            check("post", SHA, NEW, get=f.get)
        with self.assertRaisesRegex(ValueError, "higher build"):
            check("pre", SHA, NEW, NEW, f.get)

    def test_channel_changes_during_read(self):
        f = Transport(NEW)
        def get(url, limit, timeout):
            if url == ORDINARY + "channel.json" and url in f.requests:
                return OLD[0]
            return f.get(url, limit, timeout)
        with self.assertRaisesRegex(ValueError, "channel changed"):
            check("post", SHA, NEW, get=get)

    def test_network_error_blocks(self):
        f = Transport(NEW)
        f.responses[ORDINARY + "game.pck"] = OSError("unavailable")
        with self.assertRaises(OSError):
            check("post", SHA, NEW, get=f.get)


if __name__ == "__main__":
    unittest.main()
