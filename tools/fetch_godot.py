#!/usr/bin/env python3
"""Rush of Power v0.1.0 - Godot toolchain fetcher.

Downloads the pinned Godot editor for Linux and installs ONLY the Linux
x86_64 release export template. The official template bundle is ~1.3 GB;
this script reads the bundle's zip index with HTTP range requests and pulls
just the one file the Batocera/Linux build needs (~70 MB).

Usage:
    python3 tools/fetch_godot.py [--dest DIR]

After it finishes:
    DIR/Godot_v<ver>-stable_linux.x86_64          (the editor, used headless)
    ~/.local/share/godot/export_templates/<ver>.stable/linux_release.x86_64
"""
import argparse
import io
import os
import shutil
import stat
import struct
import sys
import urllib.request
import zipfile
import zlib

GODOT_VERSION = "4.7.1"
BASE = f"https://github.com/godotengine/godot/releases/download/{GODOT_VERSION}-stable"
EDITOR_ZIP = f"Godot_v{GODOT_VERSION}-stable_linux.x86_64.zip"
TEMPLATES = f"Godot_v{GODOT_VERSION}-stable_export_templates.tpz"
WANTED = "templates/linux_release.x86_64"


def http_get(url, start=None, end=None):
    headers = {"User-Agent": "rush-of-power-build"}
    if start is not None:
        headers["Range"] = f"bytes={start}-{end}"
    req = urllib.request.Request(url, headers=headers)
    with urllib.request.urlopen(req, timeout=300) as resp:
        return resp.read()


def remote_size(url):
    req = urllib.request.Request(url, method="HEAD", headers={"User-Agent": "rush-of-power-build"})
    with urllib.request.urlopen(req, timeout=60) as resp:
        return int(resp.headers["Content-Length"])


def fetch_template(dest_file):
    url = f"{BASE}/{TEMPLATES}"
    size = remote_size(url)
    tail = http_get(url, size - 65536, size - 1)
    eocd = tail.rfind(b"PK\x05\x06")
    if eocd < 0:
        sys.exit("Could not find the zip index in the template bundle.")
    _, _, _, _, count, cd_size, cd_off, _ = struct.unpack_from("<IHHHHIIH", tail, eocd)
    cdir = http_get(url, cd_off, cd_off + cd_size - 1)
    pos = 0
    for _ in range(count):
        (sig, _vm, _vn, _flags, method, _t, _d, crc, csize, usize,
         nlen, xlen, clen, _dn, _ia, _ea, loff) = struct.unpack_from("<IHHHHHHIIIHHHHHII", cdir, pos)
        name = cdir[pos + 46:pos + 46 + nlen].decode("utf-8")
        pos += 46 + nlen + xlen + clen
        if name != WANTED:
            continue
        head = http_get(url, loff, loff + 29)
        lnlen, lxlen = struct.unpack_from("<HH", head, 26)
        data_start = loff + 30 + lnlen + lxlen
        print(f"Downloading {name} ({csize / 1e6:.1f} MB compressed)...")
        blob = http_get(url, data_start, data_start + csize - 1)
        if method == 0:
            raw = blob
        elif method == 8:
            raw = zlib.decompress(blob, -15)
        else:
            sys.exit(f"Unsupported compression method {method}.")
        if zlib.crc32(raw) & 0xFFFFFFFF != crc or len(raw) != usize:
            sys.exit("Template download failed its checksum - please retry.")
        os.makedirs(os.path.dirname(dest_file), exist_ok=True)
        with open(dest_file, "wb") as fh:
            fh.write(raw)
        os.chmod(dest_file, os.stat(dest_file).st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)
        return
    sys.exit(f"{WANTED} was not found in the template bundle.")


def fetch_editor(dest_dir):
    target = os.path.join(dest_dir, f"Godot_v{GODOT_VERSION}-stable_linux.x86_64")
    if os.path.exists(target):
        print(f"Editor already present: {target}")
        return target
    print(f"Downloading Godot {GODOT_VERSION} editor...")
    blob = http_get(f"{BASE}/{EDITOR_ZIP}")
    with zipfile.ZipFile(io.BytesIO(blob)) as zf:
        member = zf.namelist()[0]
        with zf.open(member) as src, open(target, "wb") as dst:
            shutil.copyfileobj(src, dst)
    os.chmod(target, os.stat(target).st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)
    return target


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--dest", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "build", "godot"),
                    help="where to put the Godot editor (default: build/godot)")
    args = ap.parse_args()
    os.makedirs(args.dest, exist_ok=True)
    editor = fetch_editor(os.path.abspath(args.dest))
    tdir = os.path.join(os.path.expanduser("~"), ".local", "share", "godot", "export_templates",
                        f"{GODOT_VERSION}.stable")
    tfile = os.path.join(tdir, "linux_release.x86_64")
    if os.path.exists(tfile):
        print(f"Template already installed: {tfile}")
    else:
        fetch_template(tfile)
        with open(os.path.join(tdir, "version.txt"), "w") as fh:
            fh.write(f"{GODOT_VERSION}.stable")
    print(f"GODOT={editor}")


if __name__ == "__main__":
    main()
