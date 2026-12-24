"""Drawing kit for the arcade's posters: shapes as masks, laid on with paint.

A `Canvas` is measured in units and drawn at `scale` dots a unit. Shapes (`poly`,
`oval`, `line`, `words` ...) return a mask, and `ink` lays paint through one.
"""
from __future__ import annotations

import math
import re
from collections.abc import Callable, Sequence
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
FONTS = ROOT / "art/fonts"

Point = tuple[float, float]
Color = tuple[int, int, int]
Stops = Sequence[tuple[float, str]]
Mask = Image.Image


def rgb(color: str) -> Color:
    color = color.lstrip("#")
    return int(color[0:2], 16), int(color[2:4], 16), int(color[4:6], 16)


def mix(a: str, b: str, share: float) -> str:
    return "#" + "".join(f"{round(p + (q - p) * share):02x}" for p, q in zip(rgb(a), rgb(b)))


def ramp(stops: Stops, place: np.ndarray) -> np.ndarray:
    """Colors along a list of (place, color)."""
    at = np.linspace(0, 1, 2048)
    keys = [stop[0] for stop in stops]
    table = np.stack([np.interp(at, keys, [rgb(stop[1])[i] for stop in stops]) for i in range(3)], -1)
    return table.astype(np.uint8)[np.clip(place * 2047, 0, 2047).astype(np.int32)]


class Linear:
    """A gradient from one point to another, in units."""

    def __init__(self, start: Point, end: Point, stops: Stops) -> None:
        self.start, self.end, self.stops = start, end, stops

    def image(self, box: tuple[int, int, int, int], scale: float) -> Image.Image:
        (ax, ay), (bx, by) = self.start, self.end
        dx, dy = bx - ax, by - ay
        size = dx * dx + dy * dy
        x = (np.arange(box[0], box[2], dtype=np.float32) / scale - ax) * dx / size
        y = (np.arange(box[1], box[3], dtype=np.float32) / scale - ay) * dy / size
        return Image.fromarray(ramp(self.stops, y[:, None] + x[None, :]))


class Radial:
    """A gradient outward from a point. `tall` squashes or stretches it."""

    def __init__(self, center: Point, radius: float, stops: Stops, tall: float = 1.0) -> None:
        self.center, self.radius, self.stops, self.tall = center, radius, stops, tall

    def image(self, box: tuple[int, int, int, int], scale: float) -> Image.Image:
        x = (np.arange(box[0], box[2], dtype=np.float32) / scale - self.center[0]) / self.radius
        y = (np.arange(box[1], box[3], dtype=np.float32) / scale - self.center[1]) / self.radius / self.tall
        return Image.fromarray(ramp(self.stops, np.sqrt(y[:, None] ** 2 + x[None, :] ** 2)))


Paint = str | Linear | Radial | Image.Image


def down(top: float, bottom: float, *stops: tuple[float, str] | str) -> Linear:
    """A gradient down the page. Plain colors are spread evenly."""
    return Linear((0, top), (0, bottom), spread(stops))


def spread(stops: Sequence[tuple[float, str] | str]) -> Stops:
    return [(i / max(len(stops) - 1, 1), stop) if isinstance(stop, str) else stop for i, stop in enumerate(stops)]


def smooth(points: Sequence[Point], closed: bool = True, steps: int = 12) -> list[Point]:
    """A flowing curve through every point."""
    count = len(points)
    result: list[Point] = []
    for i in range(count if closed else count - 1):
        near = [points[(i + k) % count] if closed else points[min(max(i + k, 0), count - 1)] for k in (-1, 0, 1, 2)]
        for step in range(steps):
            t = step / steps
            result.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t
                          + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(*near)))
    if not closed:
        result.append(points[-1])
    return result


def place(points: Sequence[Point], x: float, y: float, size: float = 1.0, turn: float = 0.0,
          flip: bool = False) -> list[Point]:
    """Moves, sizes and turns (degrees, clockwise) a shape drawn around 0, 0."""
    c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    result: list[Point] = []
    for px, py in points:
        px = -px if flip else px
        result.append((x + (px * c - py * s) * size, y + (px * s + py * c) * size))
    return result


def arc(x: float, y: float, rx: float, ry: float, start: float, end: float, steps: int = 48) -> list[Point]:
    """Points along an ellipse, in degrees clockwise from the right."""
    return [(x + rx * math.cos(math.radians(start + (end - start) * i / steps)),
             y + ry * math.sin(math.radians(start + (end - start) * i / steps))) for i in range(steps + 1)]


def soften(mask: Mask, radius: float) -> Mask:
    """A blur that stays quick when it is wide."""
    if radius < 8:
        return mask.filter(ImageFilter.GaussianBlur(radius))
    step = int(max(2, radius // 5))
    small = mask.resize((max(1, math.ceil(mask.width / step)), max(1, math.ceil(mask.height / step))), Image.Resampling.BOX)
    return small.filter(ImageFilter.GaussianBlur(radius / step)).resize(mask.size, Image.Resampling.BICUBIC)


def both(a: Mask, b: Mask) -> Mask:
    return ImageChops.multiply(a, b)


def minus(a: Mask, b: Mask) -> Mask:
    return ImageChops.multiply(a, ImageChops.invert(b))


def join(*masks: Mask) -> Mask:
    result = masks[0]
    for mask in masks[1:]:
        result = ImageChops.lighter(result, mask)
    return result


def lettering(text: str, font: str, tall: int, track: float = 0.0) -> Mask:
    """Text cut close to its edges. `track` spaces letters, in parts of the height."""
    face = ImageFont.truetype(str(FONTS / f"{font}.ttf"), tall)
    if track == 0.0:
        box = face.getbbox(text)
        result = Image.new("L", (int(box[2] - box[0]) + 8, int(box[3] - box[1]) + 8))
        ImageDraw.Draw(result).text((4 - box[0], 4 - box[1]), text, font=face, fill=255)
    else:
        gap = track * tall
        wide = int(face.getlength(text) + abs(gap) * len(text) + tall)
        result = Image.new("L", (wide, int(tall * 1.8)))
        pen = ImageDraw.Draw(result)
        x = tall * 0.4
        for i, letter in enumerate(text):
            pen.text((x, tall * 0.2), letter, font=face, fill=255)
            pair = text[i:i + 2]
            x += face.getlength(pair) - (face.getlength(pair[1]) if len(pair) > 1 else 0) + gap
    return result.crop(result.getbbox())


def bend(mask: Mask, where: Callable[[np.ndarray, np.ndarray], tuple[np.ndarray, np.ndarray]], wide: int, tall: int) -> Mask:
    """Redraws a mask. `where` gives, for each place (0 to 1) in the result, the place in the original."""
    v, u = np.mgrid[0:tall, 0:wide].astype(np.float32)
    x, y = where(u / wide, v / tall)
    found = ndimage.map_coordinates(np.asarray(mask, np.float32), [y * (mask.height - 1), x * (mask.width - 1)], order=1, cval=0)
    return Image.fromarray(np.clip(found, 0, 255).astype(np.uint8))


def arched(mask: Mask, lift: float) -> Mask:
    """Bows letters: feet stay level and the middle stands `lift` taller, or the ends do if it is negative."""
    most = 1 + abs(lift)

    def where(u: np.ndarray, v: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
        hump = 1 - (2 * u - 1) ** 2
        height = (1 + lift * hump if lift > 0 else 1 + abs(lift) * (1 - hump)) / most
        return u, (v - (1 - height)) / height
    return bend(mask, where, mask.width, int(mask.height * most))


def slanted(mask: Mask, lean: float) -> Mask:
    """Leans letters to the right by `lean` of their height."""
    extra = int(abs(lean) * mask.height)
    size = (mask.width + extra, mask.height)
    shift = -extra if lean > 0 else 0
    return mask.transform(size, Image.Transform.AFFINE, (1, lean, shift, 0, 1, 0), Image.Resampling.BILINEAR)


def noise(shape: tuple[int, int], cell: float, rng: np.random.Generator, octaves: int = 4) -> np.ndarray:
    """Clouds from 0 to 1. `cell` is the size of the largest puffs in dots."""
    total = np.zeros(shape, np.float32)
    weight, sum_of = 1.0, 0.0
    for _ in range(octaves):
        rows, columns = max(2, int(shape[0] / cell) + 2), max(2, int(shape[1] / cell) + 2)
        small = Image.fromarray(rng.random((rows, columns)).astype(np.float32))
        total += np.asarray(small.resize((shape[1], shape[0]), Image.Resampling.BICUBIC)) * weight
        sum_of += weight
        weight *= 0.5
        cell = max(cell / 2, 2)
    total /= sum_of
    low, high = np.percentile(total, (1, 99))
    return np.clip((total - low) / (high - low), 0, 1)


class Canvas:
    def __init__(self, wide: float, tall: float, seed: int, scale: float = 2.0) -> None:
        self.w, self.h, self.s = wide, tall, scale
        self.size = (round(wide * scale), round(tall * scale))
        self.image = Image.new("RGB", self.size)
        self.rng = np.random.default_rng(seed)

    # Shapes

    def blank(self) -> Mask:
        return Image.new("L", self.size)

    def all(self) -> Mask:
        return Image.new("L", self.size, 255)

    def _dots(self, points: Sequence[Point]) -> list[Point]:
        return [(x * self.s, y * self.s) for x, y in points]

    def poly(self, *shapes: Sequence[Point]) -> Mask:
        mask = self.blank()
        pen = ImageDraw.Draw(mask)
        for shape in shapes:
            pen.polygon(self._dots(shape), fill=255)
        return mask

    def blob(self, *shapes: Sequence[Point]) -> Mask:
        return self.poly(*[smooth(shape) for shape in shapes])

    def rect(self, *boxes: tuple[float, float, float, float], round_by: float = 0.0) -> Mask:
        """Boxes are x, y, width and height."""
        mask = self.blank()
        pen = ImageDraw.Draw(mask)
        for x, y, w, h in boxes:
            if w <= 0 or h <= 0:
                continue
            dots = (x * self.s, y * self.s, (x + w) * self.s - 1, (y + h) * self.s - 1)
            if dots[2] < dots[0] or dots[3] < dots[1]:
                continue
            if round_by:
                pen.rounded_rectangle(dots, round_by * self.s, fill=255)
            else:
                pen.rectangle(dots, fill=255)
        return mask

    def oval(self, *ovals: tuple[float, float, float, float]) -> Mask:
        """Ovals are center x, center y, and two radii."""
        mask = self.blank()
        pen = ImageDraw.Draw(mask)
        for x, y, rx, ry in ovals:
            pen.ellipse(((x - rx) * self.s, (y - ry) * self.s, (x + rx) * self.s, (y + ry) * self.s), fill=255)
        return mask

    def ring(self, x: float, y: float, r: float, wide: float, ry: float | None = None) -> Mask:
        tall = r if ry is None else ry
        return minus(self.oval((x, y, r, tall)), self.oval((x, y, r - wide, tall - wide)))

    def line(self, *lines: Sequence[Point], wide: float = 4.0, closed: bool = False) -> Mask:
        """Lines with round joints and ends."""
        mask = self.blank()
        pen = ImageDraw.Draw(mask)
        width = max(1, round(wide * self.s))
        r = width / 2
        for points in lines:
            dots = self._dots(list(points) + ([points[0]] if closed else []))
            pen.line(dots, fill=255, width=width, joint="curve")
            if width > 2:
                for x, y in (dots[0], dots[-1]) if len(dots) < 40 else dots:
                    pen.ellipse((x - r, y - r, x + r, y + r), fill=255)
        return mask

    def taper(self, *limbs: tuple[Point, Point, float, float]) -> Mask:
        """Capsules from one point to another with a radius at each end: arms, legs, branches."""
        mask = self.blank()
        pen = ImageDraw.Draw(mask)
        for (ax, ay), (bx, by), ra, rb in limbs:
            long = math.hypot(bx - ax, by - ay) or 1.0
            nx, ny = -(by - ay) / long, (bx - ax) / long
            pen.polygon(self._dots([(ax + nx * ra, ay + ny * ra), (bx + nx * rb, by + ny * rb),
                                    (bx - nx * rb, by - ny * rb), (ax - nx * ra, ay - ny * ra)]), fill=255)
            for x, y, r in ((ax, ay, ra), (bx, by, rb)):
                pen.ellipse(((x - r) * self.s, (y - r) * self.s, (x + r) * self.s, (y + r) * self.s), fill=255)
        return mask

    def put(self, mask: Mask, x: float, y: float) -> Mask:
        """A small mask on the page, its top left corner at a place in units."""
        page = self.blank()
        page.paste(mask, (round(x * self.s), round(y * self.s)))
        return page

    def words(self, text: str, font: str, x: float, y: float, wide: float | None = None, tall: float | None = None,
              align: float = 0.0, track: float = 0.0, lean: float = 0.0, turn: float = 0.0,
              shape: Callable[[Mask], Mask] | None = None) -> Mask:
        """Text whose letters fill `wide` by `tall` exactly, or keep their proportions if one is missing.
        `x` is the left edge, or the middle or right edge with `align` 0.5 or 1. `y` is the top."""
        cut = lettering(text, font, 300, track)
        if shape is not None:
            cut = shape(cut)
        if lean:
            cut = slanted(cut, lean)
        if wide is None:
            assert tall is not None
            wide = cut.width * tall / cut.height
        elif tall is None:
            tall = cut.height * wide / cut.width
        fitted = cut.resize((max(1, round(wide * self.s)), max(1, round(tall * self.s))), Image.Resampling.LANCZOS)
        x -= wide * align
        if turn:
            turned = fitted.rotate(-turn, Image.Resampling.BICUBIC, expand=True)
            x -= (turned.width - fitted.width) / 2 / self.s
            y -= (turned.height - fitted.height) / 2 / self.s
            fitted = turned
        return self.put(fitted, x, y)

    # Changes to shapes

    def grown(self, mask: Mask, by: float) -> Mask:
        """A shape made fatter, or thinner if `by` is negative."""
        box = mask.getbbox()
        if box is None:
            return mask
        pad = int(abs(by) * self.s) + 3
        box = (max(0, box[0] - pad), max(0, box[1] - pad), min(mask.width, box[2] + pad), min(mask.height, box[3] + pad))
        inside = np.asarray(mask.crop(box)) > 127
        away = ndimage.distance_transform_edt(~inside if by > 0 else inside)
        edge = by * self.s - away if by > 0 else away + by * self.s
        page = Image.new("L", mask.size)
        page.paste(Image.fromarray((np.clip(edge + 0.5, 0, 1) * 255).astype(np.uint8)), box[:2])
        return page

    def rim(self, mask: Mask, by: float) -> Mask:
        """An outline outside a shape."""
        return minus(self.grown(mask, by), mask)

    def slid(self, mask: Mask, dx: float, dy: float) -> Mask:
        page = Image.new("L", mask.size)
        page.paste(mask, (round(dx * self.s), round(dy * self.s)))
        return page

    def deep(self, mask: Mask, dx: float, dy: float) -> Mask:
        """A shape dragged out into a solid block."""
        dots = max(abs(dx), abs(dy)) * self.s
        result = mask
        done = 1.0 / dots
        while done < 1.0:
            step = min(done, 1.0 - done)
            result = ImageChops.lighter(result, self.slid(result, dx * step, dy * step))
            done += step
        return result

    def halftone(self, tone: np.ndarray, pitch: float, turn: float = 45.0) -> Mask:
        """Round dots that grow with `tone`, an array from 0 to 1 the size of the page."""
        c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
        k = 2 * math.pi / (pitch * self.s)
        x = np.arange(self.size[0], dtype=np.float32) * k
        y = np.arange(self.size[1], dtype=np.float32)[:, None] * k
        dots = (np.cos(x * c + y * s) + np.cos(y * c - x * s)) / 4 + 0.5
        return Image.fromarray((np.clip((tone * 1.04 - 0.02 - (1 - dots)) * pitch * 0.9 + 0.5, 0, 1) * 255).astype(np.uint8))

    def slope(self, start: Point, end: Point) -> np.ndarray:
        """Numbers running from 0 to 1 between two points."""
        dx, dy = end[0] - start[0], end[1] - start[1]
        size = dx * dx + dy * dy
        x = (np.arange(self.size[0], dtype=np.float32) / self.s - start[0]) * dx / size
        y = (np.arange(self.size[1], dtype=np.float32) / self.s - start[1]) * dy / size
        return np.clip(y[:, None] + x[None, :], 0, 1)

    def clouds(self, cell: float, octaves: int = 4) -> np.ndarray:
        return noise((self.size[1], self.size[0]), cell * self.s, self.rng, octaves)

    def tone(self, values: np.ndarray) -> Mask:
        return Image.fromarray((np.clip(values, 0, 1) * 255).astype(np.uint8))

    # Paint

    def ink(self, mask: Mask, paint: Paint, alpha: float = 1.0, mode: str = "normal", blur: float = 0.0,
            clip: Mask | None = None) -> None:
        box = mask.getbbox()
        if box is None:
            return
        if blur:
            pad = int(blur * self.s * 3) + 2
            box = (max(0, box[0] - pad), max(0, box[1] - pad), min(mask.width, box[2] + pad), min(mask.height, box[3] + pad))
        cut = mask.crop(box)
        if blur:
            cut = soften(cut, blur * self.s)
        if clip is not None:
            cut = ImageChops.multiply(cut, clip.crop(box))
        if alpha < 1.0:
            cut = cut.point([round(i * alpha) for i in range(256)])
        if isinstance(paint, str):
            fill = Image.new("RGB", cut.size, rgb(paint))
        elif isinstance(paint, Image.Image):
            fill = paint.crop(box)
        else:
            fill = paint.image(box, self.s)
        if mode != "normal":
            under = self.image.crop(box)
            blend = {"add": ImageChops.add, "screen": ImageChops.screen, "multiply": ImageChops.multiply}[mode]
            fill = blend(under, fill)
        self.image.paste(fill, box[:2], cut)

    def fill(self, paint: Paint) -> None:
        self.ink(self.all(), paint)

    def glow(self, mask: Mask, color: str, size: float, alpha: float = 1.0) -> None:
        self.ink(mask, color, alpha, "screen", size)

    def picture(self, image: Image.Image, x: float, y: float, wide: float, tall: float, crisp: bool = False,
                mask: Mask | None = None) -> None:
        """Lays a finished picture on the page."""
        size = (max(1, round(wide * self.s)), max(1, round(tall * self.s)))
        fitted = image.resize(size, Image.Resampling.NEAREST if crisp else Image.Resampling.LANCZOS)
        at = (round(x * self.s), round(y * self.s))
        if fitted.mode == "RGBA":
            self.image.paste(fitted, at, fitted)
        elif mask is not None:
            page = Image.new("RGB", self.size)
            page.paste(fitted, at)
            self.image.paste(page, (0, 0), mask)
        else:
            self.image.paste(fitted, at)

    def grain(self, amount: float, cell: float = 0.0) -> None:
        """Speckle, as from an airbrush or fast film."""
        pixels = np.asarray(self.image, np.float32)
        rough = self.rng.normal(0, amount, pixels.shape[:2]).astype(np.float32)
        if cell:
            rough = ndimage.gaussian_filter(rough, cell * self.s) * cell * self.s * 3
        self.image = Image.fromarray(np.clip(pixels + rough[:, :, None], 0, 255).astype(np.uint8))

    def small(self, text: str, x: float, y: float, tall: float, color: str, align: float = 0.0, font: str = "sign",
              track: float = 0.03, alpha: float = 1.0) -> None:
        """A plain line of text, `tall` measured over its capitals."""
        self.ink(self.words(text, font, x, y, tall=tall, align=align, track=track), color, alpha)

    def fit(self, text: str, x: float, y: float, wide: float, tall: float, color: str, font: str = "sign",
            align: float = 0.5, track: float = 0.03) -> None:
        """A line as tall as asked unless that would be too wide."""
        cut = lettering(text, font, 300, track)
        real = min(tall, wide * cut.height / cut.width)
        self.ink(self.words(text, font, x, y + (tall - real) / 2, tall=real, align=align, track=track), color)

    def chrome(self, mask: Mask, top: float, bottom: float, kind: str = "steel") -> None:
        """Airbrushed metal: a sky, a hard horizon and the ground, with a bright bevel."""
        looks: dict[str, Stops] = {
            "steel": [(0, "#0c2a6b"), (0.2, "#3f7fd6"), (0.44, "#e9f7ff"), (0.5, "#ffffff"), (0.52, "#1c1530"),
                      (0.66, "#6b3a5e"), (0.84, "#e9a98f"), (1, "#fff3dc")],
            "gold": [(0, "#7a3203"), (0.18, "#e08a1c"), (0.42, "#fff0a8"), (0.5, "#ffffff"), (0.52, "#5a1f08"),
                     (0.7, "#b8560f"), (0.9, "#ffd35c"), (1, "#fff6cf")],
            "ice": [(0, "#ffffff"), (0.35, "#bfeaff"), (0.55, "#58b4ea"), (0.75, "#1c5fae"), (1, "#a9f0ff")],
            "acid": [(0, "#f4ff5a"), (0.45, "#9be015"), (0.5, "#f8ffd0"), (0.53, "#0c3a1a"), (0.8, "#2fb04a"), (1, "#eaff8a")],
        }
        self.ink(mask, Linear((0, top), (0, bottom), looks[kind]))
        edge = minus(mask, self.slid(mask, 1.6, 2.2))
        self.ink(edge, "#ffffff", 0.85)
        self.ink(minus(mask, self.slid(mask, -1.8, -2.4)), "#1a0a20", 0.45)

    def sparkle(self, x: float, y: float, size: float, color: str = "#ffffff") -> None:
        self.glow(self.oval((x, y, size * 0.18, size * 0.18)), color, size * 0.12)
        thin = size * 0.035
        star = [(x, y - size), (x + thin, y - thin), (x + size * 0.7, y), (x + thin, y + thin), (x, y + size),
                (x - thin, y + thin), (x - size * 0.7, y), (x - thin, y - thin)]
        self.ink(self.poly(star), color)

    def finish(self, wide: int, tall: int, grain: float = 3.0, crisp: float = 60.0) -> Image.Image:
        """Scaled down to its final size with a little paper grain."""
        result = self.image.resize((wide, tall), Image.Resampling.LANCZOS)
        if crisp:
            result = result.filter(ImageFilter.UnsharpMask(0.8, int(crisp), 2))
        pixels = np.asarray(result, np.float32)
        rough = ndimage.gaussian_filter(self.rng.normal(0, 1, (tall, wide)), 0.6) * grain * 1.6
        return Image.fromarray(np.clip(pixels + rough[:, :, None], 0, 255).astype(np.uint8))


# The games' own dots

def _font_dots() -> dict[str, list[int]]:
    source = (ROOT / "game/arcade/pixel_font.gd").read_text()
    return {letter: [int(n) for n in rows.split(",")] for letter, rows in re.findall(r'"(.)": \[([\d, ]+)\]', source)}


FONT_DOTS: dict[str, list[int]] = _font_dots()


def dot_words(text: str) -> Mask:
    """Text in the arcade screens' own alphabet, one dot a pixel."""
    result = Image.new("L", (len(text) * 6 - 1, 7))
    for i, letter in enumerate(text.upper()):
        for y, row in enumerate(FONT_DOTS.get(letter, [0] * 7)):
            for x in range(5):
                if row & (16 >> x):
                    result.putpixel((i * 6 + x, y), 255)
    return result
