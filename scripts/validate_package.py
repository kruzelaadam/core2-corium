#!/usr/bin/env python3
"""Check an Explorer OTA zip against the watch's Application rules."""
import argparse
import json
import struct
import sys
import zipfile
import zlib
from pathlib import Path

RESIDUE = 558161692
MAGIC = 0xDA11C10C
APP_BASE = 0x12000


def crc32(data: bytes) -> int:
    return zlib.crc32(data) & 0xFFFFFFFF


def u32(data: bytes, off: int) -> int:
    return struct.unpack_from("<I", data, off)[0]


def main() -> int:
    p = argparse.ArgumentParser()
    p.add_argument("package", type=Path)
    p.add_argument("--base", required=True, type=Path)
    args = p.parse_args()

    with zipfile.ZipFile(args.base) as src, zipfile.ZipFile(args.package) as pkg:
        base_desc = json.loads(src.read("firmwareDescription.json"))
        desc = json.loads(pkg.read("firmwareDescription.json"))
        base_app = next(item for item in base_desc["firmwares"] if item["type"] == 2)
        base_blob = src.read(base_app["filename"])
        names = [i.filename for i in pkg.infolist()]
        expected = [item["filename"] for item in desc["firmwares"]] + ["firmwareDescription.json"]
        if names != expected:
            print(f"zip order {names} != json order {expected}", file=sys.stderr)
            return 1
        if desc["meta"]["file_count"] != 4:
            print("file_count != 4", file=sys.stderr)
            return 1

        by_type = {}
        for item in desc["firmwares"]:
            blob = pkg.read(item["filename"])
            info = pkg.getinfo(item["filename"])
            got = crc32(blob)
            print(f"part type={item['type']} size={len(blob)} crc32={got}")
            if len(blob) != item["size"] or got != item["crc32"]:
                print(f"json size/crc != zip entry for type {item['type']}", file=sys.stderr)
                return 1
            if info.file_size != len(blob) or info.CRC != got:
                print(f"zip header size/crc != entry bytes for type {item['type']}", file=sys.stderr)
                return 1
            by_type[item["type"]] = (item, blob)

        for item in base_desc["firmwares"]:
            if item["type"] == 2:
                continue
            if src.read(item["filename"]) != by_type[item["type"]][1]:
                print(f"type {item['type']} differs from the base package", file=sys.stderr)
                return 1

        item, app = by_type[2]
        if len(app) == len(base_blob):
            print(f"application length {len(app)} is unchanged; the watch will not read it", file=sys.stderr)
            return 1
        if u32(app, 0x1C) != MAGIC or u32(app, 0x28) != MAGIC:
            print("epson magic missing", file=sys.stderr)
            return 1
        if u32(app, 0x20) != APP_BASE or u32(app, 0x34) != u32(base_blob, 0x34):
            print("load address or version word +0x34 changed", file=sys.stderr)
            return 1
        if u32(app, 0x24) != APP_BASE + len(app) - 4:
            print("+0x24 is not base + length - 4", file=sys.stderr)
            return 1
        if app[-4:] != crc32(app[:-4]).to_bytes(4, "little") or crc32(app) != RESIDUE:
            print("trailer is not a seal of the whole file", file=sys.stderr)
            return 1
        if item["version"] == base_app["version"] or desc["meta"]["package_version"] == base_desc["meta"]["package_version"]:
            print("offer version is not newer than the base package", file=sys.stderr)
            return 1

    print("ok")
    return 0


if __name__ == "__main__":
    sys.exit(main())
