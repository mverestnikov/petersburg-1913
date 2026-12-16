#!/usr/bin/env python3
"""Import approved original JPEG references; stage verified files only on request."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
import time
from urllib.parse import urlencode, urlparse
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parent
CATALOG = ROOT / "sources.json"
LIMIT = 64 * 1024 * 1024
UA = "Petersburg1913HistoricalReference/2.0 (https://github.com/mverestnikov/petersburg-1913)"
ALLOWED_HOSTS = ("commons.wikimedia.org", "upload.wikimedia.org", "mf.b37mrtl.ru")

def fetch(url, limit):
    for attempt in range(3):
        try:
            if urlparse(url).scheme != "https" or urlparse(url).hostname not in ALLOWED_HOSTS:
                raise ValueError("Unexpected source host")
            with urlopen(Request(url, headers={"User-Agent": UA}), timeout=45) as response:
                if urlparse(response.url).hostname not in ALLOWED_HOSTS:
                    raise ValueError("Unexpected redirect host")
                data = response.read(limit + 1)
            if len(data) > limit:
                raise ValueError("File exceeds size limit")
            return data
        except (OSError, TimeoutError) as exc:
            if attempt == 2:
                raise
            time.sleep(2 ** attempt)

def resolve(item):
    if item.get("commons_file"):
        query = urlencode({"action": "query", "titles": item["commons_file"],
                           "prop": "imageinfo", "iiprop": "url|sha1|mime|size",
                           "redirects": 1, "format": "json", "formatversion": 2})
        page = json.loads(fetch("https://commons.wikimedia.org/w/api.php?" + query, 2 * 1024 * 1024))["query"]["pages"][0]
        info = page["imageinfo"][0]
        if info["mime"] != "image/jpeg" or info["size"] > LIMIT:
            raise ValueError("Unexpected image type or size")
        sha = info["sha1"]
        if not re.fullmatch(r"[a-f0-9]{40}", sha):
            sha = format(int(sha, 36), "040x")
        if item.get("sha1") and item["sha1"] != sha:
            raise ValueError("Commons checksum changed; review catalog")
        return info["url"], sha
    return item["url"], item.get("sha1")

def validate(data, sha=None):
    if len(data) > LIMIT or not data.startswith(b"\xff\xd8") or not data.endswith(b"\xff\xd9"):
        raise ValueError("Not a complete JPEG or exceeds size limit")
    if sha and hashlib.sha1(data).hexdigest() != sha:
        raise ValueError("SHA-1 mismatch")
    return hashlib.sha256(data).hexdigest()

def target_for(path):
    target = ROOT / path
    if not target.resolve().is_relative_to(ROOT) or target.suffix.lower() != ".jpg":
        raise ValueError("Invalid catalog path: " + path)
    return target

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--skip-maps", action="store_true")
    parser.add_argument("--stage", action="store_true", help="Stage verified originals and catalog for CI")
    args = parser.parse_args()
    items = json.loads(CATALOG.read_text(encoding="utf-8"))
    paths = [item["path"] for item in items]
    if len(set(paths)) != len(paths):
        raise ValueError("Duplicate catalog paths")
    for path in paths:
        target_for(path)
    seen = {}
    failed = 0
    imported = 0
    for item in items:
        path = item["path"]
        if args.skip_maps and path.startswith("maps/"):
            continue
        if item.get("publish") is not True:
            print("REVIEW " + path + " (publication not approved)")
            continue
        target = target_for(path)
        temp = target.with_suffix(".jpg.part")
        try:
            exists = target.is_file()
            if exists:
                data = target.read_bytes()
                sha = item.get("sha1")
            else:
                url, sha = resolve(item)
                data = fetch(url, LIMIT)
            digest = validate(data, sha)
            if digest in seen:
                raise ValueError("Duplicate content: " + seen[digest])
            seen[digest] = path
            if not exists:
                target.parent.mkdir(parents=True, exist_ok=True)
                temp.write_bytes(data)
                temp.replace(target)
                imported += 1
            if args.stage:
                subprocess.run(["git", "add", "--", str(target)], check=True)
            item["status"] = "downloaded"
            item["sha256"] = digest
            item["sha1"] = hashlib.sha1(data).hexdigest()
            item["bytes"] = len(data)
            print(f"OK {path} ({len(data)} bytes; SHA256 {digest})")
        except Exception as exc:
            failed += 1
            temp.unlink(missing_ok=True)
            print(f"FAILED {path}: {exc}", file=sys.stderr)
    if args.stage:
        CATALOG.write_text(json.dumps(items, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        subprocess.run(["git", "add", "--", str(CATALOG)], check=True)
    print(f"SUMMARY: {imported} new files, {failed} failed")
    return 1 if failed else 0

if __name__ == "__main__":
    sys.exit(main())
