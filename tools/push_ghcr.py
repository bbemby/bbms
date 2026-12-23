#!/usr/bin/env python3
"""Push the bbms OCI image to GitHub Container Registry (stdlib only).

Usage: python tools/push_ghcr.py [--repo bbemby/bbms]
Environment: BBMS_GH_TOKEN and optionally BBMS_GH_USER (defaults to token owner lookup).
"""
from __future__ import annotations
import base64, hashlib, json, os, sys, time, urllib.error, urllib.parse, urllib.request
from pathlib import Path

sys.stdout.reconfigure(encoding='utf-8')
ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / 'images' / 'bbms'
REG = 'https://ghcr.io'
REPO = 'bbemby/bbms'
if '--repo' in sys.argv:
    REPO = sys.argv[sys.argv.index('--repo') + 1]
TOKEN = os.environ.get('BBMS_GH_TOKEN', '').strip()
if not TOKEN:
    raise SystemExit('set BBMS_GH_TOKEN to a GitHub token with write:packages')

def raw(method, url, data=None, headers=None, timeout=120):
    req = urllib.request.Request(url, data=data, headers=headers or {}, method=method)
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            return r.status, {k.lower(): v for k, v in r.headers.items()}, r.read()
    except urllib.error.HTTPError as e:
        return e.code, {k.lower(): v for k, v in e.headers.items()}, e.read()

def get_token(user):
    basic = base64.b64encode((user + ':' + TOKEN).encode()).decode()
    scope = urllib.parse.quote(f'repository:{REPO}:pull,push', safe='')
    st, h, b = raw('GET', f'{REG}/token?service=ghcr.io&scope={scope}', headers={'Authorization': 'Basic ' + basic, 'User-Agent': 'bbms-publisher'})
    if st != 200:
        raise SystemExit(f'GHCR token failed {st}: {b[:300]!r}')
    j = json.loads(b)
    return j.get('token') or j.get('access_token')

def main():
    meta = json.loads((OUT / 'image-meta.json').read_text(encoding='utf-8'))
    manifest_bytes = (OUT / 'manifest.json').read_bytes()
    config_bytes = (OUT / 'config.json').read_bytes()
    assert 'sha256:' + hashlib.sha256(manifest_bytes).hexdigest() == meta['manifest_digest']
    assert 'sha256:' + hashlib.sha256(config_bytes).hexdigest() == meta['config_digest']
    user = os.environ.get('BBMS_GH_USER', 'bbemby')
    tok = get_token(user)
    auth = {'Authorization': 'Bearer ' + tok, 'User-Agent': 'bbms-publisher'}
    blobs = [(l['digest'], OUT / l['path']) for l in meta['layers']]
    blobs.append((meta['config_digest'], OUT / 'config.json'))
    for i, (digest, path) in enumerate(blobs, 1):
        st, h, b = raw('HEAD', f'{REG}/v2/{REPO}/blobs/{digest}', headers=auth, timeout=120)
        if st == 200:
            print(f'[{i}/{len(blobs)}] exists {digest[:24]}...', flush=True)
            continue
        if st != 404:
            raise SystemExit(f'HEAD unexpected {st}: {b[:300]!r}')
        data = path.read_bytes()
        print(f'[{i}/{len(blobs)}] uploading {path.name} ({len(data)} bytes)', flush=True)
        st, h, b = raw('POST', f'{REG}/v2/{REPO}/blobs/uploads/', data=b'', headers={**auth, 'Content-Length': '0'}, timeout=120)
        if st != 202 or not h.get('location'):
            raise SystemExit(f'upload initiation failed {st}: {b[:300]!r}')
        put_url = urllib.parse.urljoin(REG, h['location'])
        put_url += ('&' if '?' in put_url else '?') + urllib.parse.urlencode({'digest': digest})
        st, h, b = raw('PUT', put_url, data=data, headers={**auth, 'Content-Type': 'application/octet-stream', 'Content-Length': str(len(data))}, timeout=1800)
        if st not in (201, 202):
            raise SystemExit(f'upload failed {st}: {b[:300]!r}')
    for tag in ('v1.10.0', 'latest'):
        st, h, b = raw('PUT', f'{REG}/v2/{REPO}/manifests/{tag}', data=manifest_bytes, headers={**auth, 'Content-Type': 'application/vnd.oci.image.manifest.v1+json'}, timeout=300)
        print('manifest', tag, st, h.get('docker-content-digest'), flush=True)
        if st not in (200, 201):
            raise SystemExit(1)

if __name__ == '__main__':
    main()
