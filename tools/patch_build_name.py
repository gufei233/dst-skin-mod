"""Patch the internal build name of a dynamic animation zip's `build.bin`.

The `.zip` files copied out of the official databundles declare the official build name
inside `build.bin`. The mod references those builds with a `custom_` prefix, and a `.zip`
whose internal name does not match the runtime build name can fail to render. `.dyn` files
store no build name and need no patching.

`build.bin` layout: magic `BILD`, then at offset 0x10 a 4-byte little-endian name length,
then the ASCII build name at 0x14.

Usage (on Windows use `python`, not `python3` -- `python3` often maps to the Microsoft Store
stub and exits 49):

    python tools/patch_build_name.py <source.zip> <output.zip> <new_build_name>

Example:

    python tools/patch_build_name.py \
        _tmp/wagdrone_rolling_fire.zip \
        anim/dynamic/custom_wagdrone_rolling_fire.zip \
        custom_wagdrone_rolling_fire
"""

import io
import os
import struct
import sys
import zipfile


def read_build_name(data, label="build.bin"):
    """Return `(old_name_str, old_len)` from raw `build.bin` bytes."""
    if len(data) < 0x14 or bytes(data[:4]) != b"BILD":
        raise ValueError("invalid BILD magic in %s: %r" % (label, bytes(data[:4])))
    old_len = struct.unpack_from("<I", data, 0x10)[0]
    if old_len < 1 or len(data) < 0x14 + old_len:
        raise ValueError("build name length exceeds file size in %s" % label)
    old_name = bytes(data[0x14:0x14 + old_len]).decode("ascii", "replace")
    return old_name, old_len


def patch_build_bin(data, new_name_text, label="build.bin"):
    """Return `(old_name_str, patched_bytes)` with internal build name replaced."""
    old_name, old_len = read_build_name(data, label=label)
    new_name = new_name_text.encode("ascii")
    patched = (
        bytes(data[:0x10])
        + struct.pack("<I", len(new_name))
        + new_name
        + bytes(data[0x14 + old_len:])
    )
    return old_name, patched


def patch_zip_bytes(zip_bytes, new_name_text, label="<zip>"):
    """Patch `build.bin` inside an in-memory zip; return `(old_name_str, patched_zip_bytes)`."""
    out_buf = io.BytesIO()
    with zipfile.ZipFile(io.BytesIO(zip_bytes), "r") as zin:
        if "build.bin" not in zin.namelist():
            raise ValueError("build.bin not found in %s: %s" % (label, zin.namelist()))
        old_name, patched_bin = patch_build_bin(zin.read("build.bin"), new_name_text, label=label)
        with zipfile.ZipFile(out_buf, "w", zipfile.ZIP_DEFLATED) as zout:
            for item in zin.infolist():
                if item.filename == "build.bin":
                    zout.writestr(item, patched_bin)
                else:
                    zout.writestr(item, zin.read(item.filename))
    return old_name, out_buf.getvalue()


def main(argv):
    if len(argv) != 4:
        print(__doc__)
        return 2

    src_zip, out_zip, new_name_text = argv[1], argv[2], argv[3]
    with open(src_zip, "rb") as f:
        src_bytes = f.read()

    try:
        old_name, patched_zip = patch_zip_bytes(src_bytes, new_name_text, label=src_zip)
    except ValueError as exc:
        raise SystemExit(str(exc))

    print("old internal name: %s" % old_name)
    with open(out_zip, "wb") as f:
        f.write(patched_zip)

    print("new internal name: %s" % new_name_text)
    print("wrote %s (%d bytes)" % (out_zip, os.path.getsize(out_zip)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
