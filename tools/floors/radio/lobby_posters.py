"""The posters in the hosts' frames in the lobby: real ones of the WPA, one for each show.

    python3 tools/floors/radio/lobby_posters.py

Each is fetched from the Library of Congress, cut square at its paper's corners and saved small.
Then run tools/assets/compress.py on the folder.
"""

import csv
import io
import json
import subprocess
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
FOLDER = ROOT / "art/pictures/radio_lobby"
HEIGHT = 900

# name: (item, title, year, corners of the paper as shares of the scan: top left, top right, bottom right, bottom left)
POSTERS = {
    "bix": ("98518379", "Start the day right with a good breakfast, poster of the New York City Nutrition Program, 1941-43", ((0.052, 0.124), (0.929, 0.119), (0.937, 0.874), (0.063, 0.879))),
    "odette": ("98509532", "October's bright blue weather, poster of the Illinois WPA Art Project, 1936-40", ((0.137, 0.108), (0.856, 0.108), (0.842, 0.904), (0.124, 0.897))),
    "marguerite": ("98518433", "Don't jay walk, poster of the WPA Federal Art Project, Pennsylvania, 1936-37", ((0.012, 0.006), (0.99, 0.006), (0.99, 0.988), (0.012, 0.99))),
    "lund": ("98518265", "Interior decoration, poster of the Illinois WPA Art Project, 1936-40", ((0.025, 0.02), (0.978, 0.022), (0.978, 0.982), (0.02, 0.98))),
    "del": ("98508993", "The drama of the heavens, poster of the WPA Federal Art Project for the Adler Planetarium, 1939", ((0.14, 0.105), (0.899, 0.105), (0.892, 0.945), (0.112, 0.94))),
}


def get(url: str) -> bytes:
    return subprocess.run(["curl", "-sSfL", "--retry", "3", "-m", "180", "-A", "poster-fetch/1.0", url], check=True, capture_output=True).stdout


def main() -> None:
    FOLDER.mkdir(parents=True, exist_ok=True)
    rows = []
    for name, (item, title, corners) in POSTERS.items():
        scan = json.loads(get(f"https://www.loc.gov/pictures/item/{item}/?fo=json"))["resources"][0]["larger"]
        picture = Image.open(io.BytesIO(get("https:" + scan if scan.startswith("//") else scan))).convert("RGB")
        w, h = picture.size
        (ax, ay), (bx, by), (cx, cy), (dx, dy) = [(x * w, y * h) for x, y in corners]
        wide, tall = ((bx - ax) + (cx - dx)) / 2, ((dy - ay) + (cy - by)) / 2
        cut = picture.transform((round(HEIGHT * wide / tall), HEIGHT), Image.Transform.QUAD, (ax, ay, dx, dy, cx, cy, bx, by), Image.Resampling.BICUBIC)
        # The slides are dark and yellowed. Paper comes back to a warm white.
        if name == "bix":
            cut = cut.point([min(255, round(255 * (v / 226) ** 0.9)) for v in range(256)] * 3)
        path = FOLDER / f"{name}.webp"
        cut.save(path, quality=86)
        rows.append([str(path.relative_to(ROOT)), title, f"https://www.loc.gov/pictures/item/{item}/", "Library of Congress", "Public domain (no known restrictions)"])
        print(name, cut.size, path.stat().st_size // 1024, "KB")
    sheet = ROOT / "docs/assets.csv"
    text = sheet.read_text()
    out = io.StringIO()
    csv.writer(out, lineterminator="\n").writerows(r for r in rows if r[0] + "," not in text)
    sheet.write_text(text + ("" if text.endswith("\n") else "\n") + out.getvalue())


if __name__ == "__main__":
    main()
