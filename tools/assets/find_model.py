#!/usr/bin/env python3
"""Finds free (CC0) models and puts one in the game, made small, and records it in docs/assets.csv.

  tools/assets/find_model.py search bread loaf      Lists models with any of the words, and draws them
                                                    in out/models/bread_loaf.jpg, numbered alike
  tools/assets/find_model.py fetch NAME ID [--size=M] [--faces=N] [--tex=N] [--turn=X,Y,Z]
                                           [--only=TEXT,TEXT] [--drop=TEXT] [--parts] [--keep-origin]

IDs start with bk: (BlenderKit), ov: (Sketchfab, by way of Objaverse) or ph: (Poly Haven).
NAME becomes art/models/NAME/NAME.gltf, standing on the origin with its middle there.

--size is the longest side in meters. --faces is the most triangles (default 3000). --tex is the
largest texture (default 512). --turn is in degrees about the game's x, y and z. --only and --drop
choose parts by name, and --parts keeps the parts apart, each a node of its own.

Needs bpy (Blender as a module), Pillow and gltf-transform: pip install bpy pillow, then
npm install -g @gltf-transform/cli. Look at what you get before
using it: some uploads are copies of real brands or of other people's work. Never use those.
"""
import csv
import gzip
import io
import json
import math
import os
import re
import subprocess
import sys
import tempfile
import urllib.parse
import urllib.request
import uuid
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CACHE = Path.home() / ".cache/skyrise-models"
KIT = "https://www.blenderkit.com/api/v1/search/?query="
OBJAVERSE = "https://huggingface.co/datasets/allenai/objaverse/resolve/main/"


def get(url: str) -> bytes:
    for attempt in range(4):
        try:
            request = urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"})
            return urllib.request.urlopen(request, timeout=180).read()
        except OSError as error:
            last = error
            if getattr(error, "code", 0) in (401, 403, 404):
                break
    raise SystemExit(f"{url}: {last}")


def objaverse() -> list[dict]:
    """Every CC0 model there. Read once, which takes a minute, and kept."""
    kept = CACHE / "objaverse_cc0.json"
    if kept.exists():
        return json.loads(kept.read_text())
    paths = json.loads(gzip.decompress(get(OBJAVERSE + "object-paths.json.gz")))

    def read(number: int) -> list[dict]:
        found = []
        for uid, about in json.loads(gzip.decompress(get(f"{OBJAVERSE}metadata/000-{number:03}.json.gz"))).items():
            if about.get("license") != "cc0":
                continue
            small = sorted(about["thumbnails"]["images"], key=lambda t: abs(t["width"] - 256))
            found.append({"id": "ov:" + uid, "name": about["name"], "author": about["user"]["displayName"],
                          "words": " ".join([about["name"], *(t["name"] for t in about["tags"])]).lower(),
                          "thumb": small[0]["url"] if small else "", "path": paths.get(uid), "faces": about.get("faceCount")})
        return found

    with ThreadPoolExecutor(10) as workers:
        everything = [item for part in workers.map(read, range(160)) for item in part]
    CACHE.mkdir(parents=True, exist_ok=True)
    kept.write_text(json.dumps(everything))
    return everything


def poly_haven() -> list[dict]:
    listed = json.loads(get("https://api.polyhaven.com/assets?type=models"))
    return [{"id": "ph:" + name, "name": about["name"], "author": " and ".join(about["authors"]),
             "words": " ".join([name.replace("_", " "), about["name"], *about["tags"]]).lower(),
             "thumb": f"https://cdn.polyhaven.com/asset_img/thumbs/{name}.png?width=256&height=256"}
            for name, about in listed.items()]


def blender_kit() -> list[dict]:
    kept = CACHE / "blenderkit_cc0.json"
    if kept.exists():
        return json.loads(kept.read_text())
    found, page = [], 1
    while True:
        got = json.loads(get(KIT + f"+asset_type:model+license:cc_zero+is_free:true&page_size=100&page={page}"))
        for item in got["results"]:
            files = {f["fileType"]: f["downloadUrl"] for f in item["files"]}
            if "gltf" not in files or item["author"]["fullName"].strip() == "Poly Haven":
                continue
            found.append({"id": "bk:" + item["id"], "name": item["name"], "author": item["author"]["fullName"].strip(),
                          "words": " ".join([item["name"], item["category"] or "", *item["tags"]]).lower(),
                          "thumb": item.get("thumbnailSmallUrl") or item.get("thumbnailMiddleUrl") or "", "file": files["gltf"]})
        if not got["next"]:
            break
        page += 1
    CACHE.mkdir(parents=True, exist_ok=True)
    kept.write_text(json.dumps(found))
    return found


def search(words: list[str]) -> None:
    from PIL import Image, ImageDraw
    looks = [re.compile(r"\b" + re.escape(w.lower().rstrip("s"))) for w in words]
    scored = [(sum(3 * bool(look.search(m["name"].lower())) + bool(look.search(m["words"])) for look in looks), m)
              for m in [*poly_haven(), *blender_kit(), *objaverse()]]
    found = [m for score, m in sorted(scored, key=lambda s: -s[0]) if score > 0][:48]
    if not found:
        raise SystemExit("Nothing free by that name")

    def thumb(item: dict) -> Image.Image | None:
        try:
            return Image.open(io.BytesIO(get(item["thumb"]))).convert("RGB")
        except (SystemExit, OSError, ValueError):
            return None

    with ThreadPoolExecutor(8) as workers:
        thumbs = list(workers.map(thumb, found))
    sheet = Image.new("RGB", (8 * 200, -(-len(found) // 8) * 200), "#202020")
    draw = ImageDraw.Draw(sheet)
    for i, (item, picture) in enumerate(zip(found, thumbs)):
        at = (i % 8 * 200, i // 8 * 200)
        if picture:
            picture.thumbnail((198, 198))
            sheet.paste(picture, at)
        draw.rectangle([at, (at[0] + 26, at[1] + 14)], fill="black")
        draw.text((at[0] + 3, at[1] + 1), str(i + 1), "white")
        print(f"{i + 1:2} {item['id']}  {item['name']}  by {item['author']}")
    out = ROOT / "out/models"
    out.mkdir(parents=True, exist_ok=True)
    (ROOT / "out/.gdignore").touch()
    path = out / ("_".join(words) + ".jpg")
    sheet.save(path, quality=85)
    print(path)


def download(where: str, folder: Path) -> tuple[Path, dict]:
    source, key = where.split(":", 1)
    if source == "bk":
        about = next(m for m in blender_kit() if m["id"] == where)
        signed = json.loads(get(about["file"] + "?scene_uuid=" + str(uuid.uuid4())))["filePath"]
        (folder / "raw.glb").write_bytes(get(signed))
        about["source"] = "https://www.blenderkit.com/asset-gallery-detail/" + key + "/"
    elif source == "ov":
        about = next(m for m in objaverse() if m["id"] == where)
        (folder / "raw.glb").write_bytes(get(OBJAVERSE + about["path"]))
        about["source"] = "https://sketchfab.com/3d-models/" + key
    elif source == "ph":
        about = next(m for m in poly_haven() if m["id"] == where)
        entry = json.loads(get(f"https://api.polyhaven.com/files/{key}"))["gltf"]["1k"]["gltf"]
        for name, file in {"raw.gltf": entry, **entry["include"]}.items():
            path = (folder / name).resolve()
            assert path.is_relative_to(folder.resolve())
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(get(file["url"]))
        about["source"] = "https://polyhaven.com/a/" + key
        return folder / "raw.gltf", about
    else:
        raise SystemExit("IDs start with bk:, ov: or ph:")
    return folder / "raw.glb", about


def record(name: str, about: dict) -> None:
    table = ROOT / "docs/assets.csv"
    with table.open(encoding="utf-8", newline="") as file:
        rows = {row["path"]: row for row in csv.DictReader(file)}
    rows[f"art/models/{name}/"] = {"path": f"art/models/{name}/", "description": about["name"], "source": about["source"],
                                   "author": about["author"], "licence": "CC0"}
    with table.open("w", encoding="utf-8", newline="") as file:
        writer = csv.DictWriter(file, ["path", "description", "source", "author", "licence"], lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows.values())


def fetch(name: str, where: str, options: dict[str, str]) -> None:
    import bpy
    from mathutils import Euler, Matrix, Vector

    with tempfile.TemporaryDirectory() as work:
        raw, about = download(where, Path(work))
        if raw.suffix == ".glb" and b"draco" in raw.read_bytes()[:200_000]: # bpy can't unpack these.
            unpacked = raw.with_name("unpacked.glb")
            subprocess.run([os.environ.get("GLTF_TRANSFORM", "gltf-transform"), "copy", raw, unpacked], check=True, stdout=subprocess.DEVNULL)
            raw = unpacked
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=str(raw))
        only = [w for w in options.get("only", "").lower().split(",") if w]
        drop = [w for w in options.get("drop", "").lower().split(",") if w]
        shapes = []
        for thing in list(bpy.context.scene.objects):
            wanted = thing.type == "MESH" and (not only or any(w in thing.name.lower() for w in only)) \
                and not any(w in thing.name.lower() for w in drop)
            print(f"  part {thing.name}" + ("" if wanted else "  (left out)")) if thing.type == "MESH" else None
            if wanted:
                shapes.append(thing)
        if not shapes:
            raise SystemExit("No parts left")
        for shape in shapes:
            shape.data = shape.data.copy()
            matrix = shape.matrix_world.copy()
            shape.parent = None
            for modifier in list(shape.modifiers):
                shape.modifiers.remove(modifier)
            shape.data.transform(matrix)
            if matrix.determinant() < 0:
                shape.data.flip_normals()
            shape.matrix_world = Matrix.Identity(4)
        for thing in list(bpy.context.scene.objects):
            if thing not in shapes:
                bpy.data.objects.remove(thing)
        if "parts" not in options and len(shapes) > 1:
            bpy.ops.object.select_all(action="DESELECT")
            for shape in shapes:
                shape.select_set(True)
            bpy.context.view_layer.objects.active = shapes[0]
            bpy.ops.object.join()
            shapes = [bpy.context.view_layer.objects.active]
            shapes[0].name = name
        # The game's y is up, and Blender's is z.
        x, y, z = (math.radians(float(v)) for v in options.get("turn", "0,0,0").split(","))
        turn = Euler((x, -z, y)).to_matrix().to_4x4()
        corners = [turn @ v.co for shape in shapes for v in shape.data.vertices]
        low = Vector([min(c[i] for c in corners) for i in range(3)])
        high = Vector([max(c[i] for c in corners) for i in range(3)])
        scale = float(options["size"]) / max(high - low) if "size" in options else 1.0
        middle = Vector(((low.x + high.x) / 2, (low.y + high.y) / 2, low.z))
        shift = Matrix.Identity(4) if "keep-origin" in options else Matrix.Translation(-middle)
        limit = int(options.get("faces", 3000))
        total = 0
        for shape in shapes:
            shape.data.transform(Matrix.Scale(scale, 4) @ shift @ turn)
            shape.data.calc_loop_triangles()
            total += len(shape.data.loop_triangles)
        kept = 0
        for shape in shapes:
            if total > limit:
                bpy.context.view_layer.objects.active = shape
                weld = shape.modifiers.new("weld", "WELD")
                weld.merge_threshold = 0.00001
                thin = shape.modifiers.new("thin", "DECIMATE")
                thin.ratio = limit / total
                thin.use_collapse_triangulate = True
                for modifier in ("weld", "thin"):
                    bpy.ops.object.modifier_apply(modifier=modifier)
            shape.data.calc_loop_triangles()
            kept += len(shape.data.loop_triangles)
        largest = int(options.get("tex", 512))
        for picture in bpy.data.images:
            if picture.size[0] and max(picture.size) > largest:
                by = largest / max(picture.size)
                picture.scale(max(1, round(picture.size[0] * by)), max(1, round(picture.size[1] * by)))
        folder = ROOT / "art/models" / name
        folder.mkdir(parents=True, exist_ok=True)
        for old in folder.iterdir():
            if old.is_file():
                old.unlink()
        see_through = any(slot.material and slot.material.surface_render_method == "BLENDED" for s in shapes for slot in s.material_slots)
        bpy.ops.export_scene.gltf(filepath=str(folder / f"{name}.gltf"), export_format="GLTF_SEPARATE",
                                  export_image_format="AUTO" if see_through else "JPEG", export_jpeg_quality=85,
                                  export_animations=False, export_skins=False, export_morph=False, export_cameras=False, export_lights=False)
    record(name, about)
    size = (high - low) * scale
    weight = sum(p.stat().st_size for p in folder.iterdir()) // 1024
    print(f"{name}: {about['name']} by {about['author']}, {size.x:.3f} wide {size.z:.3f} high {size.y:.3f} deep, "
          f"{kept} of {total} triangles, {weight} KB")


if __name__ == "__main__":
    plain = [a for a in sys.argv[1:] if not a.startswith("--")]
    options = dict(a[2:].split("=", 1) if "=" in a else (a[2:], "1") for a in sys.argv[1:] if a.startswith("--"))
    if len(plain) >= 2 and plain[0] == "search":
        search(plain[1:])
    elif len(plain) == 3 and plain[0] == "fetch":
        fetch(plain[1], plain[2], options)
    else:
        raise SystemExit(__doc__)
