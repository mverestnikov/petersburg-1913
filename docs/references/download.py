#!/usr/bin/env python3
"""Download catalogued historical JPEG references; no automatic git writes."""
import argparse
import hashlib
import json
from pathlib import Path
import sys
import urllib.request

ROOT = Path(__file__).resolve().parent

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--skip-maps", action="store_true")
    args = parser.parse_args()
    failed = 0
    for item in json.loads((ROOT / "sources.json").read_text(encoding="utf-8")):
        if args.skip_maps and item["path"].startswith("maps/"):
            continue
        target = ROOT / item["path"]
        temp = target.with_suffix(target.suffix + ".part")
        try:
            if target.exists():
                data = target.read_bytes()
            else:
                request = urllib.request.Request(
                    item["url"],
                    headers={"User-Agent": "Petersburg1913HistoricalReference/1.0 (https://github.com/mverestnikov/petersburg-1913)"}
                )
                with urllib.request.urlopen(request, timeout=90) as response:
                    data = response.read(64 * 1024 * 1024 + 1)
            if len(data) > 64 * 1024 * 1024:
                raise ValueError("File exceeds size limit")
            if not data.startswith(b"\xff\xd8") or not data.endswith(b"\xff\xd9"):
                raise ValueError("Not a complete JPEG")
            if item.get("sha1") and hashlib.sha1(data).hexdigest() != item["sha1"]:
                raise ValueError("Source checksum mismatch")
            if not target.exists():
                target.parent.mkdir(parents=True, exist_ok=True)
                temp.write_bytes(data)
                temp.replace(target)
            print(f"OK {item['path']} ({len(data)} bytes; SHA256 {hashlib.sha256(data).hexdigest()})")
        except Exception as exc:
            failed += 1
            if temp.exists():
                temp.unlink()
            print(f"FAILED {item['path']}: {exc}", file=sys.stderr)
    return 1 if failed else 0

if __name__ == "__main__":
    sys.exit(main())
