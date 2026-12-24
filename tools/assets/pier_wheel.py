#!/usr/bin/env python3
"""Shapes the bed of the Lighthouse Slide, which twists too smoothly for boxes.

  tools/assets/pier_wheel.py

Writes art/models/pier_wheel/chute.glb: worn boards with a track polished by coir mats.
"""
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/floors"))
import bowling_concourse_meshes as meshes
from pier_wheel import CHUTE, chute_path

# Across the bed from the outer boards to the tower: place, dip, and the color of the strip after it.
ACROSS = [(-1.0, 0.012, "5b4630"), (-0.72, 0.003, "76583a"), (-0.45, -0.004, "a07c50"), (-0.2, -0.007, "b38d5e"), (0.12, -0.007, "a47f53"), (0.4, -0.004, "7a5c3c"), (0.7, 0.003, "5e4831"), (1.0, 0.012, "")]
BOARD = 1.35 # Metres from one joint to the next.


def shade(color, by):
    return "".join("%02x" % max(0, min(255, round(int(color[i:i + 2], 16) * by))) for i in (0, 2, 4))


path, marks, along = [], [], 0.0
line = []
for p in chute_path(4): # A thin strip of its own at every joint between boards.
    if line:
        far = math.dist(line[-1], p)
        if int((along + far) / BOARD) != int(along / BOARD):
            line.append([line[-1][j] + (p[j] - line[-1][j]) * (1 - 0.012 / far) for j in range(3)])
        along += far
    line.append(p)
along = 0.0
for i, p in enumerate(line):
    a, b = line[max(i - 1, 0)], line[min(i + 1, len(line) - 1)]
    way = [b[j] - a[j] for j in range(3)]
    flat = math.hypot(way[0], way[2])
    side = (way[2] / flat, -way[0] / flat) # Toward the tower.
    path.append((p, side))
    along += math.dist(line[i - 1], p) if i else 0
    marks.append(int(along / BOARD))
top, under = [], []
for p, side in path:
    top.append([(p[0] + side[0] * s * CHUTE, p[1] + dip, p[2] + side[1] * s * CHUTE) for s, dip, _ in ACROSS])
    under.append([(x, p[1] - 0.045, z) for x, _, z in reversed(top[-1])])


def paint(i, j):
    joint = marks[i + 1] != marks[i]
    return shade(ACROSS[j][2], 0.45 if joint else 0.92 + 0.16 * ((marks[i] * 7) % 5) / 4)


bed = meshes.Model()
bed.patches(top, paint)
bed.patches(under, lambda i, j: "5a4a38")
ends = [top[-1], list(reversed(under[-1]))]
bed.patches(ends, lambda i, j: "6b563c")
if bed.normals[0][:, 1].mean() < 0:
    for i in range(len(bed.normals)):
        bed.normals[i] = -bed.normals[i]
        bed.triangles[i] = bed.triangles[i][:, ::-1]
meshes.OUT = ROOT / "art/models/pier_wheel"
meshes.write("chute", {"chute": bed}, rough=0.42)
print("up", bed.normals[0][:, 1].mean(), "under", bed.normals[1][:, 1].mean(), "end z", bed.normals[2][:, 2].mean())
