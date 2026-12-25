#!/usr/bin/env python3
"""Moves surfaces of a floor's props apart where two of them lie in the same plane, which flickers.

  tools/floors/apart.py mall [--check]

Looks at boxes of different materials in the same prop, on props that only this floor uses, and moves
one of them by 1.5 to 4.5 mm. It writes data/props/*.json. Where a Python layout writes the props, pass
`apart=True` to its `wprops` instead, which does the same. Afterwards: scripts/generate, then scripts/bake FLOOR.
"""
import collections
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
STEP = 0.0015
SMALLEST = 0.0004 # Square meters that show. Smaller overlaps are left alone.


def boxes_of(prop):
    """Index, material, extents and rounding of each box that lies straight."""
    out = []
    for i, b in enumerate(prop.get("boxes", [])):
        if b.get("turn") or b.get("shape", "box") != "box" or b["material"] == "none":
            continue
        (x, y, z), (w, h, d) = b["at"], b["size"]
        out.append((i, b["material"], ((x - w / 2, x + w / 2), (y, y + h), (z - d / 2, z + d / 2)), b.get("radius", 0)))
    return out


def close(a, b, gap=0.01):
    """Whether two boxes touch or nearly do."""
    return all(a[q][0] - gap < b[q][1] and b[q][0] - gap < a[q][1] for q in range(3))


def showing(boxes, one, two, grid=6):
    """The planes two boxes share, as (area that shows, axis, side)."""
    _, _, a, ra = one
    _, _, b, rb = two
    covers = None
    for axis in range(3):
        for side in (0, 1):
            if (axis == 1 and side == 0) or abs(a[axis][side] - b[axis][side]) > 0.0004:
                continue
            others = [q for q in range(3) if q != axis]
            low = [max(a[q][0] + ra, b[q][0] + rb) for q in others]
            high = [min(a[q][1] - ra, b[q][1] - rb) for q in others]
            if min(h - l for l, h in zip(low, high)) < 0.004:
                continue
            if covers is None:
                covers = [c for _, _, c, _ in boxes if close(a, c) and close(b, c)]
            seen = 0
            for u in range(grid):
                for v in range(grid):
                    at = [0.0] * 3
                    at[axis] = a[axis][side] + (0.001 if side else -0.001)
                    for q, l, h, step in zip(others, low, high, (u, v)):
                        at[q] = l + (step + 0.5) / grid * (h - l)
                    seen += not any(all(c[q][0] + 0.0005 < at[q] < c[q][1] - 0.0005 for q in range(3)) for c in covers)
            area = seen / grid ** 2 * (high[0] - low[0]) * (high[1] - low[1])
            if area > SMALLEST:
                yield area, axis, side


def faults(prop, about=None):
    """Every pair at fault as (area, one, two, axis, side), or only those of the box `about`."""
    boxes = boxes_of(prop)
    out = []
    for n, one in enumerate(boxes):
        if about is not None and one[0] != about:
            continue
        for two in boxes if about is not None else boxes[n + 1:]:
            if one[1] != two[1] and close(one[2], two[2]):
                out += [(area, one[0], two[0], axis, side) for area, axis, side in showing(boxes, one, two)]
    return out


def mend(prop):
    """Moves one box at a time, wherever that leaves the least area at fault around it."""
    stuck = set()
    for _ in range(4): # Moving one box can uncover another, so look again at the end.
        left = faults(prop)
        while left:
            worst = max(left)
            left.remove(worst)
            if worst in stuck:
                continue
            _, one, two, axis, side = worst
            best = None
            for which, sign in ((two, 1), (one, 1), (two, -1), (one, -1)):
                box = prop["boxes"][which]
                was = list(box["at"])
                before = sum(f[0] for f in faults(prop, which))
                for times in (1, 2, 3):
                    box["at"] = list(was)
                    box["at"][axis] = round(was[axis] + sign * times * STEP * (1 if side else -1), 5)
                    if box["at"][1] < 0 <= was[1]:
                        continue
                    gain = before - sum(f[0] for f in faults(prop, which))
                    if gain > 1e-9 and (best is None or gain > best[0] + 1e-9):
                        best = (gain, which, list(box["at"]))
                box["at"] = was
            if best is None:
                stuck.add(worst)
                continue
            prop["boxes"][best[1]]["at"] = best[2]
            left = [f for f in left if best[1] not in f[1:3]] + faults(prop, best[1])
    return faults(prop)


def main():
    floor, check = sys.argv[1], "--check" in sys.argv
    users = collections.defaultdict(set)
    for path in (ROOT / "data/floors").glob("*.json"):
        for item in json.loads(path.read_text()).get("props", []):
            users[item["kind"]].add(path.stem)
    for path in sorted((ROOT / "data/props").glob("*.json")):
        text = path.read_text()
        for kind, prop in json.loads(text)["props"].items():
            if users[kind] != {floor}:
                continue
            before = faults(prop)
            if not before:
                continue
            was = [list(b["at"]) for b in prop["boxes"]]
            after = mend(prop)
            print(f"{path.name} {kind}: {sum(f[0] for f in before):.4f} m2 in {len(before)} places, {sum(f[0] for f in after):.4f} left")
            # Only the numbers change, so that the file keeps its layout.
            start = re.search(r'"%s"\s*:\s*\{' % re.escape(kind), text).end()
            at = text.index('"boxes"', start)
            for b, old in zip(prop["boxes"], was):
                hit = re.compile(r'"at"\s*:\s*\[([^\]]*)\]').search(text, at)
                assert [float(q) for q in hit[1].split(",")] == [float(q) for q in old], kind
                if b["at"] != old:
                    text = text[:hit.start(1)] + ", ".join(f"{q:g}" for q in b["at"]) + text[hit.end(1):]
                at = hit.start(1) + 1
        if not check:
            assert json.loads(text)
            path.write_text(text)


if __name__ == "__main__":
    main()
