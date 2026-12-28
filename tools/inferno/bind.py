#!/usr/bin/env python3
"""Gives the models of B10 and B18 the game's own materials. Run it after the tools here have made a model, then again
once Godot has imported it, because its .import file has to exist.

  tools/inferno/bind.py
"""
import json
import struct
from pathlib import Path

MODELS = Path(__file__).resolve().parents[2] / "art/models"
SETS = {"inferno_b18_giant": "inferno_b18_giant", "inferno_b18_ice": "inferno_b18_ice", "inferno_b10_poets": "inferno_b10_bust"}


def bind(path, material):
    raw = path.read_bytes()
    size = struct.unpack("<I", raw[12:16])[0]
    told = json.loads(raw[20:20 + size])
    if told.get("materials", [{}])[0].get("name") != material:
        told["materials"] = [{"name": material}]
        for mesh in told["meshes"]:
            for primitive in mesh["primitives"]:
                primitive["material"] = 0
        words = json.dumps(told).encode()
        words += b" " * (-len(words) % 4)
        rest = raw[20 + size:]
        path.write_bytes(struct.pack("<4sII", b"glTF", 2, 20 + len(words) + len(rest)) + struct.pack("<I4s", len(words), b"JSON") + words + rest)
    card = path.with_name(path.name + ".import")
    if card.exists() and "_subresources={}" in card.read_text():
        file = f"res://art/materials/{material}.tres"
        card.write_text(card.read_text().replace("_subresources={}", '_subresources={\n"materials": {\n"%s": {\n"use_external/enabled": true,\n"use_external/fallback_path": "%s",\n"use_external/path": "%s"\n}\n}\n}' % (material, file, file)))
        print("bound", path.name)


for folder, material in SETS.items():
    for path in sorted((MODELS / folder).glob("*.glb")):
        bind(path, material)
