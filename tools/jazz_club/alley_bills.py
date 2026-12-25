#!/usr/bin/env python3
"""Fetches the posters for the alley's hoarding and writes art/textures/jazz_alley/bill_*.webp.

They are WPA posters from the Library of Congress, made for the Works Progress Administration between
1936 and 1943, with no known restrictions on publication. NAME: (number, corners of the paper on the
scan as fractions: top left, top right, bottom right, bottom left).
"""
import io
import subprocess
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "art/textures/jazz_alley"
BILLS = {
    "hansel": (5148, [(.075, .103), (.945, .103), (.95, .893), (.075, .893)]),
    "devil": (5154, [(.03, .015), (.955, .02), (.94, .975), (.03, .975)]),
    "swing": (5160, [(.05, .085), (.965, .10), (.955, .905), (.045, .89)]),
    "amateur": (5190, [(.035, .015), (.93, .015), (.925, .965), (.035, .965)]),
    "varsity": (5310, [(.045, .015), (.955, .02), (.955, .965), (.05, .96)]),
    "unusual": (5340, [(.06, .02), (.95, .015), (.94, .965), (.055, .97)]),
    "native": (5370, [(.05, .02), (.965, .02), (.955, .965), (.045, .965)]),
    "roof": (5394, [(.05, .02), (.945, .02), (.945, .965), (.04, .965)]),
    "lessons": (5406, [(.03, .025), (.96, .025), (.955, .965), (.035, .965)]),
    "frolic": (5466, [(.06, .025), (.925, .025), (.925, .92), (.06, .92)]),
    "carmen": (5502, [(.10, .12), (.905, .12), (.905, .825), (.10, .825)]),
    "puppets": (5526, [(.075, .045), (.945, .045), (.94, .965), (.08, .965)]),
    "soldier": (5616, [(.18, .145), (.875, .145), (.87, .858), (.175, .85)]),
    "contest": (5634, [(.11, .145), (.915, .145), (.905, .845), (.11, .84)]),
}


def url(number):
    n = str(number)
    return f"https://tile.loc.gov/storage-services/service/pnp/cph/3f00000/3f0{n[0]}000/3f0{n[:2]}00/3f0{n}v.jpg"


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (number, corners) in BILLS.items():
        raw = subprocess.run(["curl", "-sSf", "-A", "Mozilla/5.0", url(number)], capture_output=True, check=True).stdout
        scan = Image.open(io.BytesIO(raw)).convert("RGB")
        w, h = scan.size
        tl, tr, br, bl = [(x * w, y * h) for x, y in corners]
        wide, tall = round((tr[0] - tl[0] + br[0] - bl[0]) / 2), round((bl[1] - tl[1] + br[1] - tr[1]) / 2)
        big = 640 / max(wide, tall)
        size = (round(wide * big / 4) * 4, round(tall * big / 4) * 4)
        scan.transform(size, Image.QUAD, (*tl, *bl, *br, *tr), Image.BICUBIC).save(OUT / f"bill_{name}.webp", quality=84)
