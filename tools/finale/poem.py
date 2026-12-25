#!/usr/bin/env python3
"""Writes the poem for the finale, and the lines shown between its levels.

  tools/finale/poem.py     -> data/finale/poem.json and data/finale/crossings.json

The Divine Comedy in Henry Wadsworth Longfellow's translation of 1867, in the public domain, from
Project Gutenberg's books 1001, 1002 and 1003. poem.json has {"inferno": [canto, ...], ...}, and
a canto is a list of its lines, so line 31 of Inferno V is poem["inferno"][4][30]. Longfellow's one
footnote is under "notes", by part, canto and line. His sonnets after the last canto are left out.
"""
import json
import re
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CACHE = Path.home() / ".cache/skyrise-tools/dante"
BOOKS = {"inferno": (1001, 34), "purgatorio": (1002, 33), "paradiso": (1003, 33)}
# The level ahead: part, canto, first line and last line.
CROSSINGS = {
    -11: ("inferno", 5, 31, 33), -12: ("inferno", 6, 7, 9), -13: ("inferno", 7, 25, 27), -14: ("inferno", 7, 106, 108), -15: ("inferno", 9, 115, 120),
    -16: ("inferno", 14, 28, 30), -17: ("inferno", 23, 64, 66), -18: ("inferno", 32, 22, 24),
    81: ("purgatorio", 13, 70, 72), 82: ("purgatorio", 16, 1, 6), 83: ("purgatorio", 18, 97, 100), 84: ("purgatorio", 19, 70, 72), 85: ("purgatorio", 22, 130, 132),
    86: ("purgatorio", 27, 25, 27), 87: ("paradiso", 2, 31, 33), 88: ("paradiso", 5, 100, 105), 89: ("paradiso", 8, 16, 21), 90: ("paradiso", 10, 139, 145),
    91: ("paradiso", 14, 97, 102), 92: ("paradiso", 18, 73, 78), 93: ("paradiso", 21, 28, 30), 94: ("paradiso", 22, 133, 135), 95: ("paradiso", 28, 16, 18),
}


def book(number):
    path = CACHE / f"{number}.txt"
    if not path.exists():
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(urllib.request.urlopen(f"https://www.gutenberg.org/cache/epub/{number}/pg{number}.txt", timeout=60).read())
    return path.read_text("utf-8-sig")


def cantos(text, part, notes):
    body = text.split("*** START OF")[1].split("*** END OF")[0]
    pieces = re.split(rf"^\s*{part}: Canto [IVXL]+\.?\s*$", body, flags=re.M | re.I)[1:]
    result = []
    for piece in pieces:
        lines = [re.sub(r"\s+", " ", line.strip()) for line in re.split(r"^\s*APPENDIX\s*$", piece, flags=re.M)[0].splitlines() if line.strip()]
        for i, line in enumerate(lines):
            if line.startswith("* "):
                at = next(k for k, other in enumerate(lines) if other.endswith("*"))
                lines[at] = lines[at][:-1]
                notes[f"{part} {len(result) + 1} {at + 1}"] = [line[2:]] + lines[i + 1:]
                lines = lines[:i]
                break
        assert len(lines) % 3 == 1, (part, len(result) + 1, len(lines))
        result.append(lines)
    return result


if __name__ == "__main__":
    poem, notes = {}, {}
    for part, (number, count) in BOOKS.items():
        poem[part] = cantos(book(number), part, notes)
        assert len(poem[part]) == count, (part, len(poem[part]))
        print(part, [len(c) for c in poem[part]])
    assert sum(len(c) for part in poem.values() for c in part) == 14233
    poem["notes"] = notes
    folder = ROOT / "data/finale"
    folder.mkdir(parents=True, exist_ok=True)
    (folder / "poem.json").write_text(json.dumps(poem, ensure_ascii=False, indent=0) + "\n")
    lines = {str(level): poem[part][canto - 1][first - 1:last] for level, (part, canto, first, last) in CROSSINGS.items()}
    (folder / "crossings.json").write_text(json.dumps(lines, ensure_ascii=False, indent="\t") + "\n")
