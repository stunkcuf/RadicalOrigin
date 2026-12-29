"""Read-only pre/post release gate for the *actual* ordinary launcher path.

No upload, deploy, mutation, secrets, alternate feed, cache bust, or redirects.
The operator must supply independently verified local channel and bridge bytes
from the intended immutable release, never derive expected values from live.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import sys
import urllib.request

ROOT = "https://raw.githubusercontent.com/stunkcuf/RadicalOrigin/"
ORDINARY = ROOT + "playable-eldryth-campaign/updates/windows/"
OWNER = "https://api.github.com/repos/stunkcuf/RadicalOrigin"
REPO_ID = 993001160
USER_AGENT = "RadicalOrigins-Windows/1"
MAX_PACK = 67108864


def require(condition, message):
    if not condition:
        raise ValueError(message)


def digest(data):
    return hashlib.sha256(data).hexdigest()


def manifest(raw):
    require(len(raw) <= 1024, "Channel exceeds launcher limit")
    item = json.loads(raw.decode("utf-8"))
    require(isinstance(item, dict), "Invalid channel")
    require(item.get("format") == "eldryth-win64-godot48-v1", "Invalid format")
    require(type(item.get("build")) is int and 3087 <= item["build"] <= 999999999,
            "Invalid build")
    require(type(item.get("bytes")) is int and 4 <= item["bytes"] <= MAX_PACK,
            "Invalid pack size")
    require(isinstance(item.get("sha256"), str) and
            re.fullmatch(r"[0-9a-f]{64}", item["sha256"]), "Invalid digest")
    return item


def validate_local(raw, pack):
    item = manifest(raw)
    require(pack[:4] == b"GDPC", "Expected Godot bridge")
    require(len(pack) == item["bytes"], "Local bridge size mismatch")
    require(digest(pack) == item["sha256"], "Local bridge digest mismatch")
    return item


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def download(url, limit, timeout):
    """Bounded HTTPS, no redirect or cache-busting; same public URL and UA."""
    opener = urllib.request.build_opener(NoRedirect())
    request = urllib.request.Request(url, headers={
        "User-Agent": USER_AGENT, "Accept-Encoding": "identity",
    })
    with opener.open(request, timeout=timeout) as response:
        require(response.status == 200 and response.geturl() == url, "Not exact HTTP 200 URL")
        require(response.headers.get("Content-Encoding", "identity").lower() == "identity",
                "Unexpected content encoding")
        data = response.read(limit + 1)
        require(len(data) <= limit, "Response exceeds launcher limit")
        return data


def compare(label, url, expected, get):
    raw, pack = expected
    item = validate_local(raw, pack)
    actual = get(url + "channel.json", 1024, 5)
    require(actual == raw, label + ": advertised channel bytes mismatch")
    # Fetch the pack the unchanged launcher actually uses, not repository root.
    data = get(url + "game.pck", item["bytes"], 60)
    require(len(data) == item["bytes"], label + ": delivered pack size mismatch")
    require(digest(data) == item["sha256"], label + ": delivered pack SHA256 mismatch")
    require(data == pack, label + ": delivered pack bytes differ")
    require(get(url + "channel.json", 1024, 5) == raw,
            label + ": channel changed during verification")
    return {"scope": label, "url": url + "game.pck", "http": 200,
            "build": item["build"], "bytes": len(data), "sha256": digest(data),
            "manifestSha256": digest(raw), "exactBytes": True}


def check(phase, commit, candidate, current=None, get=download):
    require(phase in ("pre", "post"), "Invalid gate phase")
    require(re.fullmatch(r"[0-9a-f]{40}", commit) is not None, "Expected full immutable commit SHA")
    target = validate_local(*candidate)
    if phase == "pre":
        require(current is not None, "Pre requires independent current manifest and pack")
        previous = validate_local(*current)
        require(target["build"] > previous["build"], "Candidate is not a higher build")
    else:
        require(current is None, "Post expects target only")
    identity = json.loads(get(OWNER, 65536, 5).decode("utf-8"))
    require(isinstance(identity, dict) and identity.get("id") == REPO_ID,
            "Publisher identity mismatch")
    immut = ROOT + commit + "/updates/windows/"
    if phase == "pre":
        return [compare("ordinary-current", ORDINARY, current, get),
                compare("immutable-candidate", immut, candidate, get)]
    return [compare("immutable-published", immut, candidate, get),
            compare("ordinary-published", ORDINARY, candidate, get)]


def read_pair(paths):
    channel, pack = map(Path, paths)
    require(channel.stat().st_size <= 1024, "Expected local channel too large")
    require(4 <= pack.stat().st_size <= MAX_PACK, "Expected local pack size invalid")
    return channel.read_bytes(), pack.read_bytes()


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("phase", choices=("pre", "post"))
    parser.add_argument("--commit", required=True, help="Full prepared/published Git commit SHA")
    parser.add_argument("--candidate", nargs=2, required=True, metavar=("CHANNEL", "BRIDGE"))
    parser.add_argument("--current", nargs=2, metavar=("CHANNEL", "BRIDGE"),
                        help="Independent exact live release pins; required for pre")
    args = parser.parse_args(argv)
    try:
        checks = check(args.phase, args.commit, read_pair(args.candidate),
                       read_pair(args.current) if args.current else None)
    except (ValueError, OSError, TypeError, UnicodeError) as exc:
        print("HOLD: ordinary launcher feed verification failed: " + str(exc), file=sys.stderr)
        return 1
    print(json.dumps({"phase": args.phase, "commit": args.commit, "checks": checks,
                      "scope": "public-byte-delivery-only; not promotion or native gameplay"}, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
