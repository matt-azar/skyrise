#!/usr/bin/env python3
"""Makes the treasury's scans light after tools/assets/find_model.py has fetched them: only the color picture is
kept, as a JPEG, and each piece gets a plain finish (metal, wood or cloth) in place of the scan's other maps.

  python3 tools/cathedral/treasury_slim.py [NAME...]
"""
import io
import json
import sys
from pathlib import Path

from PIL import Image

GILDED = ("chalice_gilt", "chalice_basket", "chalice_wawel", "pyx") # Tinted, as the scans' light left them pale
ART = Path(__file__).resolve().parents[2] / "art/models"
PRE = "cathedral_treasury_"
GOLD, SILVER, WOOD, CLOTH = (.45, .34), (.3, .36), (0, .62), (0, .92) # How metallic, how rough
KINDS = { # finish, longest side of the picture in dots
    **{n: (SILVER, 512) for n in ("chalice_gilt", "chalice_basket", "chalice_wawel", "chalice_pewter", "chalice_abbot", "paten", "pyx", "antrim", "crosier_abbot")},
    "monstrance": (GOLD, 768), "altar_cross": (WOOD, 512), "three_bar": (WOOD, 512), "guild_butchers": (WOOD, 512), "guild_tailors": (WOOD, 512),
    "crosier": (WOOD, 512), "arm": (WOOD, 512), "bust": (WOOD, 512), "becket": (WOOD, 384), "flask": (CLOTH, 384),
    "mitre": (CLOTH, 768), "chasuble_red": (CLOTH, 768), "chasuble_green": (CLOTH, 768), "cope": (CLOTH, 768),
    "icon_deesis": (WOOD, 1024), "icon_hodegetria": (WOOD, 900), "icon_protection": (WOOD, 1024), "icon_nativity": (WOOD, 1024),
    "garden": (WOOD, 1024), "christ_risen": (WOOD, 512), "christ_wood": (WOOD, 768), "paul": (WOOD, 768),
}

for name, ((metal, rough), longest) in KINDS.items():
    folder = ART / (PRE + name)
    path = folder / f"{PRE}{name}.gltf"
    if not path.exists() or (len(sys.argv) > 1 and name not in sys.argv[1:]):
        continue
    made = json.loads(path.read_text())
    if made.get("extras", {}).get("slim"):
        continue
    kept = {}
    for material in made["materials"]:
        finish = material.setdefault("pbrMetallicRoughness", {})
        color = finish.get("baseColorTexture")
        if color is None and "emissiveTexture" in material:
            color = material["emissiveTexture"]
        for key in ("normalTexture", "occlusionTexture", "emissiveTexture", "emissiveFactor", "extensions"):
            material.pop(key, None)
        plain = finish.get("baseColorFactor") if color is None else None # Glass and stones have no picture
        if plain is None:
            material.pop("alphaMode", None)
        finish.clear()
        finish.update({"metallicFactor": metal, "roughnessFactor": rough})
        if plain is not None:
            finish["baseColorFactor"] = plain
        if color is not None:
            image = made["textures"][color["index"]]["source"]
            kept.setdefault(image, len(kept))
            finish["baseColorTexture"] = {"index": kept[image]}
            if name in GILDED:
                finish["baseColorFactor"] = [1, .86, .6, 1]
    pictures = []
    for image, i in kept.items():
        picture = Image.open(io.BytesIO((folder / made["images"][image]["uri"]).read_bytes())).convert("RGB")
        side = longest if len(kept) == 1 else round(longest * .6)
        picture.thumbnail((side, side), Image.LANCZOS)
        pictures.append((f"{name}{'_' + str(i) if i else ''}.jpg", picture))
    for old in folder.iterdir():
        if old.suffix != ".gltf" and old.suffix != ".bin":
            old.unlink()
    for file, picture in pictures:
        picture.save(folder / file, quality=82, optimize=True)
    made["images"] = [{"uri": file, "mimeType": "image/jpeg"} for file, _ in pictures]
    made["samplers"] = [{"magFilter": 9729, "minFilter": 9987}]
    made["textures"] = [{"sampler": 0, "source": i} for i in range(len(pictures))]
    made.pop("extensionsUsed", None)
    made["extras"] = {"slim": True}
    path.write_text(json.dumps(made, separators=(",", ":")))
    print(name, len(made["materials"]), "materials", sum(p.stat().st_size for p in folder.iterdir()) // 1024, "KB")
