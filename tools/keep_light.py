#!/usr/bin/env python3
"""Keeps the baked light of floors whose parts moved by a few millimeters, without baking.

  tools/keep_light.py [REF]            Lists the floors that differ from REF (origin/master), and why
  tools/keep_light.py [REF] --write    Keeps the light of those where nothing baked changed its shape
  tools/keep_light.py [REF] --write --moved FLOOR...  Also of these, where furniture was moved: its old
                                       shadow stays on the floor until the next bake

Run it after scripts/generate. A merged prop is unwrapped again when any part of it moves, which would put
its light in the wrong places. Where only points moved, by at most 6 mm (10 cm with --moved), the old
unwrapping is put back.
"""
import base64
import hashlib
import re
import subprocess
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
STAMP = "; built from "
MOST = 0.006
MOST_MOVED = 0.1
MESH = re.compile(r'"attribute_data": PackedByteArray\("([^"]*)"\),\n"format": (\d+),\n"index_count": (\d+),\n"index_data": PackedByteArray\("([^"]*)"\)'
                  r'(.*?)"vertex_count": (\d+),\n"vertex_data": PackedByteArray\("([^"]*)"\)', re.S)


def git(*arguments):
    return subprocess.run(["git", "-C", str(ROOT), *arguments], capture_output=True, text=True, check=True).stdout


def plain(text):
    lines = text.split("\n", 2)
    return lines[0] + "\n" + lines[2] if len(lines) > 2 and lines[1].startswith(STAMP) else text


def points(mesh):
    count = int(mesh[6])
    data = base64.b64decode(mesh[7])
    return np.frombuffer(data[:count * 12], dtype=np.float32).reshape(-1, 3), data[count * 12:]


def move_old(old, new, most):
    """The old mesh with its points where the new one has them, or nothing. For a mesh that was cut into
    other pieces when it was unwrapped again, though its shape is nearly the same."""
    if old[2] != new[2]:
        return None
    one, rest = points(old)
    two = points(new)[0]
    corners = np.unique(two, axis=0)
    for shift in (corners.mean(axis=0) - np.unique(one, axis=0).mean(axis=0), np.zeros(3)): # All of it may have moved.
        away = np.linalg.norm(one[:, None] + shift - two[None], axis=2)
        nearest = away.argmin(axis=1)
        if np.linalg.norm(shift) <= most and max(away.min(axis=1).max(), away.min(axis=0).max()) <= most \
                and len(np.unique(two[nearest], axis=0)) >= 0.98 * len(corners):
            break
    else:
        return None
    text = old[0]
    return text.replace(old[7], base64.b64encode(two[nearest].tobytes() + rest).decode())


def keep_unwrapping(old, new, most=MOST):
    """The new text with the old places on the lightmap, and whether that was possible."""
    before, after = list(MESH.finditer(old)), list(MESH.finditer(new))
    if len(before) != len(after):
        return new, False
    out, at = [], 0
    for a, b in zip(before, after):
        if a[2] == b[2] and a[4] == b[4] and a[6] == b[6] and len(a[1]) == len(b[1]):
            if np.abs(points(a)[0] - points(b)[0]).max(initial=0) > most:
                return new, False
            out += [new[at:b.start(1)], a[1]]
            at = b.end(1)
        else:
            text = move_old(a, b, min(most, 0.02))
            if text is None:
                return new, False
            out += [new[at:b.start()], text]
            at = b.end()
    return "".join(out) + new[at:], True


def key_of(floor):
    text = "".join(plain((ROOT / f"floors/{floor}/{name}").read_text()) for name in ("generated.tscn", "floor.tscn"))
    total = hashlib.md5(text.encode())
    for path in re.findall(r'type="PackedScene".* path="res://(game/[^"]+)"', text):
        total.update(plain((ROOT / path).read_text()).encode())
    return total.hexdigest()


def main():
    words = [w for w in sys.argv[1:] if not w.startswith("--")]
    write = "--write" in sys.argv
    moved = []
    if "--moved" in sys.argv:
        moved = [w for w in sys.argv[sys.argv.index("--moved") + 1:] if not w.startswith("--")]
        words = [w for w in words if w not in moved]
    ref = words[0] if words else "origin/master"
    changed = set(git("diff", "--name-only", ref, "--", "game/props/generated", "floors").split())
    bad = {}
    for path in sorted(changed):
        if not path.endswith("tscn") or path.endswith(("/lit.tscn", "/floor.tscn")) or not (ROOT / path).exists():
            continue
        try:
            old = git("show", f"{ref}:{path}")
        except subprocess.CalledProcessError:
            bad[path] = "new"
            continue
        new = (ROOT / path).read_text()
        # A floor's own meshes are its stairs and decks.
        text, kept = keep_unwrapping(plain(old), plain(new), MOST_MOVED if moved or path.startswith("floors/") else MOST)
        if not kept:
            bad[path] = "another shape"
        elif text != plain(new) and write:
            first, rest = text.split("\n", 1)
            inputs = new.split("\n", 2)[1].split(" as ")[0]
            (ROOT / path).write_text(f"{first}\n{inputs} as {hashlib.md5(text.encode()).hexdigest()}\n{rest}")
    for lit in sorted((ROOT / "floors").glob("*/lit.tscn")):
        floor = lit.parent.name
        text = lit.read_text()
        baked = re.search(r'metadata/bake_key = "(\w+)"', text)[1]
        key = key_of(floor)
        if key == baked:
            continue
        old_lit = git("show", f"{ref}:floors/{floor}/lit.tscn")
        used = plain((ROOT / f"floors/{floor}/generated.tscn").read_text())
        shapes = [p for p in bad if p in used]
        places = furniture(git("show", f"{ref}:floors/{floor}/generated.tscn"), used)
        say = []
        if f"floors/{floor}/generated.tscn" in bad:
            say.append("its stairs or decks have another shape")
        if shapes:
            say.append(f"{len(shapes)} props have another shape: " + ", ".join(Path(p).stem for p in shapes[:8]))
        if places:
            say.append(f"{len(places)} props moved, came or went: " + ", ".join(places[:12]))
        if not say or floor in moved:
            say.append("light kept" if write else "light can be kept")
            if write:
                lit.write_text(text.replace(baked, key))
        print(f"{floor}: " + "; ".join(say))


def furniture(old, new):
    """The props whose place differs."""
    def places(text):
        return {m[1]: m[2] for m in re.finditer(r'\[node name="([^"]+)" parent="Props" [^\]]*\]\n((?:(?!\[).*\n)*)', text)}
    one, two = places(old), places(new)
    return sorted(name for name in {*one, *two} if re.findall(r"^transform.*|^visible.*", one.get(name, "-"), re.M) != re.findall(r"^transform.*|^visible.*", two.get(name, "-"), re.M) or (name in one) != (name in two))


if __name__ == "__main__":
    main()
