#!/usr/bin/env python3
"""Fetches the pictures on the Merrow House's walls: tools/assets/haunted_pictures.py [NAME ...]

All are CC0 pictures from the open collections of the Metropolitan Museum and the
Cleveland Museum of Art. Each goes in art/pictures/haunted/, made smaller, with a line
in docs/assets.csv and its label in data/haunted_pictures.json. Hang one with the prop
kind "haunted_house_picture". Names pick only those; the rest are kept. Then run
tools/assets/compress.py on the folder. Needs Pillow. The house's own printed papers
come from tools/assets/haunted_prints.py.
"""
import csv, io, json, re, sys, urllib.parse
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image, ImageOps

sys.path.insert(0, str(Path(__file__).resolve().parent))
from hotel_paintings import get, look_up

ROOT = Path(__file__).resolve().parents[2]
FOLDER = "art/pictures/haunted"
LABELS = ROOT / "data/haunted_pictures.json"
EDGE = 0.012 # Cut from every side: photographs show the worn edge.
# name: (museum, its number, longest side in dots, more to cut from the left, top, right and bottom)
PICTURES = {
	# People
	"lady_1861": ("met", 11365, 768), "putnam": ("met", 11983, 768), "phoenix": ("met", 11984, 768), "writing_master": ("met", 10828, 768),
	"thinker": ("met", 10827, 768), "mary_arthur": ("met", 10820, 768, 0.01, 0.01, 0.01, 0.01), "signora": ("met", 10825, 768, 0.01, 0.01, 0.015, 0.01), "johnston": ("met", 435709, 768, 0.01, 0.01, 0.01, 0.01),
	"breyer": ("met", 436000, 768, 0.03, 0.025, 0.02, 0.025), "amazone": ("met", 436024, 768), "sibylle": ("met", 435984, 768, 0.02, 0.02, 0.02, 0.02), "girl_grapes": ("met", 12933, 768),
	"old_lady": ("met", 10809, 768), "cameron_elaine": ("met", 282122, 640), "cameron_julia": ("met", 267426, 640), "cameron_carlyle": ("met", 269434, 640),
	# Painted on ivory, for oval frames
	"oval_lady": ("met", 14428, 448, 0.07, 0.075, 0.12, 0.075), "oval_gentleman": ("met", 15016, 448, 0.27, 0.225, 0.3, 0.245),
	"oval_girl": ("met", 15181, 448, 0.575, 0.19, 0.105, 0.265),
	"memorial_walter": ("met", 14401, 448, 0.04, 0.035, 0.04, 0.04), "memorial_mary": ("met", 11847, 448, 0.055, 0.015, 0.045, 0.02),
	# Moonlight
	"moonlight_marine": ("met", 11979, 768, 0.01, 0.02, 0.02, 0.015), "moonlight_tryon": ("met", 12833, 768), "waterfall": ("met", 10183, 768), "curfew": ("met", 11976, 640),
	"milkel": ("met", 788905, 768, 0.01, 0.02, 0.02, 0.02), "ship": ("met", 437979, 768, 0.02, 0.03, 0.02, 0.03), "pronoia": ("met", 438953, 768), "north_cape": ("met", 441379, 768, 0.01, 0.015, 0.01, 0.015), "ruins": ("cma", 114492, 640),
	# Things that keep still
	"vanitas": ("met", 436485, 768), "violin": ("met", 10997, 768), "heron": ("met", 437937, 768, 0.0, 0.01, 0.01, 0.01), "fruit": ("met", 11939, 768, 0.02, 0.03, 0.02, 0.03),
	# On paper
	"sleep_of_reason": ("met", 338473, 768, 0.12, 0.05, 0.1, 0.17), "raven": ("met", 336392, 640), "haunting": ("met", 340028, 640), "mortuary": ("cma", 117064, 768),
	"gargoyle": ("cma", 120481, 640), "strangler": ("cma", 118594, 768), "moths": ("met", 361548, 640), "snow": ("cma", 160056, 640), "owls": ("cma", 102048, 768),
}

# The museum has only grey photographs of these, so they are toned like the paper they hang near.
GREY = {"lady_1861", "putnam", "phoenix", "oval_lady", "oval_gentleman", "memorial_walter", "memorial_mary", "moonlight_tryon"}

# Where the eyes are, as shares of the picture's width and height, for portraits that follow the player.
EYES = {
	"lady_1861": [[0.402, 0.335], [0.567, 0.338]], "phoenix": [[0.407, 0.316], [0.523, 0.313]], "putnam": [[0.454, 0.314], [0.572, 0.314]],
	"oval_gentleman": [[0.526, 0.359], [0.709, 0.37]], "oval_lady": [[0.462, 0.364], [0.608, 0.364]], "oval_girl": [[0.457, 0.389], [0.602, 0.389]],
	"signora": [[0.484, 0.286], [0.57, 0.289]], "old_lady": [[0.415, 0.246], [0.482, 0.246]], "breyer": [[0.406, 0.249], [0.48, 0.249]],
	"cameron_julia": [[0.47, 0.387], [0.6, 0.387]],
}


def fetch(name: str) -> tuple[str, dict]:
	museum, number, longest, *cut = PICTURES[name]
	found = look_up(museum, number)
	picture = Image.open(io.BytesIO(get(urllib.parse.quote(found["image"], safe=":/,"))))
	picture.draft("RGB", (longest * 4, longest * 4))
	picture = picture.convert("RGB")
	w, h = picture.size
	edge = [share + EDGE for share in (cut or (0, 0, 0, 0))]
	picture = picture.crop((round(w * edge[0]), round(h * edge[1]), round(w * (1 - edge[2])), round(h * (1 - edge[3]))))
	if name in GREY:
		picture = ImageOps.colorize(picture.convert("L"), "#0d0a08", "#f0dcb8", "#8a6f52")
	picture.thumbnail((longest, longest), Image.LANCZOS)
	picture.save(ROOT / FOLDER / f"{name}.jpg", quality=84)
	found["title"] = re.sub(r"\s*\((Mrs|Miss|\d).*\)$", "", found["title"]).strip()
	found["artist"] = re.sub(r"\s*\(.*\)$", "", found["artist"] or "").strip() or "Unknown"
	found["shape"] = round(picture.width / picture.height, 4)
	if name in EYES:
		found["eyes"] = EYES[name]
	return name, found


def record(rows: list[dict[str, str]]) -> None:
	"""Adds or replaces lines in docs/assets.csv, and leaves every other line as it is."""
	table = ROOT / "docs/assets.csv"
	lines = table.read_text().splitlines()
	for row in rows:
		out = io.StringIO()
		csv.DictWriter(out, ["path", "description", "source", "author", "licence"], lineterminator="").writerow(row)
		at = next((i for i, line in enumerate(lines) if line.startswith(row["path"] + ",")), None)
		if at is None:
			lines.append(out.getvalue())
		else:
			lines[at] = out.getvalue()
	table.write_text("\n".join(lines) + "\n")


def label(new: dict[str, dict]) -> None:
	known = json.loads(LABELS.read_text()) if LABELS.exists() else {}
	known.update(new)
	LABELS.write_text("{\n" + ",\n".join(f" {json.dumps(k)}: {json.dumps(v, ensure_ascii=False)}" for k, v in known.items()) + "\n}\n")


if __name__ == "__main__":
	(ROOT / FOLDER).mkdir(parents=True, exist_ok=True)
	with ThreadPoolExecutor(3) as pool:
		works = dict(pool.map(fetch, sys.argv[1:] or PICTURES))
	label({name: {key: work[key] for key in ("title", "artist", "date", "shape", "eyes") if key in work} for name, work in works.items()})
	record([dict(path=f"{FOLDER}/{name}.jpg", description=f"{work['title']}, {work['date']}", source=work["page"], author=work["artist"], licence="CC0") for name, work in works.items()])
