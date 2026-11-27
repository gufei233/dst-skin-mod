"""Sync and drift-check DST dynamic animation assets without external `7z` or scratch files.

Modes:
  1. Check official animation assets updated since the last sync:
       python tools/sync_skin_assets.py --check-updated [--since YYYY-MM-DD]
     If `--since` is omitted, reads `Last checked: YYYY-MM-DD` from `AI_UPDATE_GUIDE.md`.

  2. Extract, patch (`build.bin` -> `custom_<name>`), and copy `.zip`/`.dyn` pairs:
       python tools/sync_skin_assets.py sync <name1> [<name2> ...]
     Supports `--dry-run`, `--zip-only`, `--dyn-only`.

On Windows, invoke with `python` (not `python3`).
"""

import argparse
import datetime
import io
import os
import re
import shutil
import struct
import sys
import zipfile

sys.dont_write_bytecode = True

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

from patch_build_name import patch_zip_bytes  # noqa: E402

DEFAULT_ANIM_ZIP = r"F:\SteamLibrary\steamapps\common\Don't Starve Together\data\databundles\anim_dynamic.zip"
DEFAULT_DYN_DIR = r"F:\SteamLibrary\steamapps\common\Don't Starve Together\data\anim\dynamic"


def default_mod_root():
    return os.path.dirname(SCRIPT_DIR)


def read_last_checked_date(mod_root):
    guide_path = os.path.join(mod_root, "AI_UPDATE_GUIDE.md")
    if os.path.exists(guide_path):
        with open(guide_path, "r", encoding="utf-8", errors="replace") as f:
            m = re.search(r"(?m)^Last checked:\s*(\d{4}-\d{2}-\d{2})\s*$", f.read())
            if m:
                return datetime.datetime.strptime(m.group(1), "%Y-%m-%d")
    return datetime.datetime(2000, 1, 1)


def zip_payload_signature(zip_bytes):
    """Return dict of zip entry -> bytes with `build.bin` internal build name normalized out."""
    out = {}
    with zipfile.ZipFile(io.BytesIO(zip_bytes), "r") as zf:
        for name in sorted(zf.namelist()):
            data = zf.read(name)
            if name == "build.bin" and len(data) >= 0x14 and data[:4] == b"BILD":
                old_len = struct.unpack_from("<I", data, 0x10)[0]
                data = data[:0x10] + b"<BUILD_NAME>" + data[0x14 + old_len:]
            out[name] = data
    return out


def check_updated(anim_zip, dyn_dir, mod_root, since_str):
    cutoff = (
        datetime.datetime.strptime(since_str, "%Y-%m-%d")
        if since_str
        else read_last_checked_date(mod_root)
    )
    mod_dyn_dir = os.path.join(mod_root, "anim", "dynamic")
    print("Checking official dynamic assets newer than %s ..." % cutoff.strftime("%Y-%m-%d"))

    outdated_zips = []
    outdated_dyns = []

    with zipfile.ZipFile(anim_zip, "r") as az:
        for info in sorted(az.infolist(), key=lambda i: i.filename):
            if not info.filename.startswith("anim/dynamic/") or not info.filename.endswith(".zip"):
                continue
            dt = datetime.datetime(*info.date_time)
            if dt < cutoff:
                continue
            stem = os.path.basename(info.filename)[:-4]
            mod_zip = os.path.join(mod_dyn_dir, "custom_" + stem + ".zip")
            if not os.path.exists(mod_zip):
                continue
            off_sig = zip_payload_signature(az.read(info.filename))
            with open(mod_zip, "rb") as f:
                mod_sig = zip_payload_signature(f.read())
            if off_sig != mod_sig:
                outdated_zips.append((stem, dt.strftime("%Y-%m-%d %H:%M:%S")))

    for fname in sorted(os.listdir(dyn_dir)):
        if not fname.endswith(".dyn"):
            continue
        off_path = os.path.join(dyn_dir, fname)
        mt = datetime.datetime.fromtimestamp(os.path.getmtime(off_path))
        if mt < cutoff:
            continue
        stem = fname[:-4]
        mod_dyn = os.path.join(mod_dyn_dir, "custom_" + fname)
        if not os.path.exists(mod_dyn):
            continue
        with open(off_path, "rb") as f1, open(mod_dyn, "rb") as f2:
            if f1.read() != f2.read():
                outdated_dyns.append((stem, mt.strftime("%Y-%m-%d %H:%M:%S")))

    print("OUTDATED_EXISTING_ZIPS=%d" % len(outdated_zips))
    for stem, ts in outdated_zips:
        print("  [ZIP] %s (official %s)" % (stem, ts))

    print("OUTDATED_EXISTING_DYNS=%d" % len(outdated_dyns))
    for stem, ts in outdated_dyns:
        print("  [DYN] %s (official %s)" % (stem, ts))

    if outdated_zips or outdated_dyns:
        all_stems = sorted({s for s, _ in outdated_zips} | {s for s, _ in outdated_dyns})
        print("\nSuggested refresh command:")
        print("  python tools/sync_skin_assets.py sync %s" % " ".join(all_stems))
        return 1

    print("ASSETS_UP_TO_DATE")
    return 0


def sync_assets(names, anim_zip, dyn_dir, mod_root, zip_only=False, dyn_only=False, dry_run=False):
    mod_dyn_dir = os.path.join(mod_root, "anim", "dynamic")
    os.makedirs(mod_dyn_dir, exist_ok=True)

    cleaned = [n[7:] if n.startswith("custom_") else n for n in names]

    with zipfile.ZipFile(anim_zip, "r") as az:
        az_names = set(az.namelist())
        for stem in cleaned:
            custom_stem = "custom_" + stem
            if not dyn_only:
                entry = "anim/dynamic/%s.zip" % stem
                if entry not in az_names:
                    raise SystemExit("Entry not found in %s: %s" % (anim_zip, entry))
                old_name, patched_bytes = patch_zip_bytes(az.read(entry), custom_stem, label=entry)
                out_zip = os.path.join(mod_dyn_dir, custom_stem + ".zip")
                if dry_run:
                    print("[DRY-RUN ZIP] %s -> %s (%s -> %s, %d bytes)" % (entry, out_zip, old_name, custom_stem, len(patched_bytes)))
                else:
                    with open(out_zip, "wb") as f:
                        f.write(patched_bytes)
                    print("[ZIP] %s (%s -> %s, %d bytes)" % (out_zip, old_name, custom_stem, len(patched_bytes)))

            if not zip_only:
                src_dyn = os.path.join(dyn_dir, stem + ".dyn")
                if not os.path.exists(src_dyn):
                    raise SystemExit("Official .dyn not found: %s" % src_dyn)
                out_dyn = os.path.join(mod_dyn_dir, custom_stem + ".dyn")
                if dry_run:
                    print("[DRY-RUN DYN] %s -> %s (%d bytes)" % (src_dyn, out_dyn, os.path.getsize(src_dyn)))
                else:
                    shutil.copy2(src_dyn, out_dyn)
                    print("[DYN] %s (%d bytes)" % (out_dyn, os.path.getsize(out_dyn)))
    return 0


def main(argv):
    parser = argparse.ArgumentParser(description="Sync and drift-check DST skin dynamic assets.")
    parser.add_argument("--anim-zip", default=DEFAULT_ANIM_ZIP, help="Path to official anim_dynamic.zip")
    parser.add_argument("--dyn-dir", default=DEFAULT_DYN_DIR, help="Path to official data/anim/dynamic directory")
    parser.add_argument("--mod-root", default=default_mod_root(), help="Path to mod repository root")
    parser.add_argument("--check-updated", action="store_true", help="Report existing custom assets outdated vs official")
    parser.add_argument("--since", default="", help="Cutoff date YYYY-MM-DD for --check-updated (default: Last checked in AI_UPDATE_GUIDE.md)")

    sub = parser.add_subparsers(dest="command")
    p_sync = sub.add_parser("sync", help="Extract, patch, and copy dynamic assets for official skin names")
    p_sync.add_argument("names", nargs="+", help="Official (or custom_-prefixed) skin asset stems")
    p_sync.add_argument("--zip-only", action="store_true", help="Only extract and patch .zip files")
    p_sync.add_argument("--dyn-only", action="store_true", help="Only copy .dyn files")
    p_sync.add_argument("--dry-run", action="store_true", help="Preview operations without writing files")

    args = parser.parse_args(argv[1:])

    if args.check_updated:
        return check_updated(args.anim_zip, args.dyn_dir, args.mod_root, args.since)
    if args.command == "sync":
        if args.zip_only and args.dyn_only:
            raise SystemExit("Cannot combine --zip-only and --dyn-only")
        return sync_assets(
            args.names,
            args.anim_zip,
            args.dyn_dir,
            args.mod_root,
            zip_only=args.zip_only,
            dyn_only=args.dyn_only,
            dry_run=args.dry_run,
        )

    parser.print_help()
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
