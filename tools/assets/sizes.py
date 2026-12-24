#!/usr/bin/env python3
"""Limits textures that are sharper than anyone can see. The files themselves stay whole.

  tools/assets/sizes.py            Sets the limits, in the .import files
  tools/assets/sizes.py --check    Only lists textures that should be smaller, and fails if any

Standing 1.5 m from a wall at 1080p, a meter of it covers about 470 dots of the screen.
So a surface gets at most 512 dots a meter, and a model, which may be small, 1024. Bumps
and roughness get half that where it hardly changes them, as on marble, but not on rough
stone, which would go soft. Metal models keep both whole: their shine shows every dot. Three kinds of texture can be judged without a person:

  materials   Those laid out in meters (uv1_world_triplanar) say how large a tile is.
  models      Those in art/models show how much of the texture covers how much of the thing.
  plain ones  A texture that looks the same after halving had no detail to lose.

Everything else, such as signs, posters and pictures, is left alone. To keep a texture at
full size, list it in KEEP with the reason.
"""
import json
import re
import subprocess
import sys
from pathlib import Path

import numpy
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
COLOR = 512  # Dots a meter
HELD = 1024  # For models, which can be looked at from half a meter
RELIEF = 256  # Only for bumps and roughness as smooth as SMOOTH
SMOOTH = 4.0  # Change from halving, of 255
SMALLEST = 128
METAL = 0.25  # A model with more of its surface metal than this is a metal one
RELIEF_NAME = re.compile(r"normal|nor_gl|(^|_)(arm|rough|roughness|metal|metallic|metalness|ao|orm|occlusion)", re.I)
WEAVE = "Its weave or pile turns coarse or striped when halved"
KEEP: dict[str, str] = {f"art/textures/{name}.jpg": WEAVE for name in (
	"freight_canvas/color", "freight_canvas/normal", "pent_velvet/color", "pent_velvet/normal",
	"pent_velvet/arm", "hotel_velvet/color", "hotel_velvet/normal", "hotel_velvet/arm")}

Image.MAX_IMAGE_PIXELS = None


def tracked(*patterns: str) -> list[str]:
	return subprocess.check_output(["git", "ls-files", *patterns], cwd=ROOT, text=True).split("\n")[:-1]


def limit_for(pixels: int, needed: float) -> int:
	"""The size after halving as often as leaves at least what is needed."""
	size = pixels
	while size / 2 >= needed * 0.999 and size / 2 >= SMALLEST:
		size //= 2
	return size


def numbers(model: dict, folder: Path, index: int) -> numpy.ndarray:
	"""One accessor of a glTF file, as a row for each element."""
	accessor = model["accessors"][index]
	view = model["bufferViews"][accessor["bufferView"]]
	kind = numpy.dtype({5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[accessor["componentType"]])
	width = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[accessor["type"]]
	data = (folder / model["buffers"][view["buffer"]]["uri"]).read_bytes()
	stride = view.get("byteStride", kind.itemsize * width)
	start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
	return numpy.ndarray((accessor["count"], width), kind, data, start, (stride, kind.itemsize)).astype(numpy.float64)


def cover_of(path: Path) -> dict[str, float]:
	"""Texture -> how many meters one whole width of it covers, where that is the most."""
	model = json.loads(path.read_text())
	cover: dict[str, float] = {}
	for mesh in model.get("meshes", []):
		for part in mesh["primitives"]:
			if "material" not in part or "TEXCOORD_0" not in part["attributes"]:
				continue
			points = numbers(model, path.parent, part["attributes"]["POSITION"])
			places = numbers(model, path.parent, part["attributes"]["TEXCOORD_0"])
			corners = numbers(model, path.parent, part["indices"]).astype(int).reshape(-1, 3)
			a, b, c = (points[corners[:, i]] for i in range(3))
			surface = numpy.linalg.norm(numpy.cross(b - a, c - a), axis=1)
			a, b, c = (places[corners[:, i]] for i in range(3))
			flat = numpy.abs((b - a)[:, 0] * (c - a)[:, 1] - (b - a)[:, 1] * (c - a)[:, 0])
			good = (surface > 0) & (flat > 0)
			if not good.any():
				continue
			# Stretched triangles matter only if they are much of the surface.
			spread = numpy.sqrt(surface[good] / flat[good])
			order = numpy.argsort(spread)
			seen = numpy.cumsum(surface[good][order])
			meters = float(spread[order][numpy.searchsorted(seen, seen[-1] * 0.9)])
			material = json.dumps(model["materials"][part["material"]])
			for index in re.findall(r'"index": (\d+)', material):
				name = model["images"][model["textures"][int(index)]["source"]].get("uri")
				if name:
					cover[name] = max(cover.get(name, 0.0), meters)
	return cover


def needs_of_materials() -> dict[str, float]:
	"""Texture -> dots needed across one tile, for those used only by materials in meters."""
	needs: dict[str, float] = {}
	other: set[str] = set()
	for name in tracked("*.tres", "*.tscn", "*.gd", "*.json", "*.gdshader"):
		text = (ROOT / name).read_text(errors="ignore")
		paths = set(re.findall(r"res://(art/[^\"'\s]+\.(?:jpg|png|webp))", text))
		if not (name.endswith(".tres") and "uv1_world_triplanar = true" in text):
			other |= paths
			continue
		scale = re.search(r"uv1_scale = Vector3\(([\d.]+), ([\d.]+), ([\d.]+)\)", text)
		tile = 1.0 / (min(map(float, scale.groups())) if scale else 1.0)
		ids = {i: p for p, i in re.findall(r'path="res://([^"]+)" id="([^"]+)"', text)}
		for slot, i in re.findall(r'(\w+_texture) = ExtResource\("([^"]+)"\)', text):
			needs[ids[i]] = max(needs.get(ids[i], 0.0), COLOR * tile)
	return {path: need for path, need in needs.items() if path not in other}


def needs_of_models() -> dict[str, float]:
	needs: dict[str, float] = {}
	for name in tracked("art/models/*.gltf"):
		text = (ROOT / name).read_text()
		if '"scale"' in text or '"matrix"' in text or "KHR_texture_transform" in text or "draco" in text:
			continue # Its size isn't plain from its points.
		for picture, meters in cover_of(ROOT / name).items():
			path = str((ROOT / name).parent.joinpath(picture).resolve().relative_to(ROOT))
			needs[path] = max(needs.get(path, 0.0), HELD * meters)
	return needs


def is_metal(name: str) -> bool:
	"""Whether this is the bumps or shine of a metal model, going by the map beside it."""
	if not name.startswith("art/models/"):
		return False
	path = ROOT / name
	shine = path.with_name(re.sub(r"_nor_gl_", "_arm_", path.name))
	if not re.search(r"_arm_", shine.name) or not shine.exists():
		return False
	return float(numpy.asarray(Image.open(shine).convert("RGB"))[:, :, 2].mean()) / 255 > METAL


def loss(picture: Image.Image, size: int) -> tuple[float, float, float]:
	"""How much halving it from this size changes: usually, and at the worst 1% and 0.1%."""
	picture = picture.convert("RGBA" if "A" in picture.getbands() or "transparency" in picture.info else "RGB")
	if max(picture.size) > size:
		picture = picture.resize([max(side * size // max(picture.size), 1) for side in picture.size], Image.BOX)
	width, height = picture.size
	small = picture.resize((max(width // 2, 1), max(height // 2, 1)), Image.BOX).resize((width, height), Image.BILINEAR)
	change = numpy.abs(numpy.asarray(small, numpy.int16) - numpy.asarray(picture, numpy.int16)).max(-1).astype(numpy.float32)
	return float(numpy.sqrt((change ** 2).mean())), *numpy.percentile(change, (99, 99.9))


def main() -> int:
	check = "--check" in sys.argv
	needs = needs_of_models() | needs_of_materials()
	changed, dots_before, dots_after = [], 0, 0
	for name in tracked("art/*.jpg", "art/*.png", "art/*.webp"):
		settings = ROOT / (name + ".import")
		if name in KEEP or not settings.exists():
			continue
		text = settings.read_text()
		if "compress/mode=2" not in text or "process/size_limit" not in text:
			continue
		picture = Image.open(ROOT / name)
		full = max(picture.size)
		metal = is_metal(name)
		size = limit_for(full, needs[name]) if name in needs and not metal else full
		relief = name in needs and RELIEF_NAME.search(Path(name).stem)
		if metal:
			pass
		elif relief and size / 2 >= needs[name] * RELIEF / COLOR * 0.999 and size / 2 >= SMALLEST and loss(picture, size)[0] <= SMOOTH:
			size //= 2
		elif size == full and full >= 512 and min(picture.size) >= 256:
			usual, bad, worst = loss(picture, full)
			if usual <= 1.0 and bad <= 4 and worst <= 8: # Nobody could see it.
				size //= 2
		dots_before += picture.width * picture.height
		dots_after += picture.width * picture.height * (size / full) ** 2
		new = re.sub(r"^process/size_limit=\d+$", f"process/size_limit={size if size < full else 0}", text, flags=re.M)
		if new != text:
			changed.append(name)
			if check:
				print(f"{name}: {full} dots, {size} would do")
			else:
				settings.write_text(new)
	print(f"{len(changed)} textures {'to change' if check else 'changed'}. "
		f"All of them together come to {dots_after / max(dots_before, 1):.0%} of their full size.")
	return 1 if check and changed else 0


if __name__ == "__main__":
	sys.exit(main())
