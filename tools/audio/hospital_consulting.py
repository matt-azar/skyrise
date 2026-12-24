#!/usr/bin/env python3
"""Makes the consulting room's sounds: tools/audio/hospital_consulting.py [NAME...]

Clicks and squeaks of the five tests, the hearing test's tones, and everything the
stethoscope can hear. The stethoscope's loops are dull on purpose: they come through
a rubber tube.
"""
import subprocess
import sys
import tempfile

import soundfile
from synth import *

P = "hospital_consulting_"
made = {}


def sound(peak, quality=1):
    def keep(make):
        made[make.__name__] = (make, peak, quality)
        return make
    return keep


def wrap(length, *placed):
    """Lays sounds on a strip that repeats: what runs past the end comes in at the start."""
    n = int(length * RATE)
    out = np.zeros(n)
    for start, x, loud in placed:
        i = int(start * RATE) % n
        while len(x):
            part = x[:n - i]
            out[i:i + len(part)] += part * loud
            x, i = x[len(part):], 0
    return out


def tubed(x, high=700, low=35):
    """What a stethoscope leaves of a sound, repeating cleanly."""
    n = len(x)
    three = np.concatenate([x, x, x])
    return band(band(three, None, high, 3), low)[n:2 * n]


def thump(pitch, seconds=0.16, end=0.62):
    return decay(sine(slide(pitch, pitch * end, seconds, 0.5), seconds), seconds, 0.006)


def hush(seconds, low, high):
    return seamless(band(noise(seconds + 1), low, high), 1)


# The tests

@sound(0.5)
def lens():
    return mix(0.2, (0, ring(2300, METAL, 0.1), 0.35), (0.012, decay(band(noise(0.05), 1500, 7000), 0.03), 0.6), (0.07, ring(1500, METAL, 0.1), 0.25), (0.075, decay(band(noise(0.04), 900, 5000), 0.02), 0.5))


@sound(0.5)
def roller():
    out = [(i * 0.045, decay(band(noise(0.03), 700, 3500), 0.018), 0.4 + 0.2 * (i % 2)) for i in range(11)]
    return mix(0.75, *out, (0.52, ring(420, WOOD, 0.15), 0.7), (0, shape(band(noise(0.52), 300, 1200), 0.05, 0.1), 0.12))


@sound(0.5)
def pen():
    x = band(noise(0.34), 1800, 5200) * (0.35 + 0.65 * np.abs(sine(19, 0.34)))
    return shape(x, 0.01, 0.06)


@sound(0.45)
def relay():
    return mix(0.25, (0, ring(900, METAL, 0.12), 0.4), (0, decay(band(noise(0.05), 400, 3000), 0.03), 0.8), (0.03, ring(610, WOOD, 0.1), 0.5))


@sound(0.5)
def key():
    return mix(0.16, (0, ring(1250, METAL, 0.12), 0.3), (0, decay(band(noise(0.04), 600, 4500), 0.02), 0.8), (0.018, ring(380, WOOD, 0.1), 0.6))


@sound(0.4)
def loop_chronoscope():
    t = decay(band(noise(0.012), 2500, 8000), 0.006)
    return wrap(1.0, *[(i / 50, t, 0.7 + 0.3 * (i % 2)) for i in range(50)], (0, sine(100, 1.0), 0.05))


@sound(0.55)
def squeeze():
    air = shape(band(noise(0.34), 500, 2600), 0.03, 0.2) * np.linspace(1, 0.3, int(0.34 * RATE))
    return mix(0.42, (0, air, 0.6), (0.01, decay(sine(slide(210, 130, 0.2), 0.2), 0.16), 0.5), (0.3, ring(1700, METAL, 0.08), 0.1))


@sound(0.35)
def loop_valve():
    return hush(2.0, 2200, 7000)


@sound(0.7)
def beat():
    return mix(0.22, (0, thump(92, 0.14), 1), (0.0, decay(band(noise(0.05), 120, 700), 0.03), 0.35))


@sound(0.55)
def poise():
    return mix(0.14, (0, ring(1750, METAL, 0.1), 0.35), (0, decay(band(noise(0.03), 1500, 6000), 0.012), 0.6))


@sound(0.6)
def big_poise():
    return mix(0.35, (0, ring(620, METAL, 0.3), 0.6), (0.0, ring(300, WOOD, 0.2), 0.7), (0.0, decay(band(noise(0.06), 500, 3000), 0.04), 0.5))


@sound(0.5)
def beam():
    return mix(0.6, (0, ring(480, METAL, 0.55), 0.6), (0, decay(band(noise(0.05), 300, 2500), 0.03), 0.6))


@sound(0.5)
def ratchet():
    return mix(0.09, (0, decay(band(noise(0.03), 1200, 5200), 0.014), 0.8), (0, ring(1500, METAL, 0.07), 0.2))


@sound(0.5)
def pat():
    return mix(0.2, (0, decay(band(noise(0.12), 100, 900), 0.06), 0.9), (0, thump(170, 0.1), 0.5))


@sound(0.6)
def hammer():
    return mix(0.7, (0, thump(150, 0.14), 0.9), (0, decay(sine(slide(330, 410, 0.55, 0.3) + 14 * np.sin(2 * np.pi * 19 * times(0.55)), 0.55), 0.4), 0.4))


# Things in the room

@sound(0.55)
def plaster_off():
    return mix(0.3, (0, shape(band(noise(0.12), 700, 3500), 0.01, 0.08), 0.3), (0.09, ring(720, WOOD, 0.15), 0.8), (0.11, ring(1080, WOOD, 0.1), 0.3))


@sound(0.6)
def plaster_on():
    return mix(0.3, (0, ring(540, WOOD, 0.18), 0.9), (0, decay(band(noise(0.05), 300, 2000), 0.03), 0.5), (0.045, ring(830, WOOD, 0.1), 0.35))


@sound(0.5)
def bones():
    out = []
    at = 0.0
    for i in range(9):
        out.append((at, ring(dice.uniform(650, 1500), WOOD, 0.12), dice.uniform(0.3, 0.9)))
        at += dice.uniform(0.02, 0.07)
    return mix(0.75, *out)


@sound(0.5)
def scrawl():
    out = [(i * 0.09 + dice.uniform(0, 0.03), shape(band(noise(0.075), 1500, 4800), 0.01, 0.03), dice.uniform(0.3, 1)) for i in range(17)]
    return mix(1.75, *out, (1.62, decay(band(noise(0.06), 600, 4000), 0.02), 1))


@sound(0.6)
def tear():
    n = 0.32
    grains = band(noise(n), 1200, 8000) * (np.abs(band(noise(n), None, 70)) * 14).clip(0, 1)
    return shape(grains * np.linspace(0.5, 1, len(grains)), 0.01, 0.05)


@sound(0.4)
def bubble():
    x = sine(slide(520, 1250, 0.09, 0.6), 0.09)
    return mix(0.4, (0, shape(x, 0.01, 0.03), 0.6), (0.1, shape(sine(slide(700, 1500, 0.07, 0.6), 0.07), 0.01, 0.03), 0.4), (0.21, shape(sine(slide(600, 1700, 0.06, 0.6), 0.06), 0.01, 0.03), 0.3))


@sound(0.5)
def hook():
    return mix(0.35, (0, ring(1350, METAL, 0.3), 0.4), (0.05, thump(210, 0.1), 0.5), (0.02, shape(band(noise(0.15), 400, 1800), 0.02, 0.1), 0.15))


@sound(0.5)
def lick():
    return mix(0.5, (0, ring(2600, GLASS, 0.1), 0.2), (0.03, decay(band(noise(0.08), 900, 3500), 0.04), 0.6), (0.26, decay(band(noise(0.08), 700, 2500), 0.05), 0.35))


@sound(0.4)
def swivel():
    f = 620 + 90 * np.sin(np.linspace(0, 5, int(0.55 * RATE))) + dice.uniform(-20, 20, int(0.55 * RATE))
    return shape(sine(f, 0.55) * np.abs(sine(13, 0.55)) + 0.3 * band(noise(0.55), 300, 1500), 0.08, 0.2)


@sound(0.5)
def loop_reels():
    whir = sine(118, 2.0) * 0.2 + sine(236, 2.0) * 0.1
    return hush(2.0, 250, 1400) * 0.4 + whir * (1 + 0.2 * sine(2, 2.0)) + wrap(2.0, *[(i * 0.5, decay(band(noise(0.04), 800, 3000), 0.02), 0.25) for i in range(4)])


# What the stethoscope hears

def heart(rate, high, soft=0.0):
    beat_ = 60 / rate
    return tubed(wrap(beat_ * 4, *[(i * beat_, thump(62, 0.17), 1) for i in range(4)], *[(i * beat_ + 0.31 * min(beat_, 1), thump(84, 0.11), 0.7) for i in range(4)], (0, hush(beat_ * 4, 60, 260), 0.03 + soft)), high)


@sound(0.8)
def loop_heard_heart():
    return heart(64, 320)


@sound(0.7)
def loop_heard_company():
    """Somebody else's, slower, with breathing."""
    x = heart(50, 260)
    n = len(x)
    breath = band(noise(n / RATE), 150, 520) * np.clip(np.sin(np.linspace(0, 2 * np.pi, n)), 0, 1) ** 1.5
    return x + breath * 0.25


@sound(0.6)
def loop_heard_shaft():
    x = hush(6.0, 40, 160) * 2.5 + sine(55, 6.0) * 0.15 * (1 + 0.5 * sine(1 / 3, 6.0))
    cables = [(t, ring(p, [(1, 1, 1.2), (2.01, 0.4, 0.8), (3.03, 0.2, 0.5)], 1.6), 0.35) for t, p in ((0.6, 210), (2.9, 180), (4.4, 236))]
    return tubed(x + wrap(6.0, *cables), 620)


@sound(0.6)
def loop_heard_ward():
    """Ten sleepers, none of them in step."""
    n = int(12 * RATE)
    x = np.zeros(n)
    for i in range(10):
        cycles = [3, 2, 3, 4, 3, 2, 3, 4, 2, 3][i]
        swell = np.clip(np.sin(np.linspace(0, 2 * np.pi * cycles, n) + i * 1.7), 0, 1) ** 2
        low = 120 + 40 * i
        x += seamless(band(noise(13), low, low + 260), 1) * swell * (0.5 + 0.1 * (i % 3))
    snore = shape(sine(slide(78, 60, 0.9), 0.9) * np.abs(sine(27, 0.9)), 0.2, 0.3)
    return tubed(x + wrap(12, (2.2, snore, 0.5), (6.2, snore, 0.45), (10.2, snore, 0.5)), 720)


def tune(notes, beat_, length, voice, high):
    return tubed(wrap(length, *[(at * beat_, voice(note, long * beat_), 0.5) for at, note, long in notes]), high)


def tine(note, seconds):
    return ring(hertz(note), [(1, 1, 0.9), (2.0, 0.3, 0.5), (5.4, 0.08, 0.1)], 1.2)


@sound(0.5)
def loop_heard_children():
    """A music box, winding down and not minding."""
    line = [(0, 76, 1), (1, 79, 1), (2, 84, 1), (3, 83, 1), (4, 79, 1), (5, 76, 1), (6, 77, 1), (7, 81, 1), (8, 84, 1), (9, 79, 3), (12, 74, 1), (13, 77, 1), (14, 83, 1), (15, 81, 1), (16, 77, 1), (17, 74, 1), (18, 72, 3), (21, 67, 3)]
    return tune(line, 0.42, 24 * 0.42, tine, 1500)


@sound(0.5)
def loop_heard_xray():
    x = sum(sine(60 * k, 4.0) * w for k, w in ((1, 0.8), (2, 1), (4, 0.35), (6, 0.2)))
    return tubed(x * (1 + 0.15 * sine(0.5, 4.0)) + wrap(4.0, (1.1, made["relay"][0](), 1.2), (3.2, made["relay"][0](), 0.7)), 900)


@sound(0.6)
def loop_heard_darkroom():
    drops = [(t, decay(sine(slide(p, p * 1.7, 0.09, 0.5), 0.09), 0.07), 0.8) for t, p in ((0.3, 430), (1.52, 520), (2.7, 410), (4.02, 560), (5.1, 450))]
    return tubed(wrap(6.0, *drops) + hush(6.0, 200, 700) * 0.12, 1100)


@sound(0.6)
def loop_heard_lab():
    out = [(dice.uniform(0, 5), decay(sine(slide(f, f * 1.8, 0.06, 0.6), 0.06), 0.05), dice.uniform(0.2, 0.8)) for f in dice.uniform(230, 760, 70)]
    return tubed(wrap(5.0, *out) + hush(5.0, 150, 420) * 0.3, 1000)


@sound(0.5)
def loop_heard_theater():
    """A full house in 1889, applauding something that went well."""
    n = int(9 * RATE)
    claps = np.zeros(n)
    for at in dice.uniform(0, 9, 900):
        i = int(at * RATE)
        c = decay(band(noise(0.03), 500, 2200), 0.015) * dice.uniform(0.2, 1)
        claps[i:i + len(c)] += c[:n - i]
    swell = 0.12 + np.clip(np.sin(np.linspace(-0.6, 2 * np.pi - 0.6, n)), 0, 1)
    murmur = hush(9.0, 160, 480) * (0.35 + 0.2 * sine(1 / 1.5, 9.0))
    return tubed(claps * swell + murmur, 900)


@sound(0.5)
def loop_heard_surgery():
    """Somebody humming as they work."""
    line = [(0, 55, 2), (2, 59, 1), (3, 62, 2), (5, 60, 1), (6, 59, 2), (8, 57, 1), (9, 55, 3)]
    def hum(note, seconds):
        t = times(seconds + 0.1)
        f = hertz(note)
        return shape(sum(np.sin(2 * np.pi * f * k * t + 0.2 * np.sin(2 * np.pi * 5 * t)) / k ** 2 for k in (1, 2, 3)), 0.09, 0.14)
    return tune(line, 0.55, 14 * 0.55, hum, 700)


@sound(0.5)
def loop_heard_pharmacy():
    grind = hush(5.0, 300, 1100) * np.clip(sine(1.4, 5.0), 0, 1)
    clinks = [(t, ring(p, GLASS, 0.6), 0.4) for t, p in ((0.7, 930), (1.05, 1240), (3.3, 880))]
    return tubed(grind + wrap(5.0, *clinks), 1300)


@sound(0.5)
def loop_heard_lobby():
    """Somebody typing one form, then a page turned."""
    taps = [(t, ring(p, WOOD, 0.1), 0.8) for t, p in zip(np.cumsum(dice.uniform(0.09, 0.34, 17)), dice.uniform(420, 640, 17))]
    page = shape(band(noise(0.4), 500, 1500), 0.1, 0.2)
    return tubed(wrap(6.5, *taps, (4.6, ring(1100, BELL, 0.9), 0.3), (5.2, page, 0.8)) + hush(6.5, 90, 260) * 0.3, 1100)


@sound(0.5)
def loop_heard_night():
    """The switchboard: a far voice, plugs, a kettle."""
    n = int(7 * RATE)
    t = np.arange(n) / RATE
    voice = band(np.sign(np.sin(2 * np.pi * (190 + 25 * np.sin(2 * np.pi * 2 / 7 * t) + 14 * np.sin(2 * np.pi * 9 / 7 * t)) * t)), 280, 900)
    syllables = np.clip(np.sin(2 * np.pi * 26 / 7 * t) + 0.4 * np.sin(2 * np.pi * 11 / 7 * t), 0, 1) * (np.sin(2 * np.pi * 2 / 7 * t) > -0.35)
    plugs = [(at, ring(520, WOOD, 0.12), 0.9) for at in (0.4, 3.6, 3.9, 6.3)]
    return tubed(shape(voice * band(syllables, None, 14), 0.05, 0.05) * 0.6 + wrap(7.0, *plugs), 850)


@sound(0.6)
def loop_heard_window():
    n = int(8 * RATE)
    gust = 0.45 + 0.35 * np.sin(np.linspace(0, 2 * np.pi * 2, n)) + 0.2 * np.sin(np.linspace(0, 2 * np.pi * 5, n) + 1)
    horn = shape(sine(233, 0.7) + sine(294, 0.7), 0.1, 0.3)
    return tubed(hush(8.0, 90, 420) * gust * 1.6 + wrap(8.0, (3.1, horn, 0.05), (6.4, horn, 0.03)), 700)


@sound(0.6)
def loop_heard_pipes():
    knocks = [(t, ring(p, METAL, 0.5), 0.45) for t, p in ((0.5, 260), (0.68, 262), (3.4, 214), (4.2, 300))]
    gurgle = [(dice.uniform(0, 5), decay(sine(slide(f, f * 1.4, 0.14, 0.6), 0.14), 0.12), 0.5) for f in dice.uniform(110, 330, 34)]
    return tubed(hush(5.0, 180, 600) * 0.4 + wrap(5.0, *knocks, *gurgle), 900)


@sound(0.5)
def loop_heard_fair():
    """Thirty-eight, straight down: a merry-go-round organ."""
    line = [(i, 60 + n, 1) for i, n in enumerate((7, 12, 16, 14, 12, 11, 9, 12, 16, 19, 16, 12, 5, 9, 12, 14, 11, 7, 12, 7, 4, 0, 4, 7))]
    low = [(i, 36 + (0, 0, 5, 7, 5, 0, 7, 0)[i // 3], 1) for i in range(0, 24, 3)]
    def pipe(note, seconds):
        return organ(note, seconds * 0.9, 1)
    x = wrap(24 * 0.27, *[(at * 0.27, pipe(note, 0.27), 0.5) for at, note, _ in line + low])
    return tubed(x + hush(24 * 0.27, 120, 500) * 0.15, 900)


@sound(0.5)
def loop_heard_airport():
    """Forty, straight up: a chime, suitcase wheels, somebody being called."""
    chime = np.concatenate([ring(f, [(1, 1, 0.8), (2, 0.2, 0.4)], 0.45) for f in (523, 659, 784)])
    n = int(1.9 * RATE)
    t = np.arange(n) / RATE
    call = band(np.sign(np.sin(2 * np.pi * (175 + 20 * np.sin(2 * np.pi * 1.3 * t)) * t)), 300, 1000) * np.clip(np.sin(2 * np.pi * 3.7 * t), 0, 1)
    wheels = np.zeros(int(2.4 * RATE))
    for i in range(30):
        c = ring(240, WOOD, 0.06)
        wheels[int(i * 0.078 * RATE):][:len(c)] += c[:len(wheels) - int(i * 0.078 * RATE)]
    return tubed(wrap(8.0, (0.4, chime, 0.6), (2.0, shape(call, 0.05, 0.1), 0.35), (4.8, shape(wheels, 0.8, 0.8), 0.6)) + hush(8.0, 90, 300) * 0.35, 950)


@sound(0.5)
def loop_heard_wood():
    creaks = [(t, shape(sine(p + 8 * np.sin(np.linspace(0, 9, int(0.5 * RATE))), 0.5) * np.abs(sine(23, 0.5)), 0.1, 0.2), 0.7) for t, p in ((0.8, 150), (3.6, 122))]
    beetle = [(5.0 + i * 0.12, ring(700, WOOD, 0.06), 0.35) for i in range(5)]
    return tubed(wrap(6.5, *creaks, *beetle) + hush(6.5, 50, 160) * 0.35, 1000)


@sound(0.5)
def loop_heard_sea():
    n = int(9 * RATE)
    waves = np.clip(np.sin(np.linspace(0, 2 * np.pi * 2, n)), -0.4, 1) + 0.5
    return tubed(hush(9.0, 120, 1300) * waves ** 1.6, 1300)


@sound(0.5)
def loop_heard_line():
    """Down the telephone wires: a hum, and very small conversations."""
    x = sine(60, 6.0) * 0.25 + sine(180, 6.0) * 0.12
    for at, f in ((0.3, 410), (2.1, 530), (3.8, 370)):
        n = int(1.3 * RATE)
        t = np.arange(n) / RATE
        v = band(np.sign(np.sin(2 * np.pi * (f + 30 * np.sin(2 * np.pi * 3 * t)) * t)), 400, 1300) * np.clip(np.sin(2 * np.pi * 5.1 * t), 0, 1)
        x = x + wrap(6.0, (at, shape(v, 0.05, 0.2), 0.16))
    return tubed(x, 1400)


@sound(0.5)
def loop_heard_books():
    """Pages, and somebody reading under their breath."""
    n = int(6 * RATE)
    whisper = hush(6.0, 900, 1700) * np.clip(np.sin(np.linspace(0, 2 * np.pi * 21, n)) + 0.3 * np.sin(np.linspace(0, 2 * np.pi * 8, n)), 0, 1) ** 2
    page = shape(band(noise(0.45), 400, 1700), 0.15, 0.2)
    return tubed(whisper * 0.8 + wrap(6.0, (1.4, page, 0.6), (4.9, page, 0.5)), 1700)


@sound(0.5)
def loop_heard_hollow():
    """Something hollow and quite content."""
    return tubed(hush(5.0, 170, 230) * 1.4 + hush(5.0, 60, 120) + wrap(5.0, (1.2, ring(330, WOOD, 0.12), 0.4), (3.9, ring(300, WOOD, 0.12), 0.3)), 700)


@sound(0.5)
def loop_heard_metal():
    return tubed(hush(5.0, 60, 200) + wrap(5.0, (0.4, ring(196, METAL, 1.6), 0.4), (2.7, ring(147, METAL, 1.6), 0.4), (4.1, ring(220, [(1, 1, 1.2), (2.4, 0.4, 0.8)], 1.6), 0.3)), 800)


def tones():
    """Two pulses in one ear only."""
    for hertz_ in (250, 500, 1000, 2000, 4000):
        one = shape(sine(hertz_, 0.42), 0.04, 0.06)
        x = np.concatenate([one, silence(0.12), one])
        for ear in "lr":
            both = np.zeros((len(x), 2))
            both[:, "lr".index(ear)] = x * 0.6
            with tempfile.NamedTemporaryFile(suffix=".wav") as raw:
                soundfile.write(raw.name, both, RATE)
                subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", raw.name, "-c:a", "libvorbis", "-q:a", "2", str(OUT / f"{P}tone_{hertz_}_{ear}.ogg")], check=True)


for name, (make, peak, quality) in made.items():
    if len(sys.argv) > 1 and name not in sys.argv[1:]:
        continue
    save(f"loop_{P}{name[5:]}" if name.startswith("loop_") else P + name, make(), peak, quality)
if len(sys.argv) == 1 or "tones" in sys.argv:
    tones()
