#!/usr/bin/env python3
"""Fetches the pictures of the penthouse's private collection into
art/textures/pent_collection/. All are CC0 images from the open access
collections of the Art Institute of Chicago and the Cleveland Museum of Art.
docs/assets.csv names each work and its page.

	tools/assets/penthouse_collection.py [NAME ...]
"""

import io
import sys
import urllib.request
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "art/textures/pent_collection"
LONGEST = 768

# Name: address, and the part to keep (left, top, right, bottom) without the paper's margins.
PICTURES = {
	"tightrope": ("https://www.artic.edu/iiif/2/f67d49b0-90a6-7aa3-29ab-77e5d1e9fd9c/full/843,/0/default.jpg", None),
	"paris_rain": ("https://www.artic.edu/iiif/2/f8fd76e9-c396-5678-36ed-6a348c904d27/full/843,/0/default.jpg", None),
	"orpheus": ("https://openaccess-cdn.clevelandart.org/1926.25/1926.25_web.jpg", None),
	"eye_balloon": ("https://www.artic.edu/iiif/2/5590e6dd-559a-858e-25cd-4c6a0e999ded/full/843,/0/default.jpg", None),
	"monks_stairs": ("https://www.artic.edu/iiif/2/72a728c0-bf8e-8061-b84b-7873b80972bd/full/843,/0/default.jpg", None),
	"poppies": ("https://www.artic.edu/iiif/2/d424c734-f5c1-5f89-3bb8-d83e4e0287e3/full/843,/0/default.jpg", None),
	"parliament": ("https://www.artic.edu/iiif/2/03930df3-1e6c-eeca-8660-c0b22ca477ff/full/843,/0/default.jpg", None),
	"inness_moonrise": ("https://www.artic.edu/iiif/2/4425984b-e241-6413-1404-cdac0fb06518/full/843,/0/default.jpg", None),
	"kanazawa_moon": ("https://openaccess-cdn.clevelandart.org/1924.967.b/1924.967.b_web.jpg", (0.03, 0.02, 0.97, 0.98)),
	"point_judith": ("https://openaccess-cdn.clevelandart.org/1970.161/1970.161_web.jpg", None),
	"dow_moonrise": ("https://openaccess-cdn.clevelandart.org/1999.324/1999.324_web.jpg", (0.04, 0.05, 0.96, 0.93)),
	"strange_flower": ("https://www.artic.edu/iiif/2/0b23bfee-7ae2-da77-50cf-897af2483aa2/full/843,/0/default.jpg", (0.02, 0.02, 0.98, 0.98)),
	"girl_window": ("https://www.artic.edu/iiif/2/d7df2633-3b40-f570-c906-211503a37cde/full/843,/0/default.jpg", None),
	"street_evening": ("https://openaccess-cdn.clevelandart.org/1948.156.11/1948.156.11_web.jpg", (0.085, 0.07, 0.92, 0.86)),
	"nocturne": ("https://www.artic.edu/iiif/2/50034c7f-ce51-00f1-430e-a6f7efc233fc/full/843,/0/default.jpg", None),
	"bedroom": ("https://www.artic.edu/iiif/2/6644829f-f292-c5c4-a73c-0356a6fdbf0d/full/843,/0/default.jpg", None),
	"closed_eyes": ("https://openaccess-cdn.clevelandart.org/1927.306/1927.306_web.jpg", (0.03, 0.03, 0.95, 0.95)),
	"flower_clouds": ("https://www.artic.edu/iiif/2/fb2077d9-82cc-ca7e-f450-5471d7f78c9a/full/843,/0/default.jpg", None),
}


def main() -> None:
	OUT.mkdir(parents=True, exist_ok=True)
	for name in sys.argv[1:] or PICTURES:
		address, crop = PICTURES[name]
		request = urllib.request.Request(address, headers={"User-Agent": "asset-fetch/1.0"})
		with urllib.request.urlopen(request, timeout=60) as reply:
			picture = Image.open(io.BytesIO(reply.read())).convert("RGB")
		if crop:
			w, h = picture.size
			picture = picture.crop((int(crop[0] * w), int(crop[1] * h), int(crop[2] * w), int(crop[3] * h)))
		picture.thumbnail((LONGEST, LONGEST), Image.LANCZOS)
		picture.save(OUT / f"{name}.jpg", quality=88)
		print(name, picture.size)


if __name__ == "__main__":
	main()
