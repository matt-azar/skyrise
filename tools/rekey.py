#!/usr/bin/env python3
"""Keeps a floor's baked light after adding things that aren't part of it.

  tools/rekey.py FLOOR...

The light counts as out of date after any change to a floor's scene. A prop with
"moves": true is lit by probes and is never baked, so adding one changes nothing
in the light. This checks that such props are all that was added since
origin/master, and then writes the new key in lit.tscn. Otherwise it says why
the floor has to be baked. Run scripts/generate first.
"""
import hashlib
import json
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
BASE = "origin/master"
SCENES = re.compile(r'type="PackedScene".* path="res://(game/[^"]+)"')
KEY = re.compile(r'metadata/bake_key = "(\w+)"')
STAMP = re.search(r'const STAMP := "(.*)"', (ROOT / "game/core/building.gd").read_text()).group(1).replace('\\"', '"')


def before(path: str) -> str:
    run = subprocess.run(["git", "-C", str(ROOT), "show", f"{BASE}:{path}"], capture_output=True, text=True)
    return run.stdout if run.returncode == 0 else ""


def now(path: str) -> str:
    file = ROOT / path
    return file.read_text() if file.exists() else ""


def without_stamp(text: str) -> str:
    first, _, rest = text.partition("\n")
    return first + "\n" + rest.partition("\n")[2] if rest.startswith(STAMP) else text


def key_of(floor: str, read) -> str:
    """The same as Building.bake_key."""
    text = "".join(without_stamp(read(f"floors/{floor}/{name}")) for name in ("generated.tscn", "floor.tscn"))
    total = hashlib.md5(text.encode())
    for path in SCENES.findall(text):
        total.update(without_stamp(read(path)).encode())
    return total.hexdigest()


def kinds(read_all) -> dict:
    found = {}
    for text in read_all:
        found.update(json.loads(text).get("props", {}))
    return found


def why_not(floor: str) -> str:
    """The first change since BASE that baked light would show, or nothing."""
    path = f"data/floors/{floor}.json"
    old, new = json.loads(before(path)), json.loads(now(path))
    for part in old.keys() | new.keys():
        if part != "props" and old.get(part) != new.get(part):
            return f"its {part} changed"
    kept = [prop for prop in new["props"] if prop["id"] in {one["id"] for one in old["props"]}]
    if kept != old["props"]:
        return "props that were there changed, moved or went"
    files = [ROOT / "data/props.json", *sorted((ROOT / "data/props").glob("*.json"))]
    all_kinds = kinds(file.read_text() for file in files)
    for prop in new["props"]:
        if prop not in kept and not all_kinds.get(prop["kind"], {}).get("moves"):
            return f'{prop["id"]} has no "moves": true'
    if before(f"floors/{floor}/floor.tscn") != now(f"floors/{floor}/floor.tscn"):
        return "floor.tscn changed"
    for scene in set(SCENES.findall(before(f"floors/{floor}/generated.tscn"))):
        if without_stamp(before(scene)) != without_stamp(now(scene)):
            return f"{scene} changed"
    return ""


def main() -> None:
    failed = False
    for floor in sys.argv[1:]:
        lit = ROOT / "floors" / floor / "lit.tscn"
        if not lit.exists():
            print(f"{floor}: has no baked light")
            continue
        text = lit.read_text()
        new = key_of(floor, now)
        if KEY.search(text).group(1) == new:
            print(f"{floor}: light is up to date")
        elif KEY.search(before(f"floors/{floor}/lit.tscn")).group(1) != key_of(floor, before):
            print(f"{floor}: was waiting for a bake already")
            failed = True
        elif reason := why_not(floor):
            print(f"{floor}: needs a bake, because {reason}")
            failed = True
        else:
            lit.write_text(KEY.sub(f'metadata/bake_key = "{new}"', text))
            print(f"{floor}: light kept")
    sys.exit(failed)


if __name__ == "__main__":
    main()
