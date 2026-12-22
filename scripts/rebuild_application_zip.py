#!/usr/bin/env python3
"""Repackage an Explorer OTA zip with a new Application image.

The Application file is stored as given. This script does not patch the
image, append a suffix, or rewrite the version word. Seal the image first;
--no-seal is the required path for an already sealed file.
"""
import argparse
import json
import sys
import zipfile
import zlib
from pathlib import Path

RESIDUE = 558161692


def crc32(data: bytes) -> int:
    return zlib.crc32(data) & 0xFFFFFFFF


def load_json(blob: bytes) -> dict:
    return json.loads(blob.decode("utf-8"))


def dump_json(desc: dict) -> bytes:
    return (json.dumps(desc, indent=2) + "\n").encode("utf-8")


def main() -> int:
    p = argparse.ArgumentParser()
    p.add_argument("--base", required=True, type=Path)
    p.add_argument("--app", required=True, type=Path)
    p.add_argument("--out", required=True, type=Path)
    p.add_argument("--offer-version", required=True)
    p.add_argument("--no-seal", action="store_true")
    p.add_argument("--after-trailer", type=int, default=0)
    args = p.parse_args()

    if args.after_trailer:
        print("refusing --after-trailer: bytes after the CRC trailer fail BL1", file=sys.stderr)
        return 2
    if not args.no_seal:
        print("refusing to seal here: pass an already sealed Application with --no-seal", file=sys.stderr)
        return 2

    app = args.app.read_bytes()
    if crc32(app) != RESIDUE:
        print(f"application is not sealed: crc32={crc32(app)}", file=sys.stderr)
        return 2
    if len(app) < 8 or app[-4:] != crc32(app[:-4]).to_bytes(4, "little"):
        print("trailer is not crc32 of the preceding bytes", file=sys.stderr)
        return 2

    with zipfile.ZipFile(args.base) as src:
        desc = load_json(src.read("firmwareDescription.json"))
        parts = {item["filename"]: src.read(item["filename"]) for item in desc["firmwares"]}

    offered = None
    for item in desc["firmwares"]:
        if item["type"] == 2:
            offered = item
            break
    if offered is None:
        print("base zip has no type 2 part", file=sys.stderr)
        return 2

    old_name = offered["filename"]
    parts.pop(old_name, None)
    offered["version"] = args.offer_version
    offered["size"] = len(app)
    offered["crc32"] = crc32(app)
    parts[old_name] = app
    desc["meta"]["package_version"] = args.offer_version
    desc["meta"]["file_count"] = len(desc["firmwares"])

    args.out.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(args.out, "w", compression=zipfile.ZIP_DEFLATED) as dst:
        for item in desc["firmwares"]:
            dst.writestr(item["filename"], parts[item["filename"]])
        dst.writestr("firmwareDescription.json", dump_json(desc))

    print(f"wrote {args.out}")
    print(f"part type=2 size={len(app)} crc32={crc32(app)} version={args.offer_version}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
