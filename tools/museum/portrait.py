"""Fetch the portrait in the museum's upper gallery: Rubens Peale with a Geranium, by Rembrandt Peale.

    python3 tools/museum/portrait.py

The National Gallery of Art gives its picture to the public domain (CC0).
"""

import io
import subprocess
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
PICTURE = "https://api.nga.gov/iiif/4edf65ab-136c-4c73-a6c1-57630a3e8fcb/full/!1700,1700/0/default.jpg"
PATH = "art/textures/museum_portrait/rubens_peale.webp"
ROW = f'{PATH},"Rubens Peale with a Geranium, by Rembrandt Peale, 1801 (accession 1985.59.1)",{PICTURE},"National Gallery of Art, Washington",CC0\n'


def main() -> None:
    data = subprocess.run(["curl", "-sSfL", "--retry", "3", "-A", "art-fetch/1.0", PICTURE], check=True, capture_output=True).stdout
    picture = Image.open(io.BytesIO(data)).convert("RGB").resize((1020, 1200), Image.Resampling.LANCZOS)
    (ROOT / PATH).parent.mkdir(parents=True, exist_ok=True)
    picture.save(ROOT / PATH, quality=88)
    sheet = ROOT / "docs/assets.csv"
    if PATH not in sheet.read_text():
        with sheet.open("a") as file:
            file.write(ROW)


if __name__ == "__main__":
    main()
