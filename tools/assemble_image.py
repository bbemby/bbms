#!/usr/bin/env python3
"""Reassemble the offline docker-load image archive from dist/parts/*.part-NN.

Usage: python tools/assemble_image.py [--root .]
The resulting archive is written to dist/bbms-v1.10.0-amd64.tar.gz and checked
against dist/bbms-v1.10.0-amd64.tar.gz.sha256.
"""
from __future__ import annotations

import argparse
import hashlib
import sys
from pathlib import Path

ARCHIVE_NAME = "bbms-v1.10.0-amd64.tar.gz"


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--root", default=".", help="repository root (default: current directory)")
    args = ap.parse_args()
    root = Path(args.root).resolve()
    parts_dir = root / "dist" / "parts"
    parts = sorted(parts_dir.glob(ARCHIVE_NAME + ".part-*"))
    if not parts:
        raise SystemExit(f"no parts found in {parts_dir}")
    expected = {}
    sums = parts_dir / "SHA256SUMS.txt"
    if sums.exists():
        for line in sums.read_text(encoding="utf-8").splitlines():
            line = line.strip()
            if line:
                digest, name = line.split(None, 1)
                expected[name.strip()] = digest.strip()
    out = root / "dist" / ARCHIVE_NAME
    h = hashlib.sha256()
    with out.open("wb") as dst:
        for i, p in enumerate(parts):
            want_name = f"{ARCHIVE_NAME}.part-{i:02d}"
            if p.name != want_name:
                raise SystemExit(f"unexpected part sequence: {p.name} (wanted {want_name})")
            data = p.read_bytes()
            if p.name in expected and hashlib.sha256(data).hexdigest() != expected[p.name]:
                raise SystemExit(f"part checksum mismatch: {p.name}")
            dst.write(data)
            h.update(data)
    digest = h.hexdigest()
    sumfile = root / "dist" / (ARCHIVE_NAME + ".sha256")
    wanted = None
    if sumfile.exists():
        wanted = sumfile.read_text(encoding="utf-8").split()[0].strip()
    if wanted and digest != wanted:
        out.unlink(missing_ok=True)
        raise SystemExit(f"final checksum mismatch: {digest} != {wanted}")
    print(f"wrote {out} ({out.stat().st_size} bytes)")
    print(f"sha256 {digest}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
