#!/usr/bin/env python3
"""Validate the bbms image metadata and (optionally) the offline archive.

Checks:
  * images/bbms/manifest.json and config.json hashes against image-meta.json
  * config labels, entrypoint, environment, healthcheck
  * binary bin/bbms.gz hash equals binary_sha256
  * when dist/parts are present: reassembles in memory, verifies every layer diff_id and the archive sha256
"""
from __future__ import annotations

import gzip
import hashlib
import io
import json
import sys
import tarfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
IMG = ROOT / "images" / "bbms"
DIST = ROOT / "dist"
ARCHIVE_NAME = "bbms-v1.10.0-amd64.tar.gz"


def sha(b: bytes) -> str:
    return hashlib.sha256(b).hexdigest()


def main() -> int:
    meta = json.loads((IMG / "image-meta.json").read_text(encoding="utf-8"))
    manifest = json.loads((IMG / "manifest.json").read_text(encoding="utf-8"))
    cfg = json.loads((IMG / "config.json").read_text(encoding="utf-8"))
    assert "sha256:" + sha((IMG / "manifest.json").read_bytes()) == meta["manifest_digest"], "manifest digest mismatch"
    assert "sha256:" + sha((IMG / "config.json").read_bytes()) == meta["config_digest"], "config digest mismatch"
    assert manifest["config"]["digest"] == meta["config_digest"]
    assert manifest["config"]["size"] == (IMG / "config.json").stat().st_size
    assert cfg["architecture"] == "amd64" and cfg["os"] == "linux"
    assert cfg["config"]["Labels"]["org.opencontainers.image.title"] == "bbms"
    assert cfg["config"]["Entrypoint"] == ["/app/entrypoint.sh"]
    assert "SERVER_NAME=bbms" in cfg["config"]["Env"]
    assert "DATA_DIR=/app/data" in cfg["config"]["Env"]
    assert cfg["config"]["Healthcheck"]["Test"] == ["CMD", "/app/bbms", "healthcheck"]
    assert cfg["config"]["User"] == "1000:1000"
    assert cfg["config"]["ExposedPorts"] == {"8961/tcp": {}}
    assert len(manifest["layers"]) == len(cfg["rootfs"]["diff_ids"])
    print("metadata OK:", meta["manifest_digest"], "config", meta["config_digest"], "layers", len(manifest["layers"]))

    # binary
    bin_gz = ROOT / "bin" / "bbms.gz"
    if bin_gz.exists():
        raw = gzip.decompress(bin_gz.read_bytes())
        assert "sha256:" + sha(raw) == meta["binary_sha256"], "binary hash mismatch"
        print("binary OK:", meta["binary_sha256"], len(raw), "bytes")

    # archive parts
    parts = sorted((DIST / "parts").glob(ARCHIVE_NAME + ".part-*"))
    if parts:
        data = b"".join(p.read_bytes() for p in parts)
        assert meta["archive"]["size"] == len(data), ("archive size", len(data), meta["archive"]["size"])
        assert meta["archive"]["sha256"] == sha(data), "archive hash mismatch"
        print("archive reassembled and sha256 OK:", meta["archive"]["sha256"], len(data), "bytes")
        with tarfile.open(fileobj=io.BytesIO(data), mode="r:gz") as tf:
            m = json.loads(tf.extractfile("manifest.json").read())
            entry = m[0]
            assert len(entry["Layers"]) == len(cfg["rootfs"]["diff_ids"])
            wanted = [d.split(":", 1)[1] for d in cfg["rootfs"]["diff_ids"]]
            for i, (lname, d) in enumerate(zip(entry["Layers"], wanted)):
                layer = tf.extractfile(lname).read()
                assert sha(layer) == d, ("diff_id mismatch", i)
            print("all", len(wanted), "layer diff_ids in archive OK")
            # inspect the merged application files
            found = {}
            for lname in entry["Layers"]:
                raw_layer = tf.extractfile(lname).read()
                with tarfile.open(fileobj=io.BytesIO(raw_layer), mode="r:") as lt:
                    for mi in lt:
                        nm = mi.name.lstrip("./")
                        if nm in ("app/bbms", "app/entrypoint.sh", "app/migrations"):
                            found[nm] = (mi.size, mi.mode)
                            if nm == "app/bbms":
                                assert "sha256:" + sha(lt.extractfile(mi).read()) == meta["binary_sha256"]
                            if nm == "app/entrypoint.sh":
                                entrypoint_text = lt.extractfile(mi).read().decode()
            assert "app/bbms" in found and "app/entrypoint.sh" in found and "app/migrations" in found
            assert 'exec /app/bbms "$@"' in entrypoint_text
            print("runtime layout OK:", found)
    print("ALL CHECKS PASSED")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
