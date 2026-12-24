#!/usr/bin/env python3
"""Sets textures to be compressed on the graphics card, with smaller copies for far away.

  tools/assets/compress.py art/textures/hotel_wall art/models/tea_set_01

Godot imports a new picture uncompressed and without mipmaps, which takes four to eight
times the memory and shimmers in the distance. Run this on the folder of any picture used
on something solid, and commit the .import files. --all does every picture under art/.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
NORMAL = re.compile(r"(^|_)(normal|nor_gl|normalgl)", re.I)


def compress(path: Path) -> bool:
	old = path.read_text()
	if 'importer="texture"' not in old:
		return False
	values = {"compress/mode": "2", "mipmaps/generate": "true", "detect_3d/compress_to": "0",
		"compress/normal_map": "1" if NORMAL.search(path.name) else "0"}
	new = old
	for key, value in values.items():
		new = re.sub(rf"^{re.escape(key)}=.*$", f"{key}={value}", new, flags=re.M)
	if new != old:
		path.write_text(new)
	return new != old


if __name__ == "__main__":
	folders = [ROOT / "art"] if "--all" in sys.argv else [ROOT / name for name in sys.argv[1:]]
	found = [path for folder in folders for path in ([folder] if folder.is_file() else sorted(folder.rglob("*.import")))]
	print(sum(compress(path) for path in found), "textures changed")
