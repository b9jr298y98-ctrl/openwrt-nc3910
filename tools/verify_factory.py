#!/usr/bin/env python3
"""Check an NC-3910 ZNBG factory container. This is not a boot compatibility test."""
import argparse
import hashlib
import json
from pathlib import Path
import struct
import zlib

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("image", type=Path)
args = parser.parse_args()
data = args.image.read_bytes()
if not 100 < len(data) <= 108544 * 1024 + 60:
    raise SystemExit("Unexpected factory image size")
magic, device, version, crc = struct.unpack("<4sI48sI", data[-60:])
if magic != b"ZNBG" or device != 0xC03910:
    raise SystemExit(f"Wrong signature/device: {magic!r} {device:#x}")
actual = (~zlib.crc32(data[:-60])) & 0xFFFFFFFF
if crc != actual:
    raise SystemExit(f"CRC mismatch: stored {crc:#x}, computed {actual:#x}")
fit_magic, fit_size = struct.unpack_from(">II", data)
if fit_magic != 0xD00DFEED or not 40 <= fit_size < len(data) - 60:
    raise SystemExit("Missing or invalid FIT header")
print(json.dumps({"file": args.image.name, "bytes": len(data),
                  "device_id": hex(device), "version": version.split(b"\0")[0].decode(),
                  "crc32": hex(crc), "sha256": hashlib.sha256(data).hexdigest(),
                  "container_checks": "passed", "boot_test": "not performed"}, indent=2))
