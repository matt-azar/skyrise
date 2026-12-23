#!/usr/bin/env python3
"""Downloads the free assets listed here and records each in docs/assets.csv.

  tools/assets/fetch.py          Fetch whatever is missing
  tools/assets/fetch.py --all    Fetch everything again

Everything is CC0, from Poly Haven or ambientCG. To add one, add it to a list
below and run this. Files arrive at 1K, which is about 3 MB per material.
"""
import csv
import io
import json
import sys
import urllib.request
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
AGENT = {"User-Agent": "asset-fetch/1.0"}
# Our name: the source's name.
POLYHAVEN_TEXTURES = {
    "wood": "oak_veneer_01",
    "plaster": "painted_plaster_wall",
    "fabric": "poly_wool_herringbone",
}
AMBIENTCG_TEXTURES = {
    "carpet": "Carpet012",
    "ceiling": "OfficeCeiling001",
    "metal": "Metal009",
}
POLYHAVEN_MODELS = [
    "metal_office_desk", "modern_arm_chair_01", "desk_lamp_arm_01", "potted_plant_01",
    "pachira_aquatica_01", "office_notepads", "stationery_supplies",
    "sofa_02", "modern_coffee_table_01", "mid_century_lounge_chair", "SchoolChair_01",
    "steel_frame_shelves_01", "vintage_microwave", "wall_clock", "WetFloorSign_01",
    "security_camera_01", "fire_alarm",
]


def get(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers=AGENT), timeout=120) as reply:
        return reply.read()


def polyhaven_authors(asset):
    return " and ".join(json.loads(get(f"https://api.polyhaven.com/info/{asset}"))["authors"])


def polyhaven_texture(name, asset):
    files = json.loads(get(f"https://api.polyhaven.com/files/{asset}"))
    folder = ROOT / "art" / "textures" / name
    folder.mkdir(parents=True, exist_ok=True)
    for ours, theirs in (("color", "Diffuse"), ("normal", "nor_gl"), ("arm", "arm")):
        (folder / f"{ours}.jpg").write_bytes(get(files[theirs]["1k"]["jpg"]["url"]))
    return folder, asset, f"https://polyhaven.com/a/{asset}", polyhaven_authors(asset)


def ambientcg_texture(name, asset):
    folder = ROOT / "art" / "textures" / name
    folder.mkdir(parents=True, exist_ok=True)
    archive = zipfile.ZipFile(io.BytesIO(get(f"https://ambientcg.com/get?file={asset}_1K-JPG.zip")))
    wanted = {"Color": "color", "NormalGL": "normal", "Roughness": "roughness", "Metalness": "metalness"}
    for member in archive.namelist():
        kind = Path(member).stem.split("_")[-1]
        if member.endswith(".jpg") and kind in wanted:
            (folder / f"{wanted[kind]}.jpg").write_bytes(archive.read(member))
    return folder, asset, f"https://ambientcg.com/view?id={asset}", "Lennart Demes"


def polyhaven_model(asset):
    entry = json.loads(get(f"https://api.polyhaven.com/files/{asset}"))["gltf"]["1k"]["gltf"]
    folder = ROOT / "art" / "models" / asset
    for path, file in [(f"{asset}.gltf", entry), *entry["include"].items()]:
        target = (folder / path).resolve()
        if not target.is_relative_to(folder.resolve()):
            raise ValueError(f"{asset} has a file outside its folder: {path}")
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(get(file["url"]))
    return folder, asset, f"https://polyhaven.com/a/{asset}", polyhaven_authors(asset)


def main():
    again = "--all" in sys.argv
    table = ROOT / "docs" / "assets.csv"
    with table.open(encoding="utf-8", newline="") as file:
        rows = {row["path"]: row for row in csv.DictReader(file)}
    jobs = [("textures/" + name, polyhaven_texture, (name, asset)) for name, asset in POLYHAVEN_TEXTURES.items()]
    jobs += [("textures/" + name, ambientcg_texture, (name, asset)) for name, asset in AMBIENTCG_TEXTURES.items()]
    jobs += [("models/" + asset, polyhaven_model, (asset,)) for asset in POLYHAVEN_MODELS]
    for place, fetch, arguments in jobs:
        if (ROOT / "art" / place).exists() and not again:
            continue
        folder, asset, source, author = fetch(*arguments)
        path = folder.relative_to(ROOT).as_posix() + "/"
        rows[path] = {"path": path, "description": asset, "source": source, "author": author, "licence": "CC0"}
        print("fetched", path)
    with table.open("w", encoding="utf-8", newline="") as file:
        writer = csv.DictWriter(file, ["path", "description", "source", "author", "licence"], lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows[path] for path in sorted(rows))


main()
