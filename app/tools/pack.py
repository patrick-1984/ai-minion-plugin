#!/usr/bin/env python3
"""Pack app/bundle/ into app/minion-app.mcpb, byte for byte the same on every
machine: a fixed file list and order, stored (not compressed), fixed dates and
modes. "--check" fails when the committed bundle differs from a fresh pack.

Usage: python3 app/tools/pack.py [--check]
"""
import io
import sys
import zipfile
from pathlib import Path

APP = Path(__file__).resolve().parent.parent
BUNDLE = APP / "bundle"
OUT = APP / "minion-app.mcpb"
FILES = [
    "manifest.json",
    "server/launch.sh",
    "server/launch.cmd",
    "server/fetch.ps1",
    "server/VERSION",
    "server/checksums.txt",
]


def pack() -> bytes:
    present = sorted(p.relative_to(BUNDLE).as_posix() for p in BUNDLE.rglob("*") if p.is_file())
    if present != sorted(FILES):
        sys.exit(f"bundle/ holds {present}, expected {sorted(FILES)}")
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w", zipfile.ZIP_STORED) as z:
        for name in FILES:
            info = zipfile.ZipInfo(name, date_time=(1980, 1, 1, 0, 0, 0))
            info.create_system = 3  # Unix, so that the modes below apply
            mode = 0o755 if name.endswith(".sh") else 0o644
            info.external_attr = (0o100000 | mode) << 16
            z.writestr(info, (BUNDLE / name).read_bytes())
    return buf.getvalue()


def main() -> None:
    data = pack()
    if sys.argv[1:] == ["--check"]:
        if not OUT.exists() or OUT.read_bytes() != data:
            sys.exit(f"{OUT.name} is not a fresh pack of bundle/: run python3 app/tools/pack.py")
        print(f"{OUT.name} matches bundle/")
        return
    if sys.argv[1:]:
        sys.exit(__doc__)
    OUT.write_bytes(data)
    print(f"wrote {OUT} ({len(data)} bytes)")


if __name__ == "__main__":
    main()
