#!/usr/bin/env python3
"""Fetches and prepares the pictures of the Cabinet of Moving Pictures, and draws
or computes what could not be found.

  uv run --with numpy --with pillow tools/theater/kinema.py            Everything
  uv run --with numpy --with pillow tools/theater/kinema.py discs horse   Some of it

The old pictures are in the public domain and come from Wikimedia Commons (see
docs/assets.csv). The thaumatrope, the puppets, two zoetrope strips and two
lantern slides are drawn here, and the sounds are arithmetic, so those are our
own work. Needs ffmpeg and rsvg-convert.
"""
import io
import json
import math
import os
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import wave
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent.parent
ART = ROOT / "art" / "kinema"
SOUNDS = ROOT / "art" / "sounds"
WORK = ROOT / "out" / "kinema"
FONTS = ROOT / "art" / "fonts"
API = "https://commons.wikimedia.org/w/api.php?"
AGENT = {"User-Agent": "asset-fetch/1.0"}

HORSE = "Eadweard Muybridge-Sallie Gardner 1878.jpg"
DISCS = {
    "cats": "Optical Toy, Phenakistiscope Disc with Cats and Donkey, ca. 1830 (CH 18607981).jpg",
    "dancer": "Optical Toy, Phenakistiscope Disc with Dancing Man, ca. 1835 (CH 18607977).jpg",
    "shapes": "Optical Toy, Phenakistiscope Disc with Geometric Shapes, ca. 1840 (CH 18607983).jpg",
}
# The strip's corners in the picture at 1920 across: top left, top right, bottom right, bottom left.
STRIPS = {
    "waltz": ("Print, Zoetrope Strip, Dancers, ca. 1860 (CH 18760339).jpg", [(31, 19), (1897, 18), (1893, 200), (36, 205)]),
    "dog": ("Print, Zoetrope Strip, Dog Catching Ball, ca. 1860 (CH 18760345).jpg", [(33, 32), (1888, 14), (1890, 197), (38, 226)]),
}
# The part of the picture that goes on the glass, in fractions of its width and height.
SLIDES = {
    "garden": ('"Beacon Hill House," Arthur Curtiss James house, Beacon Hill Road, Newport, Rhode Island. Vegetable garden LCCN2008675700.jpg', (0.135, 0.195, 0.86, 0.83)),
    "comet": ("Trouvelot - The great comet of 1881 - 1881.jpg", (0.085, 0.29, 0.915, 0.765)),
    "eclipse": ("Trouvelot - Total eclipse of the sun - 1878.jpg", (0.085, 0.09, 0.915, 0.885)),
}
SKELETON = "1659 Christiaan Huygens - figure1 for magic lantern.jpg"
GLASS = (1024, 768)


def fetch(title, width):
    """A picture from Commons, scaled there so that little is downloaded."""
    kept = WORK / ("".join(c if c.isalnum() else "_" for c in title)[-80:] + f"_{width}.jpg")
    if not kept.exists():
        WORK.mkdir(parents=True, exist_ok=True)
        ask = {"action": "query", "format": "json", "titles": "File:" + title, "prop": "imageinfo",
               "iiprop": "url|size", "iiurlwidth": width}
        page = open_url(API + urllib.parse.urlencode(ask))
        info = next(iter(json.loads(page)["query"]["pages"].values()))["imageinfo"][0]
        kept.write_bytes(open_url(info["thumburl"] if info["width"] > width else info["url"]))
    return Image.open(kept).convert("RGB")


def open_url(url):
    for wait in (3, 20, 60, 0):
        time.sleep(2)
        try:
            return urllib.request.urlopen(urllib.request.Request(url, headers=AGENT), timeout=60).read()
        except urllib.error.HTTPError as error:
            if error.code != 429 or wait == 0:
                raise
            time.sleep(wait)


def save(image, name, quality=80):
    ART.mkdir(parents=True, exist_ok=True)
    path = ART / name
    if name.endswith(".png"):
        image.save(path, optimize=True)
    else:
        while True:
            image.convert("RGB").save(path, quality=quality, optimize=True, progressive=True)
            if path.stat().st_size < 290_000:
                break
            quality -= 5
    print(name, image.size, path.stat().st_size // 1000, "KB")


def draw(svg, width, height):
    WORK.mkdir(parents=True, exist_ok=True)
    fonts = WORK / "fonts.conf" # Only the game's own fonts.
    fonts.write_text(f'<fontconfig><dir>{FONTS}</dir><cachedir>{WORK}</cachedir></fontconfig>')
    data = subprocess.run(["rsvg-convert", "-w", str(width), "-h", str(height)], input=svg.encode(),
                          capture_output=True, check=True, env=os.environ | {"FONTCONFIG_FILE": str(fonts)}).stdout
    return Image.open(io.BytesIO(data)).convert("RGBA")


def sample(image, x, y):
    """Reads a picture at fractional places."""
    data = np.asarray(image, dtype=np.float32)
    x = np.clip(x, 0, data.shape[1] - 1.001)
    y = np.clip(y, 0, data.shape[0] - 1.001)
    left, top = x.astype(int), y.astype(int)
    fx, fy = (x - left)[..., None], (y - top)[..., None]
    upper = data[top, left] * (1 - fx) + data[top, left + 1] * fx
    lower = data[top + 1, left] * (1 - fx) + data[top + 1, left + 1] * fx
    return Image.fromarray((upper * (1 - fy) + lower * fy).round().astype(np.uint8))


# Discs

def discs():
    """Each disc cut from its background, centered on its pivot hole and made truly round."""
    size = 1024
    for name, title in DISCS.items():
        scan = fetch(title, 1920)
        data = np.asarray(scan.filter(ImageFilter.GaussianBlur(3)), dtype=np.float32)
        paper = data[..., 0] - data[..., 2] > 12 # The background is a cold gray.
        rows, columns = np.nonzero(paper)
        middle = np.array([columns.min() + columns.max(), rows.min() + rows.max()]) / 2
        middle = pivot(data, middle)
        angles = np.arange(720) / 720 * 2 * np.pi
        reach = []
        for angle in angles:
            along = np.arange(1100, 500, -1)
            x = np.clip(middle[0] + np.sin(angle) * along, 0, paper.shape[1] - 1).astype(int)
            y = np.clip(middle[1] - np.cos(angle) * along, 0, paper.shape[0] - 1).astype(int)
            reach.append(along[np.argmax(paper[y, x])])
        reach = np.array(reach, dtype=float)
        # Keep only the slow wobble of a tilted round disc, not nicks in its edge.
        waves = np.fft.rfft(reach)
        waves[5:] = 0
        reach = np.fft.irfft(waves, len(reach))
        grid = (np.arange(size) + 0.5) / size * 2 - 1
        across, down = np.meshgrid(grid, grid)
        turn = np.arctan2(across, -down) % (2 * np.pi)
        edge = np.interp(turn, np.append(angles, 2 * np.pi), np.append(reach, reach[0]))
        far = np.minimum(np.hypot(across, down), 0.985) * edge
        save(sample(scan, middle[0] + np.sin(turn) * far, middle[1] - np.cos(turn) * far), f"disc_{name}.jpg")


def pivot(data, near):
    """The hole in the middle: the least paper-colored blob close by."""
    x, y = near.astype(int)
    patch = data[y - 60:y + 60, x - 60:x + 60]
    warm = patch[..., 0] - patch[..., 2]
    cold = warm < np.percentile(warm, 4)
    rows, columns = np.nonzero(cold)
    return np.array([x - 60 + np.median(columns), y - 60 + np.median(rows)])


# Zoetrope strips

def flatten(image, corners, size):
    """Pulls four corners out into a rectangle."""
    across, down = np.meshgrid((np.arange(size[0]) + 0.5) / size[0], (np.arange(size[1]) + 0.5) / size[1])
    a, b, c, d = (np.array(corner, dtype=float) for corner in corners)
    place = (a * ((1 - across) * (1 - down))[..., None] + b * (across * (1 - down))[..., None]
             + c * (across * down)[..., None] + d * ((1 - across) * down)[..., None])
    return sample(image, place[..., 0], place[..., 1])


def strips():
    size = (2048, 208)
    for name, (title, corners) in STRIPS.items():
        data = np.asarray(flatten(fetch(title, 1920), corners, size)).copy()
        # Where the strip's edge is torn, the gray behind it gets the paper's own color.
        top = data[:24].astype(int)
        torn = (top[..., 0] - top[..., 2] < 24) & (top.sum(axis=2) > 330)
        torn = np.asarray(Image.fromarray(torn).convert("L").filter(ImageFilter.MaxFilter(3))) > 0
        paper = np.percentile(data[:90], 70, axis=0)
        paper = np.stack([np.convolve(np.pad(paper[:, c], 40, "edge"), np.ones(81) / 81, "valid") for c in range(3)], axis=1)
        grain = np.random.default_rng(3).normal(0, 4, (24, size[0], 1))
        data[:24][torn] = (paper[None] + grain).clip(0, 255).astype(np.uint8)[torn]
        save(Image.fromarray(data), f"strip_{name}.jpg", 84)
    save(medallions(moth), "strip_moth.jpg", 88)
    save(medallions(stairs), "strip_stairs.jpg", 88)


def medallions(picture):
    """Twelve round pictures on one strip of paper, each a twelfth of a loop."""
    parts = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1968 200"><rect width="1968" height="200" fill="#e9dcb4"/>'
             '<path d="M0 6H1968M0 194H1968" stroke="#5a1a16" stroke-width="3"/>']
    for i in range(12):
        parts.append(f'<g transform="translate({82 + i * 164} 100)"><clipPath id="c{i}"><circle r="77"/></clipPath>'
                     f'<g clip-path="url(#c{i})">{picture(i / 12)}</g><circle r="77" fill="none" stroke="#2a1c14" stroke-width="3"/></g>')
    return draw("".join(parts) + "</svg>", 2048, 208)


def moth(at):
    turn = at * 360
    beat = 0.35 + 0.65 * abs(math.cos(at * math.pi * 4))
    rays = "".join(f'<path d="M0 0L{math.cos(a) * 120:.1f} {math.sin(a) * 120:.1f}L{math.cos(a + 0.13) * 120:.1f} {math.sin(a + 0.13) * 120:.1f}Z" fill="#d9a441" opacity="0.35"/>'
                   for a in (i * math.tau / 16 for i in range(16)))
    wing = ('<path d="M2 -9C16 -34 38 -34 40 -22C41 -10 22 0 3 3Z" fill="#efe6cc" stroke="#2a1c14" stroke-width="1.6"/>'
            '<path d="M3 2C18 2 28 12 22 21C16 27 6 18 2 9Z" fill="#c9b98e" stroke="#2a1c14" stroke-width="1.4"/>'
            '<circle cx="27" cy="-19" r="4.5" fill="#7a2018"/><circle cx="27" cy="-19" r="1.8" fill="#1a100c"/>')
    body = ('<ellipse cy="2" rx="3.6" ry="13" fill="#2a1c14"/><path d="M-1 -10C-5 -20 -9 -23 -13 -24M1 -10C5 -20 9 -23 13 -24" fill="none" stroke="#2a1c14" stroke-width="1.5"/>')
    return (f'<rect x="-80" y="-80" width="160" height="160" fill="#22333a"/>{rays}'
            '<circle r="21" fill="#f4d37a"/><circle r="13" fill="#fff3c9"/>'
            f'<g transform="rotate({turn}) translate(0 -46) rotate(78) scale(0.82)"><g transform="scale({beat:.3f} 1)">{wing}</g>'
            f'<g transform="scale({-beat:.3f} 1)">{wing}</g>{body}</g>')


def stairs(at):
    """A man going up. The stairs come down under him two at a time, for ever."""
    wide, high = 27.0, 19.0
    move = at * 2 % 1
    path = "M"
    for i in range(-6, 8):
        x, y = (i - move) * wide, 41 - (i - move) * high
        path += f"{x:.1f} {y:.1f}L{x + wide:.1f} {y:.1f}L"
    ground = path + "140 -80L140 120L-190 120Z"
    hip = (-3.0, -8.0)
    legs = []
    for lead in (0.5, 0.0):
        step = (at + lead) % 1
        if step < 0.5:
            foot = (wide * (0.72 - step * 2), 41 - high * (0.72 - step * 2) - high * 0.28)
        else:
            swing = (step - 0.5) * 2
            foot = (wide * (-0.28 + swing), 41 - high * (-0.28 + swing) - high * 0.28 - 16 * math.sin(swing * math.pi))
        legs.append(limb(hip, foot, 27.0, 27.0, 1, "#17110e" if lead == 0.0 else "#3a2a24", 8))
        legs.append(f'<path d="M{foot[0] - 4:.1f} {foot[1] - 1:.1f}h13" stroke="{"#17110e" if lead == 0.0 else "#3a2a24"}" stroke-width="6" stroke-linecap="round"/>')
    sway = math.sin(at * math.tau)
    arm = limb((0, -36), (13 + sway * 6, -14 - sway * 3), 14.0, 14.0, -1, "#17110e", 6)
    lamp = f'<circle cx="{17 + sway * 6:.1f}" cy="{-7 - sway * 3:.1f}" r="15" fill="#f4d37a" opacity="0.4"/><rect x="{13 + sway * 6:.1f}" y="{-13 - sway * 3:.1f}" width="8" height="11" rx="2" fill="#f4d37a" stroke="#17110e" stroke-width="1.6"/>'
    return ('<rect x="-80" y="-80" width="160" height="160" fill="#b9a878"/><circle cx="17" cy="-10" r="58" fill="#d9c78f"/>'
            f'<path d="{ground}" fill="#5a1a16" stroke="#2a1c14" stroke-width="2"/>{"".join(legs)}'
            '<path d="M-10 -5C-13 -22 -9 -40 0 -43C9 -42 9 -20 4 -4Z" fill="#17110e"/>'
            '<circle cx="4" cy="-50" r="7.5" fill="#17110e"/><path d="M-6 -54L15 -56M-2 -55L-3 -69L10 -70L11 -56Z" fill="#17110e" stroke="#17110e" stroke-width="3"/>'
            f'{lamp}{arm}')


def limb(start, end, upper, lower, bend, color, width):
    """Two bones from start to end with the joint pushed forward or back."""
    x, y = end[0] - start[0], end[1] - start[1]
    far = min(math.hypot(x, y), upper + lower - 0.1)
    along = (upper * upper - lower * lower + far * far) / (2 * far)
    out = math.sqrt(max(upper * upper - along * along, 0)) * bend
    x, y = x / math.hypot(x, y), y / math.hypot(x, y)
    joint = (start[0] + x * along + y * out, start[1] + y * along - x * out)
    return (f'<path d="M{start[0]:.1f} {start[1]:.1f}L{joint[0]:.1f} {joint[1]:.1f}L{end[0]:.1f} {end[1]:.1f}" fill="none" '
            f'stroke="{color}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"/>')


# The horse

def horse():
    """The twelve photographs, cut so that the mare stays in one place."""
    scan = fetch(HORSE, 3840)
    gray = np.asarray(scan.convert("L"), dtype=np.float32)
    # Each photograph's inside below its row of numbers, at 1800 across, scaled up.
    scale = 3840 / 1800
    lefts, tops = (114, 517, 921, 1328), (522, 804, 1089)
    # Tops count from the top of the card, which began 440 down in the measured sheet.
    cell = (480, 300)
    wide = 325
    high = wide * cell[1] / cell[0]
    ground = (6, 9, 4, 0, 9, 9, 11, 7, 10, 12, 13, 14) # How far each picture must rise for the track to stay level.
    sheet = Image.new("RGB", (cell[0] * 4, cell[1] * 3))
    middles = []
    for i in range(12):
        x0, y0 = lefts[i % 4], tops[i // 4] - 440
        body = gray[int((y0 + 60) * scale):int((y0 + 130) * scale), int((x0 + 8) * scale):int((x0 + 360) * scale)] < 85
        weight = body.sum(axis=0)
        columns = np.nonzero(weight > body.shape[0] * 0.45)[0] # The barrel and neck, not legs or tail.
        middles.append(x0 + 8 + (columns.min() + columns.max()) / 2 / scale)
    for i in range(12):
        x0, y0 = lefts[i % 4], tops[i // 4] - 440 + ground[i]
        left = np.clip(middles[i] - wide / 2, x0 + 2, x0 + 372 - wide)
        box = [v * scale for v in (left, y0, left + wide, y0 + high)]
        sheet.paste(scan.crop([round(v) for v in box]).resize(cell, Image.LANCZOS), (i % 4 * cell[0], i // 4 * cell[1]))
    save(sheet, "horse.jpg", 82)


# Lantern slides

def mask(image, round_=True):
    """Black paper around the picture, as on a real slide."""
    window = Image.new("L", (GLASS[0] * 2, GLASS[1] * 2))
    pen = ImageDraw.Draw(window)
    if round_:
        pen.ellipse((GLASS[0] - 740, GLASS[1] - 740, GLASS[0] + 740, GLASS[1] + 740), fill=255)
    else:
        pen.rounded_rectangle((36, 36, GLASS[0] * 2 - 36, GLASS[1] * 2 - 36), 90, fill=255)
    return Image.composite(image.convert("RGB"), Image.new("RGB", GLASS), window.resize(GLASS, Image.LANCZOS))


def fill(image, size=GLASS):
    scale = max(size[0] / image.width, size[1] / image.height)
    image = image.resize((math.ceil(image.width * scale), math.ceil(image.height * scale)), Image.LANCZOS)
    left, top = (image.width - size[0]) // 2, (image.height - size[1]) // 2
    return image.crop((left, top, left + size[0], top + size[1]))


def slides():
    for name, (title, (x0, y0, x1, y1)) in SLIDES.items():
        scan = fetch(title, 1280)
        part = scan.crop((int(x0 * scan.width), int(y0 * scan.height), int(x1 * scan.width), int(y1 * scan.height)))
        if name != "garden": # Prints are darker than painted glass.
            part = Image.eval(part, lambda v: min(255, int(255 * (v / 255) ** 0.72)))
        save(mask(fill(part), False), f"slide_{name}.jpg", 84)
    save(skeleton(), "slide_skeleton.jpg", 84)
    save(mask(draw(notice(), *GLASS), False), "slide_notice.jpg", 86)
    save(mask(draw('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 300">' + room(0) + "</svg>", *GLASS), False), "slide_room.jpg", 86)


def skeleton():
    """Huygens's four roundels as the four panes of a slipping slide."""
    page = fetch(SKELETON, 1280)
    scale = page.width / 1478
    sheet = Image.new("RGB", (1024, 1024))
    for i, (x, y, reach) in enumerate(((1133, 636, 164), (667, 621, 164), (463, 241, 158), (905, 262, 160))):
        part = page.crop([round(v * scale) for v in (x - reach, y - reach, x + reach, y + reach)]).resize((512, 512), Image.LANCZOS)
        ink = np.asarray(part.convert("L").filter(ImageFilter.GaussianBlur(0.8)), dtype=np.float32) / 255
        ink = np.clip((ink - 0.33) / 0.32, 0, 1)[..., None]
        grid = (np.arange(512) + 0.5) / 256 - 1
        far = np.hypot(*np.meshgrid(grid, grid))[..., None]
        glass = np.array([246, 226, 178]) * (1 - 0.35 * far ** 2) # Yellowed varnish.
        color = np.where(far < 0.9, glass * ink + np.array([20, 10, 6]) * (1 - ink), 0)
        sheet.paste(Image.fromarray(color.clip(0, 255).astype(np.uint8)), (i % 2 * 512, i // 2 * 512))
    return sheet


def notice():
    lines = [("LADIES AND GENTLEMEN", 32, 262), ("Kindly Remain Seated", 62, 362), ("THE PICTURE IS NOT OVER", 32, 440)]
    font = "Limelight"
    out = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 768"><defs><radialGradient id="g" r="0.75"><stop offset="0" stop-color="#e9c98a"/>'
           '<stop offset="0.6" stop-color="#b9783f"/><stop offset="1" stop-color="#5a1c18"/></radialGradient></defs><rect width="1024" height="768" fill="url(#g)"/>']
    for i in range(3):
        d = 66 + i * 13
        out.append(f'<rect x="{d}" y="{d}" width="{1024 - 2 * d}" height="{768 - 2 * d}" rx="{34 - i * 9}" fill="none" stroke="#2a0c0a" stroke-width="{(7, 2.5, 2)[i]}"/>')
    for side in (-1, 1): # A sunrise and its reflection.
        for i in range(-6, 7):
            a = i * 0.235
            out.append(f'<path d="M512 {384 + side * 262}L{512 + math.sin(a - 0.05) * 118:.1f} {384 + side * (262 - math.cos(a - 0.05) * 118):.1f}'
                       f'L{512 + math.sin(a + 0.05) * 118:.1f} {384 + side * (262 - math.cos(a + 0.05) * 118):.1f}Z" fill="#2a0c0a"/>')
        out.append(f'<circle cx="512" cy="{384 + side * 262}" r="30" fill="#2a0c0a"/>')
    out.append(f'<rect x="60" y="{384 + 263}" width="904" height="10" fill="none"/>')
    for text, size, y in lines:
        out.append(f'<text x="512" y="{y + 28}" font-family="{font}" font-size="{size}" fill="#230807" text-anchor="middle">{text}</text>')
    return "".join(out) + "</svg>"


def room(depth):
    """Chairs before a sheet, and on the sheet the same room. Only the pictures of it have anyone in."""
    out = ['<rect width="400" height="300" fill="#101a24"/><path d="M0 0L110 45H290L400 0Z" fill="#1a2733"/>'
           '<path d="M0 300L110 190H290L400 300Z" fill="#3a1a16"/><path d="M0 0L110 45V190L0 300Z" fill="#17232e"/><path d="M400 0L290 45V190L400 300Z" fill="#17232e"/>'
           '<rect x="110" y="45" width="180" height="145" fill="#243543"/>'
           '<path d="M104 178L118 196H282L296 178L330 300H70Z" fill="#f3d9a0" opacity="0.13"/>'
           '<rect x="126" y="52" width="148" height="113" fill="#f6e6bd"/><path d="M120 49H280" stroke="#7a5a2c" stroke-width="3"/>']
    if depth < 4:
        out.append(f'<g transform="translate(130 55) scale(0.35)">{room(depth + 1)}</g>')
    for row, (y, scale, count) in enumerate(((186, 0.42, 9), (208, 0.58, 8), (238, 0.8, 7), (276, 1.12, 6))):
        for i in range(count):
            x = 200 + (i - (count - 1) / 2) * 45 * scale
            if depth > 0 and row == 2 and i == 4:
                out.append(f'<g transform="translate({x:.1f} {y}) scale({scale})"><circle cy="-47" r="10" fill="#0a0808"/><path d="M-17 -8C-17 -33 -9 -37 0 -37C9 -37 17 -33 17 -8Z" fill="#0a0808"/></g>')
            out.append(f'<g transform="translate({x:.1f} {y}) scale({scale})"><rect x="-17" y="-30" width="34" height="26" rx="7" fill="#4a1213" stroke="#160606" stroke-width="2"/>'
                       '<path d="M-14 -4V16M14 -4V16" stroke="#160606" stroke-width="3"/></g>')
    return "".join(out)


# Paper things

def thaumatrope():
    """The bird and the cage, side by side. In the game one is on the back of the other."""
    ink = "#2a1c14"
    card = '<circle r="250" fill="#eadcb4"/><circle r="236" fill="none" stroke="#7a2018" stroke-width="5"/><circle r="226" fill="none" stroke="#7a2018" stroke-width="1.6"/>'
    feathers = "".join(f'<path d="M{x} {y}q12 9 25 3" fill="none" stroke="#8a5a14" stroke-width="3" stroke-linecap="round"/>'
                       for x, y in ((-34, -2), (-10, 6), (14, 12), (-26, 17), (-2, 25), (22, 30), (-14, 38)))
    bird = (f'<path d="M58 28C96 52 132 88 150 116C142 122 132 120 124 116C126 124 118 128 108 122C84 100 56 76 34 62Z" fill="#c8861c" stroke="{ink}" stroke-width="4" stroke-linejoin="round"/>'
            f'<path d="M-66 -58C-58 -92 -14 -96 2 -64C12 -42 48 -20 66 18C78 48 48 78 8 78C-40 78 -74 42 -72 2C-71 -20 -72 -38 -66 -58Z" fill="#f0bb35" stroke="{ink}" stroke-width="4.5"/>'
            f'<path d="M-66 18C-60 52 -30 74 8 76C-10 58 -40 50 -66 18Z" fill="#f8dc86"/>'
            f'<path d="M-22 -20C10 -28 52 0 92 62C60 62 4 62 -20 26C-32 8 -32 -12 -22 -20Z" fill="#dc9c22" stroke="{ink}" stroke-width="4"/>{feathers}'
            f'<path d="M-64 -66L-98 -54L-66 -46Z" fill="#c0683c" stroke="{ink}" stroke-width="4" stroke-linejoin="round"/>'
            f'<circle cx="-38" cy="-62" r="7.5" fill="{ink}"/><circle cx="-40.5" cy="-64.500" r="2.4" fill="#fff"/>'
            f'<path d="M-14 76L-18 104M12 77L10 104M-32 106q8 -8 14 -2q6 -6 14 2M-4 106q8 -8 14 -2q6 -6 14 2" fill="none" stroke="#a0522a" stroke-width="6" stroke-linecap="round"/>')
    bars = "".join(f'<path d="M{x} 138V-24C{x} -88 {x * 0.55:.0f} -140 0 -152" fill="none" stroke="{ink}" stroke-width="4.200"/>' for x in range(-126, 127, 28) if x)
    cage = (f'{bars}<path d="M0 -152V-172" stroke="{ink}" stroke-width="6"/><circle cy="-184" r="13" fill="none" stroke="{ink}" stroke-width="6"/>'
            f'<path d="M-126 -24H126M-126 58H126" stroke="{ink}" stroke-width="5"/><path d="M-104 109H104" stroke="#7a4a20" stroke-width="9" stroke-linecap="round"/>'
            f'<rect x="-140" y="136" width="280" height="24" rx="5" fill="#7a2018" stroke="{ink}" stroke-width="4.500"/><rect x="-124" y="160" width="248" height="11" fill="#c8a24a" stroke="{ink}" stroke-width="3.500"/>'
            f'<circle cy="-154" r="9" fill="#c8a24a" stroke="{ink}" stroke-width="3"/>')
    svg = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 512"><rect width="1024" height="512" fill="#eadcb4"/>'
           f'<g transform="translate(256 256)">{card}{bird}</g><g transform="translate(768 256)">{card}{cage}</g></svg>')
    save(draw(svg, 1024, 512), "thaumatrope.jpg", 86)


def puppets():
    """Three black paper figures, as white on nothing: the shadow shader only wants their shapes."""
    cat = ('<path d="M150 452C120 452 96 440 104 420C116 400 150 408 152 380C140 330 150 268 190 236C206 222 208 200 200 176'
           'C192 150 194 122 202 92C214 100 226 112 234 124C248 118 268 118 282 124C290 112 302 100 314 92C322 122 324 150 316 176'
           'C308 204 306 220 316 240C346 290 352 350 342 404C344 420 352 432 366 440C370 450 362 454 350 454L300 454C292 430 296 400 296 380'
           'C290 400 282 430 284 454L236 454C230 456 190 454 150 452Z"/>'
           '<path d="M334 440C380 450 424 430 430 390C436 350 404 330 412 296C416 276 438 268 450 284C456 294 446 304 438 300C430 312 464 344 458 396C450 456 390 482 330 462Z"/>')
    cat_cut = '<path d="M220 158q14 -14 28 0q-14 12 -28 0ZM268 158q14 -14 28 0q-14 12 -28 0Z"/><path d="M250 178h16l-8 10Z"/>'
    man = ('<path d="M222 60L286 56L290 108L306 110L304 120L206 124L205 114L220 112Z"/><path d="M226 118C222 140 214 146 208 156L220 160C220 176 222 186 240 186L244 196C214 204 202 230 200 268'
           'L190 372C186 400 200 404 214 402L208 478L176 486L176 494L238 494L250 410L268 410L276 494L336 494L336 486L306 478L306 400C322 400 330 392 326 372L312 258C308 220 300 202 276 194L280 180C296 170 296 134 290 114Z"/>'
           '<path d="M206 226C178 250 158 276 136 300L148 316C176 300 204 280 224 262Z"/>'
           '<path d="M140 292L146 494L139 494L132 296C128 250 122 220 126 168L134 168C134 220 136 250 140 292Z"/><path d="M130 176C112 230 110 270 122 300L150 300C158 262 152 226 134 176Z"/>')
    man_cut = '<path d="M256 214L244 262L256 300L268 262Z"/><path d="M216 100L292 96L292 103L217 107Z"/><path d="M236 146h13v5h-13Z"/>'
    bird = ('<path d="M44 250C76 240 100 226 126 226C140 200 172 196 192 216C214 224 236 224 252 214C262 160 300 92 372 44C366 72 368 84 384 88C372 104 372 116 386 124'
            'C370 136 368 150 378 162C356 172 350 188 356 202C340 212 330 226 332 240C386 250 436 276 478 316C440 312 424 318 420 332C400 322 386 326 380 340'
            'C356 316 330 306 304 308C262 318 214 306 184 276C170 262 156 256 136 254C108 252 76 256 44 250Z"/>')
    bird_cut = '<circle cx="154" cy="226" r="7"/><path d="M284 214C296 170 322 126 346 100C334 140 330 176 306 218ZM318 262C350 266 390 282 416 300C384 296 350 290 318 280Z"/>'
    parts = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1536 512">']
    for i, (shape, cut) in enumerate(((cat, cat_cut), (man, man_cut), (bird, bird_cut))):
        parts.append(f'<g transform="translate({i * 512} 0)"><mask id="m{i}"><rect width="512" height="512" fill="#fff"/><g fill="#000">{cut}</g></mask><g fill="#fff" mask="url(#m{i})">{shape}</g></g>')
    image = draw("".join(parts) + "</svg>", 768, 256)
    save(image.getchannel("A"), "puppets.png")
    # The town they walk through: also only its shape.
    roofs, x, steps = "M0 256V214", 0, [(38, 176), (30, 196), (52, 150), (26, 205), (44, 186), (34, 160), (60, 208), (46, 172), (30, 140), (48, 190), (40, 165), (64, 204)]
    chimneys = ""
    for wide, y in steps:
        roofs += f"L{x} {y + 14}L{x + wide / 2} {y}L{x + wide} {y + 14}"
        chimneys += f'<rect x="{x + wide * 0.68}" y="{y - 12}" width="6" height="22"/>'
        x += wide
    windows = "".join(f'<rect x="{x}" y="{y}" width="5" height="8" fill="#000"/>' for x, y in ((14, 204), (24, 204), (86, 178), (98, 196), (142, 212), (178, 186), (178, 204), (276, 198), (312, 166), (312, 184), (356, 214), (396, 190), (408, 208)))
    town = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 256"><rect width="512" height="256" fill="#000"/><g fill="#fff"><path d="{roofs}L512 256Z"/>{chimneys}<rect y="238" width="512" height="18"/>'
            f'<path d="M463 240V120h4V240ZM456 120L460 102H470L474 120Z"/></g><circle cx="465" cy="111" r="4" fill="#000"/>{windows}</svg>')
    save(draw(town, 512, 256).convert("L"), "town.png")


# Sounds

RATE = 44100


def write_sound(name, signal, peak):
    signal = signal / np.abs(signal).max() * peak
    WORK.mkdir(parents=True, exist_ok=True)
    path = WORK / f"{name}.wav"
    with wave.open(str(path), "wb") as file:
        file.setparams((1, 2, RATE, 0, "NONE", ""))
        file.writeframes((signal * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(path), "-c:a", "libvorbis", "-q:a", "4", "-map_metadata", "-1",
                    "-fflags", "+bitexact", "-flags:a", "+bitexact", str(SOUNDS / f"{name}.ogg")], check=True)
    print(name + ".ogg")


def hiss(count, low, high, random):
    """Noise between two pitches that joins up with itself."""
    spectrum = np.fft.rfft(random.uniform(-1, 1, count))
    pitch = np.fft.rfftfreq(count, 1 / RATE)
    return np.fft.irfft(spectrum / (1 + (low / np.maximum(pitch, 1)) ** 4) / (1 + (pitch / high) ** 4), count)


def sounds():
    random = np.random.default_rng(11)
    # One second is one turn: air past twelve slots, and a dry bearing with one tight spot.
    count = RATE * 4
    t = np.arange(count) / RATE
    air = hiss(count, 180, 1500, random) * (0.55 + 0.45 * np.sin(2 * np.pi * 12 * t) ** 2)
    bearing = hiss(count, 1800, 5200, random) * (0.12 + 0.5 * np.exp(-((t % 1) - 0.4) ** 2 / 0.004))
    hum = sum(np.sin(2 * np.pi * f * t) for f in (74, 111, 148)) * 0.012
    write_sound("loop_kinema_spin", air + bearing * 0.35 + hum, 0.5)
    # A wooden slide carrier pushed home: a scrape, then glass and wood against a stop.
    t = np.arange(int(RATE * 0.55)) / RATE
    scrape = hiss(len(t), 700, 3800, random) * np.clip(t / 0.05, 0, 1) * np.clip((0.24 - t) / 0.02, 0, 1) * 0.6
    late = np.maximum(t - 0.24, 0)
    stop = (t >= 0.24) * (np.sin(2 * np.pi * 310 * late) * np.exp(-late / 0.02) + 0.35 * np.sin(2 * np.pi * 2750 * late) * np.exp(-late / 0.05)
                          + 0.2 * np.sin(2 * np.pi * 4130 * late) * np.exp(-late / 0.035))
    write_sound("kinema_slide", scrape + stop, 0.7)
    # One hoof on packed dirt.
    t = np.arange(int(RATE * 0.16)) / RATE
    write_sound("kinema_hoof", sum(np.sin(2 * np.pi * f * t + f) * np.exp(-t / d) for f, d in ((118, 0.03), (205, 0.02), (560, 0.008)))
                + hiss(len(t), 500, 3000, random) * np.exp(-t / 0.012) * 1.2, 0.7)


PARTS = {"discs": discs, "strips": strips, "horse": horse, "slides": slides, "thaumatrope": thaumatrope, "puppets": puppets, "sounds": sounds}
if __name__ == "__main__":
    for part in sys.argv[1:] or PARTS:
        PARTS[part]()
