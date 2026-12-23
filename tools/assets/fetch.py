#!/usr/bin/env python3
"""Downloads the free assets listed here and records each in docs/assets.csv.

  tools/assets/fetch.py          Fetch whatever is missing
  tools/assets/fetch.py --all    Fetch everything again

Everything here is CC0. The theater's films and sounds come from tools/theater/
instead. To add one, add it to a list below and run this. Textures
arrive at 1K, which is about 3 MB per material. Sounds need ffmpeg, and are cut
and leveled on the way in.
"""
import csv
import io
import json
import subprocess
import sys
import tempfile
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
    "stone": "marble_01",
    "stone_dark": "granite_tile_03",
    "velvet": "velour_velvet",
}
AMBIENTCG_TEXTURES = {
    "carpet": "Carpet012",
    "ceiling": "OfficeCeiling001",
    "metal": "Metal009",
    "tile": "Tiles043",
    "travertine": "Travertine009",
    "marble_black": "Marble016",
}
POLYHAVEN_MODELS = [
    "metal_office_desk", "modern_arm_chair_01", "desk_lamp_arm_01", "potted_plant_01",
    "pachira_aquatica_01", "office_notepads", "stationery_supplies",
    "sofa_02", "modern_coffee_table_01", "mid_century_lounge_chair", "SchoolChair_01",
    "steel_frame_shelves_01", "vintage_microwave", "wall_clock", "WetFloorSign_01",
    "security_camera_01", "fire_alarm",
    "Chandelier_02", "Chandelier_03", "ArmChair_01", "Sofa_01", "CashRegister_01", "side_table_tall_01",
    "ornate_mirror_01", "bar_chair_round_01", "filmstrip_projector_8mm", "metal_stool_02",
    "round_wooden_table_01", "brass_vase_01",
]

BIGSOUNDBANK = "https://bigsoundbank.com/{page}.html", "https://bigsoundbank.com/UPLOAD/ogg/{id}.ogg", "Joseph SARDIN"
KENNEY = "https://opengameart.org/content/50-rpg-sound-effects"
KENNEY_ZIP = "https://opengameart.org/sites/default/files/RPGsounds_Kenney.zip"
# Our name: page, start and length in seconds, loudness, and any extra filter.
BIGSOUNDBANK_SOUNDS = {
    "loop_ventilation": ("ventilation-2-s0174", 4, 24, -30, ""),
    "loop_city": ("paris-by-night-s0680", 0, 76, -30, ""),
    "loop_city_far": ("night-after-rain-s0621", 12, 38, -34, ""),
    "loop_elevator": ("elevator-6-floors-s1712", 22.8, 7.4, -30, ""),
    "elevator_doors": ("elevator-6-floors-s1712", 34.3, 3.0, -26, "afade=t=in:d=0.05,afade=t=out:st=2.4:d=0.6"),
}
# Our name: file in Kenney's pack, and any extra filter. Carpet steps are the
# same steps with the hard edge taken off.
SOFT = "lowpass=f=700,volume=1.2"
KENNEY_SOUNDS = {
    **{f"step_hard_{i}": (f"footstep0{i}", "") for i in range(8)},
    **{f"step_soft_{i}": (f"footstep0{i}", SOFT) for i in range(8)},
    "door_open": ("doorOpen_1", ""), "door_close": ("doorClose_4", ""),
    "button": ("metalClick", ""), "page": ("bookFlip2", ""),
}
DING = ("https://opengameart.org/content/elevator-ding",
        "https://opengameart.org/sites/default/files/elevatording_0.ogg", "fvcalderan")
LOOP_FADE = 2.0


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


def cut_sound(data, name, filters):
    """Runs a recording through ffmpeg into art/sounds/."""
    folder = ROOT / "art" / "sounds"
    folder.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(suffix=".ogg") as raw:
        raw.write(data)
        raw.flush()
        subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", raw.name, "-filter_complex", filters,
                        "-ar", "44100", "-c:a", "libvorbis", "-q:a", "3", str(folder / f"{name}.ogg")], check=True)
    return folder / f"{name}.ogg"


def bigsoundbank_sound(name):
    page, start, length, loudness, extra = BIGSOUNDBANK_SOUNDS[name]
    source, download, author = BIGSOUNDBANK
    cut = f"atrim={start}:{start + length},asetpts=PTS-STARTPTS"
    level = f"loudnorm=I={loudness}:TP=-3:LRA=20,aresample=44100"
    if name.startswith("loop_"):
        # Fade the end into the beginning, so it repeats without a seam.
        filters = (f"[0:a]{cut},{level},asplit[a][b];[a]atrim=start={LOOP_FADE},asetpts=PTS-STARTPTS[body];"
                   f"[b]atrim=end={LOOP_FADE},asetpts=PTS-STARTPTS[head];"
                   f"[body][head]acrossfade=d={LOOP_FADE - 0.01}:c1=qsin:c2=qsin")
    else:
        filters = f"[0:a]{cut},{level}" + ("," + extra if extra else "")
    path = cut_sound(get(download.format(id=page.rsplit("-s", 1)[1])), name, filters)
    return path, page, source.format(page=page), author


def kenney_sound(name):
    global _kenney
    if _kenney is None:
        _kenney = zipfile.ZipFile(io.BytesIO(get(KENNEY_ZIP)))
    file, extra = KENNEY_SOUNDS[name]
    path = cut_sound(_kenney.read(f"OGG/{file}.ogg"), name, "[0:a]" + (extra or "anull"))
    return path, f"RPG sounds: {file}", KENNEY, "Kenney"


def ding_sound(name):
    source, download, author = DING
    return cut_sound(get(download), name, "[0:a]volume=0.7"), "Elevator ding", source, author


_kenney = None


def main():
    again = "--all" in sys.argv
    table = ROOT / "docs" / "assets.csv"
    with table.open(encoding="utf-8", newline="") as file:
        rows = {row["path"]: row for row in csv.DictReader(file)}
    jobs = [("textures/" + name, polyhaven_texture, (name, asset)) for name, asset in POLYHAVEN_TEXTURES.items()]
    jobs += [("textures/" + name, ambientcg_texture, (name, asset)) for name, asset in AMBIENTCG_TEXTURES.items()]
    jobs += [("models/" + asset, polyhaven_model, (asset,)) for asset in POLYHAVEN_MODELS]
    jobs += [(f"sounds/{name}.ogg", bigsoundbank_sound, (name,)) for name in BIGSOUNDBANK_SOUNDS]
    jobs += [(f"sounds/{name}.ogg", kenney_sound, (name,)) for name in KENNEY_SOUNDS]
    jobs.append(("sounds/elevator_ding.ogg", ding_sound, ("elevator_ding",)))
    for place, fetch, arguments in jobs:
        if (ROOT / "art" / place).exists() and not again:
            continue
        folder, asset, source, author = fetch(*arguments)
        path = folder.relative_to(ROOT).as_posix() + ("/" if folder.is_dir() else "")
        rows[path] = {"path": path, "description": asset, "source": source, "author": author, "licence": "CC0"}
        print("fetched", path)
    with table.open("w", encoding="utf-8", newline="") as file:
        writer = csv.DictWriter(file, ["path", "description", "source", "author", "licence"], lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows[path] for path in sorted(rows))


main()
