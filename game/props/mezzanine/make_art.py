#!/usr/bin/env python3
"""Makes the mezzanine's sounds, slides and globe. Only a tool: nothing in the game uses it.

  make_art.py sounds           The jukebox's records and the small noises
  make_art.py slides FOLDER    Ages the pictures from make_slides.gd like old film
  make_art.py globe LAND.json  Draws the globe from Natural Earth's ne_110m_land

Needs numpy, scipy, soundfile, Pillow and ffmpeg.
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools" / "audio"))
from synth import *

ART = ROOT / "art" / "mezzanine"


def notes_of(roll):
    return json.loads((ROOT / "data" / "music" / f"{roll}.json").read_text())["notes"]


def record(roll, melody, chords, start=0.0, seconds=75.0, slow=1.0, split=60, swing=True):
    """One side of a record: a piano roll played by a small lounge band."""
    out = silence(seconds + 3)
    t = times(seconds + 3)
    for at, length, note, loud in notes_of(roll):
        at = (at - start) * slow
        if 0 <= at < seconds:
            play = melody if note >= split else chords
            x = play(note, length * slow, loud)
            i = int(at * RATE)
            x = x[: len(out) - i]
            out[i:i + len(x)] += x
    if swing: # Brushes, felt more than heard.
        for i in range(int(seconds / 0.6)):
            out[int(i * 0.6 * RATE):][:int(0.08 * RATE)] += decay(band(noise(0.08), 5000), 0.05) * (0.05 if i % 2 else 0.025)
    out = room(out, 1.4, 0.3, 3500, tail=False)
    out *= np.minimum(np.clip((seconds + 2.5 - t) / 4, 0, 1), 1)
    out /= np.max(np.abs(out))
    # Dust in the groove.
    dust = np.zeros(len(out))
    for at in dice.uniform(0, seconds + 2, 90):
        dust[int(at * RATE):][:60] += dice.uniform(-1, 1) * np.exp(-np.arange(min(60, len(dust) - int(at * RATE))) / 9)
    return band(out, 60, 6500) + band(dust, 800, 7000) * 0.1 + band(noise(len(out) / RATE)[: len(out)], 1500, 6000)[: len(out)] * 0.004


def sounds():
    rolls = {
        "entertainer": lambda: record("entertainer", vibes, electric_piano, seconds=70),
        "daisy_bell": lambda: record("daisy_bell", vibes, strings, seconds=70),
        "gymnopedie": lambda: record("gymnopedie_1", electric_piano, strings, seconds=70, swing=False),
        "fur_elise": lambda: record("fur_elise", electric_piano, vibes, seconds=60),
        "moonlight": lambda: record("moonlight", strings, electric_piano, seconds=60, swing=False),
        "blank": lambda: record("daisy_bell", strings, vibes, seconds=62, slow=1.9, swing=False)[::-1] * 0.7,
    }
    for name, make in rolls.items():
        save(f"mezzanine/{name}", make(), 0.7, 1)
    save("mezzanine/chess_move", mix(0.3, (0, ring(520, WOOD, 0.2), 1), (0.0, decay(band(noise(0.1), 200, 1800), 0.03), 0.6)), 0.6)
    save("mezzanine/chess_take", mix(0.4, (0, ring(700, WOOD, 0.2), 0.7), (0.09, ring(480, WOOD, 0.25), 1)), 0.6)
    save("mezzanine/slide", mix(0.7, (0, decay(band(noise(0.1), 300, 3000), 0.04), 0.8), (0.12, ring(310, WOOD, 0.2), 0.8),
                                (0.3, ring(420, METAL, 0.2), 0.25), (0.34, decay(band(noise(0.2), 150, 1600), 0.08), 1)), 0.7)
    hum = sum(np.sin(2 * np.pi * f * times(3)) * a for f, a in ((60, 0.5), (120, 0.6), (240, 0.2)))
    save("mezzanine/loop_projector", seamless(hum * 0.25 + band(noise(3), 180, 1400) * 0.7, 0.5), 0.5)
    crackle = silence(5)
    for at in dice.uniform(0, 4.8, 70):
        crackle += mix(5, (at, decay(band(noise(0.05), 900, 7000), dice.uniform(0.004, 0.03)), dice.uniform(0.2, 1)))
    save("mezzanine/loop_fire", seamless(crackle * 0.6 + band(noise(5), 60, 420) * 1.2 * (1 + 0.3 * sine(0.6, 5)), 0.6), 0.6)
    save("mezzanine/ignite", mix(1.2, (0, decay(noise(0.02), 0.01), 0.5), (0.14, decay(noise(0.02), 0.01), 0.5), (0.3, shape(band(noise(0.8), 80, 900), 0.08, 0.6), 1)), 0.6)
    turn = band(noise(2.2), 250, 1500) * np.linspace(1, 0, int(2.2 * RATE)) ** 1.5 * (0.7 + 0.3 * np.sign(sine(slide(14, 2, 2.2), 2.2)))
    save("mezzanine/globe", shape(turn, 0.05, 0.4), 0.4)
    save("mezzanine/coin", mix(1.0, *[(0.02 + i * 0.11 * 0.9 ** i, ring(2300 + 300 * dice.random(), METAL, 0.3), 0.8 - 0.12 * i) for i in range(5)],
                               (0.62, ring(420, WOOD, 0.2), 0.9)), 0.6)
    save("mezzanine/drawer", shape(band(noise(0.35), 250, 2200), 0.1, 0.1) + mix(0.35, (0.29, ring(260, WOOD, 0.05), 2.0)), 0.5)
    save("mezzanine/dome", mix(0.8, (0, ring(1450, GLASS, 0.7), 0.7), (0.01, ring(2210, GLASS, 0.5), 0.3)), 0.4)
    pour = band(noise(1.8), 500, 3800) * (0.6 + 0.4 * band(noise(1.8), high=16) * 8) * 0.5 + sine(slide(420, 900, 1.8), 1.8) * 0.06
    save("mezzanine/pour", shape(pour, 0.1, 0.3), 0.5)
    save("mezzanine/hiss", shape(band(noise(1.6), 60, 800) * 0.4 + band(noise(1.6), 2500, 9000), 0.02, 1.2), 0.4)


def slides(folder):
    from PIL import Image, ImageFilter
    ART.mkdir(parents=True, exist_ok=True)
    for path in sorted(Path(folder).glob("*.png")):
        picture = Image.open(path).convert("RGB")
        wide = min(picture.width, picture.height * 3 // 2)
        left = (picture.width - wide) // 2
        picture = picture.crop((left, 0, left + wide, picture.height)).resize((960, 640), Image.LANCZOS).filter(ImageFilter.GaussianBlur(0.7))
        x = np.asarray(picture).astype(float) / 255
        glow = np.asarray(picture.filter(ImageFilter.GaussianBlur(14))).astype(float) / 255
        x = 1 - (1 - x) * (1 - glow * 0.16)
        grey = x.mean(axis=2, keepdims=True)
        x = grey + (x - grey) * 0.72 # The dyes fade, cyan first.
        x = np.clip(x, 0, 1) ** np.array([0.92, 1.02, 1.14]) * np.array([1.02, 0.93, 0.8]) + np.array([0.05, 0.025, 0.02])
        x = 0.5 + (x - 0.5) * 1.08
        rows, columns = np.mgrid[-1:1:640j, -1:1:960j]
        x *= (1 - 0.34 * (rows ** 2 + columns ** 2) ** 1.4 / 2)[..., None]
        grain = np.asarray(Image.fromarray((dice.normal(0.5, 0.16, (640, 960)).clip(0, 1) * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(0.6))) / 255 - 0.5
        x += grain[..., None] * 0.13
        for _ in range(7): # Hairs and dust.
            r, c = dice.integers(10, 620), dice.integers(10, 940)
            x[r:r + dice.integers(1, 4), c:c + dice.integers(1, 12)] += 0.25
        Image.fromarray((x.clip(0, 1) * 255).astype("uint8")).save(ART / f"slide_{path.stem}.jpg", quality=84, optimize=True)


def globe(source):
    from PIL import Image, ImageDraw, ImageFilter
    ART.mkdir(parents=True, exist_ok=True)
    big = (2048, 1024)
    spot = lambda p: ((p[0] + 180) / 360 * big[0], (90 - p[1]) / 180 * big[1])
    land = Image.new("L", big, 0)
    draw = ImageDraw.Draw(land)
    for feature in json.loads(Path(source).read_text())["features"]:
        shapes = feature["geometry"]["coordinates"]
        for rings in (shapes if feature["geometry"]["type"] == "MultiPolygon" else [shapes]):
            draw.polygon([spot(p) for p in rings[0]], fill=255)
            for hole in rings[1:]:
                draw.polygon([spot(p) for p in hole], fill=0)
    mask = np.asarray(land).astype(float) / 255
    shore = np.asarray(land.filter(ImageFilter.GaussianBlur(9))).astype(float) / 255
    mottle = np.asarray(Image.fromarray((dice.random((128, 256)) * 255).astype("uint8")).resize(big, Image.BICUBIC).filter(ImageFilter.GaussianBlur(14))).astype(float) / 255
    sea = np.array([34, 74, 60]) / 255 * (0.55 + 0.9 * mottle[..., None]) + shore[..., None] * (1 - mask[..., None]) * np.array([0.10, 0.12, 0.08])
    ground = np.array([196, 164, 104]) / 255 * (0.42 + 1.1 * mottle[..., None])
    x = sea * (1 - mask[..., None]) + ground * mask[..., None]
    edge = np.abs(np.asarray(land.filter(ImageFilter.GaussianBlur(1.2))).astype(float) / 255 - 0.5) < 0.3
    x[edge] = np.array([70, 48, 26]) / 255
    chart = Image.fromarray((x.clip(0, 1) * 255).astype("uint8"))
    draw = ImageDraw.Draw(chart, "RGBA")
    for i in range(0, 360, 15):
        draw.line([(i / 360 * big[0], 0), (i / 360 * big[0], big[1])], fill=(230, 210, 160, 60), width=2)
    for i in range(15, 180, 15):
        draw.line([(0, i / 180 * big[1]), (big[0], i / 180 * big[1])], fill=(230, 210, 160, 130 if i == 90 else 60), width=2)
    chart.resize((1024, 512), Image.LANCZOS).save(ART / "globe.jpg", quality=86, optimize=True)


if __name__ == "__main__":
    {"sounds": sounds, "slides": slides, "globe": globe}[sys.argv[1]](*sys.argv[2:])
