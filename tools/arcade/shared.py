"""Things several of the arcade's pictures need: people, skylines, brick and small print."""
from __future__ import annotations

import math
from collections.abc import Callable, Sequence
from dataclasses import dataclass

from paint import Canvas, Mask, Point, join, minus, place

Limb = tuple[Point, Point, float, float]


@dataclass(frozen=True)
class Game:
    title: str
    maker: str
    year: str
    draw: Callable[[Canvas, str], None] # Paints a "poster", "box", "label" or "marquee".


# Joints of a person 100 tall whose feet are at 0, 0, seen from the front or side.
POSES: dict[str, dict[str, Point]] = {
    "stand": {"head": (0, -91), "neck": (0, -80), "hip": (0, -48), "elbow_a": (-13, -64), "hand_a": (-12, -48),
              "elbow_b": (13, -64), "hand_b": (12, -48), "knee_a": (-5, -25), "foot_a": (-6, 0), "knee_b": (5, -25), "foot_b": (6, 0)},
    "walk": {"head": (4, -91), "neck": (2, -80), "hip": (0, -48), "elbow_a": (-10, -64), "hand_a": (-7, -49),
             "elbow_b": (12, -65), "hand_b": (20, -54), "knee_a": (-7, -25), "foot_a": (-18, -3), "knee_b": (9, -26), "foot_b": (13, 0)},
    "reach": {"head": (1, -91), "neck": (0, -80), "hip": (-1, -48), "elbow_a": (-12, -65), "hand_a": (-9, -50),
              "elbow_b": (13, -84), "hand_b": (19, -100), "knee_a": (-7, -25), "foot_a": (-12, 0), "knee_b": (6, -25), "foot_b": (8, 0)},
    "arms_up": {"head": (0, -91), "neck": (0, -80), "hip": (0, -48), "elbow_a": (-17, -86), "hand_a": (-19, -103),
                "elbow_b": (17, -86), "hand_b": (19, -103), "knee_a": (-8, -25), "foot_a": (-13, 0), "knee_b": (8, -25), "foot_b": (13, 0)},
    "point": {"head": (3, -91), "neck": (1, -80), "hip": (-2, -48), "elbow_a": (-12, -64), "hand_a": (-6, -52),
              "elbow_b": (16, -78), "hand_b": (32, -79), "knee_a": (-10, -25), "foot_a": (-17, 0), "knee_b": (8, -26), "foot_b": (10, 0)},
    "sit": {"head": (3, -50), "neck": (1, -39), "hip": (0, -6), "elbow_a": (-9, -22), "hand_a": (3, -12),
            "elbow_b": (12, -24), "hand_b": (17, -10), "knee_a": (19, -7), "foot_a": (18, 19), "knee_b": (22, -5), "foot_b": (25, 21)},
}


def person(c: Canvas, x: float, y: float, tall: float, pose: str = "stand", flip: bool = False, heavy: float = 1.0,
           coat: bool = False) -> Mask:
    """A whole figure as one silhouette."""
    size = tall / 100
    at = {name: place([spot], x, y, size, flip=flip)[0] for name, spot in POSES[pose].items()}
    k = size * heavy
    toe = -5 if flip else 5
    limbs: list[Limb] = [
        (at["neck"], at["head"], 3.2 * k, 3.4 * k),
        ((at["neck"][0] - 6.5 * k, at["neck"][1] + 5 * k), (at["hip"][0] - 3.5 * k, at["hip"][1]), 4.2 * k, 4.6 * k),
        ((at["neck"][0] + 6.5 * k, at["neck"][1] + 5 * k), (at["hip"][0] + 3.5 * k, at["hip"][1]), 4.2 * k, 4.6 * k),
        (at["neck"], at["hip"], 5 * k, 6 * k)]
    for side, way in (("a", -1), ("b", 1)):
        shoulder = (at["neck"][0] + (-way if flip else way) * 7 * k, at["neck"][1] + 4 * k)
        limbs += [(shoulder, at[f"elbow_{side}"], 3.6 * k, 2.8 * k), (at[f"elbow_{side}"], at[f"hand_{side}"], 2.8 * k, 2.2 * k),
                  (at["hip"], at[f"knee_{side}"], 5.4 * k, 3.8 * k), (at[f"knee_{side}"], at[f"foot_{side}"], 3.7 * k, 2.6 * k),
                  (at[f"foot_{side}"], (at[f"foot_{side}"][0] + toe * size, at[f"foot_{side}"][1] + 0.6 * size), 2.4 * k, 1.9 * k)]
    body = join(c.taper(*limbs), c.oval((*at["head"], 6.4 * size, 7.6 * size)))
    if coat:
        nx, ny = at["neck"]
        hx, hy = at["hip"]
        body = join(body, c.poly([(nx - 10 * k, ny + 3 * k), (nx + 10 * k, ny + 3 * k), (hx + 9 * k, hy), (hx + 13 * k, hy + 24 * size),
                                  (hx - 13 * k, hy + 24 * size), (hx - 9 * k, hy)]))
    return body


def skyline(c: Canvas, base: float, low: float, high: float, wide: tuple[float, float], start: float = 0.0,
            end: float | None = None, tops: bool = True) -> tuple[Mask, list[tuple[float, float, float, float]]]:
    """City roofs standing on `base`. Returns their mask and the buildings as x, y, width and height."""
    rng = c.rng
    finish = c.w if end is None else end
    buildings: list[tuple[float, float, float, float]] = []
    extras: list[Mask] = []
    x = start
    boxes: list[tuple[float, float, float, float]] = []
    lines: list[list[Point]] = []
    cones: list[list[Point]] = []
    while x < finish:
        w = float(rng.uniform(*wide))
        h = float(low + (high - low) * rng.random() ** 1.6)
        buildings.append((x, base - h, w, h))
        boxes.append((x, base - h, w + 1, h + 2))
        kind = int(rng.integers(0, 6)) if tops else 0
        if kind == 1:
            boxes += [(x + w * 0.2, base - h - w * 0.25, w * 0.6, w * 0.3), (x + w * 0.35, base - h - w * 0.5, w * 0.3, w * 0.3)]
            lines.append([(x + w / 2, base - h - w * 0.5), (x + w / 2, base - h - w * 1.3)])
        elif kind == 2 and w > 24:
            # A water tank on legs.
            tx, tw = x + w * 0.5, min(w * 0.4, 34)
            boxes.append((tx - tw / 2, base - h - tw * 1.5, tw, tw))
            cones.append([(tx - tw * 0.6, base - h - tw * 1.5), (tx, base - h - tw * 2), (tx + tw * 0.6, base - h - tw * 1.5)])
            lines += [[(tx - tw * 0.4, base - h), (tx - tw * 0.4, base - h - tw)], [(tx + tw * 0.4, base - h), (tx + tw * 0.4, base - h - tw)]]
        elif kind == 3:
            boxes.append((x + w * 0.15, base - h - w * 0.15, w * 0.7, w * 0.2))
        x += w
    extras.append(c.rect(*boxes))
    if lines:
        extras.append(c.line(*lines, wide=max(1.5, wide[0] * 0.05)))
    if cones:
        extras.append(c.poly(*cones))
    return join(*extras), buildings


def windows(c: Canvas, buildings: Sequence[tuple[float, float, float, float]], cell: tuple[float, float], share: float,
            fill: float = 0.5) -> Mask:
    """Lit windows on a skyline, a `share` of them."""
    panes: list[tuple[float, float, float, float]] = []
    for x, y, w, h in buildings:
        across = max(1, int((w - cell[0] * 0.6) / cell[0]))
        inset = (w - across * cell[0]) / 2
        for row in range(int(h / cell[1])):
            for column in range(across):
                if c.rng.random() < share:
                    panes.append((x + inset + (column + (1 - fill) / 2) * cell[0], y + (row + 0.5) * cell[1], cell[0] * fill, cell[1] * 0.55))
    return c.rect(*panes)


def burst(x: float, y: float, inner: float, outer: float, points: int, turn: float = 0.0, squash: float = 1.0) -> list[Point]:
    """A starburst like those on price tags."""
    return [(x + (outer if i % 2 else inner) * math.cos(math.pi * i / points + turn),
             y + (outer if i % 2 else inner) * math.sin(math.pi * i / points + turn) * squash) for i in range(points * 2)]


def rays(x: float, y: float, far: float, count: int, turn: float = 0.0) -> list[list[Point]]:
    """Wedges fanning out from a point, every other one left empty."""
    step = math.tau / (count * 2)
    return [[(x, y), (x + far * math.cos(turn + i * 2 * step), y + far * math.sin(turn + i * 2 * step)),
             (x + far * math.cos(turn + (i * 2 + 1) * step), y + far * math.sin(turn + (i * 2 + 1) * step))] for i in range(count)]


def crescent(c: Canvas, x: float, y: float, r: float) -> Mask:
    """Halfmoon's mark: a half moon over a line."""
    return minus(c.oval((x, y, r, r)), c.oval((x + r * 0.52, y - r * 0.2, r * 0.86, r * 0.86)))


def robot(c: Canvas, x: float, y: float, r: float) -> tuple[Mask, Mask]:
    """Tin Robot's mark: a square head with a wind-up key, and its eyes."""
    head = join(c.rect((x - r * 0.8, y - r * 0.62, r * 1.6, r * 1.35), round_by=r * 0.2),
                c.rect((x - r * 0.08, y - r, r * 0.16, r * 0.5)), c.oval((x, y - r, r * 0.17, r * 0.17)),
                c.rect((x - r, y - r * 0.2, r * 2, r * 0.45), round_by=r * 0.1))
    face = join(c.oval((x - r * 0.35, y - r * 0.1, r * 0.2, r * 0.2), (x + r * 0.35, y - r * 0.1, r * 0.2, r * 0.2)),
                c.rect((x - r * 0.42, y + r * 0.34, r * 0.84, r * 0.14)))
    return head, face


def kestrel(c: Canvas, x: float, y: float, r: float) -> Mask:
    """Kestrel's mark: a bird stooping, all angles."""
    return c.poly([(x - r * 1.2, y - r * 0.55), (x - r * 0.1, y - r * 0.18), (x + r * 0.15, y - r * 0.5), (x + r * 0.42, y - r * 0.2),
                   (x + r * 1.2, y - r * 0.75), (x + r * 0.62, y + r * 0.12), (x + r * 0.1, y + r * 0.32), (x - r * 0.05, y + r * 0.8),
                   (x - r * 0.28, y + r * 0.22)])


def lantern(c: Canvas, x: float, y: float, r: float) -> Mask:
    """Lantern Soft's mark: a lantern with a flame."""
    case = join(c.poly([(x - r * 0.5, y - r * 0.45), (x + r * 0.5, y - r * 0.45), (x + r * 0.62, y + r * 0.7), (x - r * 0.62, y + r * 0.7)]),
                c.rect((x - r * 0.72, y + r * 0.74, r * 1.44, r * 0.2)), c.poly([(x - r * 0.6, y - r * 0.5), (x, y - r * 0.85), (x + r * 0.6, y - r * 0.5)]),
                c.ring(x, y - r * 0.98, r * 0.2, r * 0.07))
    flame = c.blob([(x, y - r * 0.32), (x + r * 0.24, y + r * 0.2), (x, y + r * 0.5), (x - r * 0.24, y + r * 0.2)])
    return minus(case, flame)
