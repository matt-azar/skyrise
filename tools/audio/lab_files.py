#!/usr/bin/env python3
"""Makes the sounds of the secret lab's crates, briefing room and colonel's office.

  tools/audio/lab_files.py [NAME ...]     Needs numpy, scipy, soundfile and ffmpeg

The film's music is as long as the film, so run it again after recording new film lines.
"""
import json
import sys

import soundfile

from synth import *

ROOT = OUT.parents[1]
P = "lab_files_"


def pry():
    x = silence(1.5)
    t = 0.0
    while t < 1.25: # Dry wood giving, in jerks
        n = 0.05 + 0.1 * dice.random()
        f = 280 + 420 * dice.random() + 250 * t
        x = x + mix(1.5, (t, decay(band(noise(0.09), f, f * 2.2) + 0.4 * sine(slide(f * 0.6, f * 0.8, 0.09), 0.09), 0.06), 0.5 + 0.5 * t))
        t += n * (1.2 - t * 0.6)
    nails = [(0.35 + i * 0.27, ring(1500 + 300 * i, METAL, 0.3), 0.25) for i in range(4)]
    squeal = [(0.3 + i * 0.27, shape(sine(slide(900 + 120 * i, 1700 + 60 * i, 0.17) * (1 + 0.02 * sine(31, 0.17)), 0.17), 0.02, 0.05), 0.35) for i in range(4)]
    return room(x + mix(1.5, *nails, *squeal), 0.4, 0.2)


def thump(low=70, bright=900, seconds=0.5):
    return decay(sine(slide(low * 1.7, low, seconds, 0.4), seconds), seconds * 0.6) + decay(band(noise(seconds), 60, bright), seconds * 0.35) * 0.8


def panel():
    return room(mix(1.0, (0, thump(85, 1800), 1), (0.12, ring(210, WOOD, 0.4), 0.6), (0.17, thump(110, 2200, 0.25), 0.5)), 0.5, 0.25)


def shut():
    return room(mix(0.8, (0, thump(95, 1500), 1), (0.03, ring(260, WOOD, 0.3), 0.7)), 0.4, 0.2)


def crowbar():
    return room(ring(640, [(1, 1, 0.8), (2.76, 0.6, 0.5), (5.4, 0.35, 0.3), (8.9, 0.2, 0.15)], 1.1) + mix(1.1, (0, thump(200, 3000, 0.1), 0.4)), 0.5, 0.2)


def gate():
    hits = [(i * 0.085 + 0.02 * dice.random(), ring(700 + 500 * dice.random(), METAL, 0.5, 0.05), 0.5 + 0.4 * dice.random()) for i in range(9)]
    return room(mix(1.8, *hits, (0, band(noise(0.8), 1500, 7000) * np.exp(-times(0.8) * 5), 0.4)), 1.4, 0.4)


def lamp_far(): # A relay, somewhere down a very long room
    return room(mix(0.6, (0, thump(120, 1800, 0.2), 1), (0.01, ring(330, METAL, 0.3), 0.3)), 2.6, 0.9, 1600)


def penny():
    out = [(0.0, ring(3100, GLASS, 0.5), 0.6)]
    fall = shape(band(noise(3.0), 500, 1200), 0.6, 1.4) * 0.12
    for i in range(9):
        out.append((0.28 + i * 0.26 * 0.93 ** i, ring(2900 - 60 * i, GLASS, 0.3), 0.5 * 0.72 ** i))
    return room(mix(4.0, *out, (0.2, fall, 1)), 2.6, 0.6, 3000)


def penny_down():
    return room(mix(1.2, (0, ring(2500, GLASS, 0.4), 0.7), (0.16, ring(2620, GLASS, 0.3), 0.4), (0.25, ring(2560, GLASS, 0.3), 0.25)), 3.4, 1.6, 2200)


def hum_tune(): # What it hummed: a music box that has been asked to play something without corners
    notes = [62, 69, 66, 73, 71, 78, 74, 69, 67, 74, 71, 76, 73, 66, 69, 62]
    out = silence(17.5)
    t = 0.2
    for k, note in enumerate(notes * 2):
        f = hertz(note + 12 + (0 if k < 16 else 0.35))
        n = ring(f, [(1, 1, 1.6), (2.0, 0.28, 0.8), (3.02, 0.16, 0.5), (6.3, 0.1, 0.12)], 2.0)
        out += mix(17.5, (t, n, 0.6 + 0.3 * dice.random()))
        t += (0.46 if k % 4 != 3 else 0.7) * (1 + 0.02 * k / 4)
    pad = sum(sine(hertz(n) * (1 + 0.004 * np.sin(times(17.5) * 0.7 + n)), 17.5) for n in (50, 57, 62)) * 0.05
    return room(out + shape(pad, 3, 4), 1.2, 0.3)


def loop_saucer():
    t = times(4)
    x = 0.6 * sine(170 * (1 + 0.03 * np.sin(2 * np.pi * 9 * t)), 4) + 0.4 * band(noise(4), 700, 2600) * (0.6 + 0.4 * np.sin(2 * np.pi * 18 * t)) + 0.2 * sine(512, 4) * (0.5 + 0.5 * np.sin(2 * np.pi * 9 * t))
    return seamless(x, 0.5)


def wind():
    return room(mix(0.7, *[(i * 0.055, ring(2300 + 150 * (i % 3), METAL, 0.05), 0.7) for i in range(11)]), 0.25, 0.1)


def balloon():
    t = times(3.2)
    x = band(noise(3.2), 900, 5200) * (0.8 + 0.2 * np.sin(t * 40)) * np.minimum(t * 3, 1)
    creak = mix(3.2, *[(1.2 + i * 0.33, shape(sine(slide(500 + 90 * i, 640 + 110 * i, 0.14), 0.14), 0.02, 0.05), 0.35) for i in range(6)])
    return shape(x * 0.5 + creak, 0.1, 0.25)


def gas():
    x = sum(mix(1.6, (dice.random() * 1.0, shape(sine(slide(120 + 90 * dice.random(), 330, 0.09), 0.09), 0.01, 0.03), 0.8)) for _ in range(12))
    return room(x + shape(band(noise(1.6), 200, 900), 0.2, 1.0) * 0.25, 0.4, 0.2)


def egg(count=1):
    return room(mix(0.5, (0, ring(410, [(1, 1, 0.12), (2.3, 0.4, 0.06)], 0.3) + thump(150, 700, 0.3) * 0.4, 1)), 0.5, 0.3, 1400)


def egg_back():
    return band(room(mix(0.5, (0, ring(300, [(1, 1, 0.14), (2.2, 0.3, 0.05)], 0.3), 1)), 0.6, 0.5, 700), 60, 900)


def compasses():
    return mix(1.0, *[(dice.random() * 0.5, ring(3800 + 2500 * dice.random(), GLASS, 0.15), 0.25) for _ in range(26)])


def sash():
    x = band(noise(0.8), 200, 1400) * (0.7 + 0.3 * np.sin(times(0.8) * 90)) * np.minimum(times(0.8) * 6, 1)
    return room(mix(1.1, (0, shape(x, 0.05, 0.1), 0.6), (0.76, thump(130, 1500, 0.3), 1)), 0.4, 0.2)


def loop_elsewhere(): # The air on the other side of the window
    t = times(12)
    x = band(noise(12), 120, 700) * (0.55 + 0.45 * np.sin(2 * np.pi * t / 6)) + 0.12 * sine(hertz(57) * (1 + 0.003 * np.sin(t)), 12) + 0.08 * sine(hertz(64.2), 12) * (0.5 + 0.5 * np.sin(2 * np.pi * t / 4))
    return seamless(x, 2)


def spray():
    return shape(band(noise(0.9), 2500, 9000), 0.04, 0.2)


def tin():
    return room(mix(0.7, (0, band(noise(0.12), 1500, 6000) * np.exp(-times(0.12) * 25), 0.7), (0.05, ring(900, METAL, 0.5), 0.6)), 0.3, 0.15)


def hush(): # What a can of silence sounds like as it opens
    t = times(1.2)
    return shape(band(noise(1.2), 300, 6000) * np.exp(-t * 3) * (1 - np.exp(-t * 30)), 0.02, 0.3)


# The briefing room
def loop_projector():
    out = silence(4.0)
    for i in range(96): # 24 frames a second
        out += mix(4.0, (i / 24, decay(band(noise(0.03), 900, 5200), 0.02), 0.7 + 0.2 * (i % 2)), (i / 24 + 0.018, decay(band(noise(0.02), 300, 1800), 0.015), 0.5))
    hum = 0.18 * sine(120, 4) + 0.1 * sine(240, 4) + band(noise(4), 200, 900) * 0.16
    return out + hum


def motor():
    n = 1.1
    return shape(sine(slide(25, 120, n, 0.5), n) * 0.5 + band(noise(n), 200, 1600) * np.linspace(0, 0.5, int(n * RATE)), 0.02, 0.15) + mix(n, (0, thump(180, 2500, 0.1), 0.9))


def motor_off():
    n = 1.3
    return mix(n, (0, thump(170, 2500, 0.1), 0.9), (0.02, shape(sine(slide(115, 18, 1.1, 0.7), 1.1) + band(noise(1.1), 200, 1200) * np.linspace(0.5, 0, int(1.1 * RATE)), 0.02, 0.2), 0.6))


def loop_tail(): # The end of the film going round and slapping
    return mix(2.0, *[(i * 0.25, decay(band(noise(0.06), 700, 6000), 0.03), 1) for i in range(8)]) + 0.12 * sine(120, 2) + band(noise(2), 200, 900) * 0.1


def thread():
    return mix(0.6, *[(i * 0.035, decay(band(noise(0.02), 1500, 6000), 0.012), 0.6) for i in range(9)], (0.36, ring(1200, METAL, 0.12), 0.6))


def burn():
    t = times(1.8)
    crackle = sum(mix(1.8, (dice.random() * 1.5, decay(band(noise(0.02), 1500, 9000), 0.01), dice.random())) for _ in range(60))
    return shape(band(noise(1.8), 2500, 9000) * 0.35 * np.minimum(t * 2, 1) + crackle, 0.05, 0.3)


def pip():
    return shape(sine(1000, 0.1), 0.004, 0.01)


def slide_change():
    return room(mix(0.7, (0, ring(500, METAL, 0.12), 0.5), (0.05, band(noise(0.2), 500, 3000) * np.exp(-times(0.2) * 8), 0.5), (0.28, thump(170, 2600, 0.15), 1)), 0.25, 0.1)


def dimmer():
    return mix(0.8, (0, shape(band(noise(0.6), 300, 1500), 0.05, 0.1), 0.25), (0.62, thump(160, 2200, 0.12), 0.8))


def mic():
    return room(mix(0.6, (0, thump(120, 600, 0.2), 1), (0.22, thump(125, 650, 0.2), 0.9)), 1.1, 0.7, 2500)


def feedback():
    n = 1.3
    return room(shape(sine(1720, n) * np.linspace(0.05, 1, int(n * RATE)) ** 2 + 0.3 * sine(3440, n) * np.linspace(0, 1, int(n * RATE)) ** 3, 0.1, 0.1), 1.0, 0.4)


def flip():
    return mix(0.35, (0, decay(band(noise(0.06), 500, 4500), 0.04), 0.8), (0.07, ring(520, WOOD, 0.15), 0.8))


def music():
    """Cheerful until the last reel, and then only patient. It keeps time with files_film.json."""
    at, t = {}, 0.0
    for shot in json.loads((ROOT / "data/secret_lab/files_film.json").read_text())["shots"]:
        at[shot["id"]] = t
        t += shot.get("seconds") or shot["before"] + shot["after"] + soundfile.info(ROOT / f"art/voices/{shot['line']}.ogg").duration
    out = silence(t)

    def put(start, x, loud):
        i = int(start * RATE)
        n = min(len(x), len(out) - i)
        if n > 0:
            out[i:i + n] += x[:n] * loud
    beat = 60 / 132
    chords = [(60, [64, 67, 72]), (57, [60, 64, 69]), (62, [65, 69, 72]), (55, [65, 71, 74])]
    tune = [(0, 76), (0.5, 79), (1, 84), (2, 83), (2.5, 81), (3, 79), (4, 81), (4.5, 79), (5, 76), (6, 72), (7, 74), (8, 77), (8.5, 81), (9, 84), (10, 81), (11, 77), (12, 79), (12.5, 77), (13, 74), (14, 71), (15, 74)]
    start, stop = at["title"], at["card"] - 1.2
    b, k = start, 0
    while b < stop - beat:
        root_, chord = chords[k // 4 % 4]
        put(b, bass((root_ if k % 2 == 0 else root_ + 7) - 24, beat * 0.9, 1), 0.34)
        if k % 2: # A soft block on the off beat, and brushes
            for n in chord:
                put(b, vibes(n, beat * 0.5, 0.5), 0.10)
        put(b, decay(band(noise(0.1), 3000, 9000), 0.05), 0.10 if k % 2 else 0.05)
        b += beat
        k += 1
    q = 0
    while start + q * 16 * beat < stop:
        for when, note in tune:
            s = start + (q * 16 + when) * beat
            if s < stop - 0.4:
                put(s, vibes(note + (12 if q % 2 else 0), beat * 0.9, 1), 0.26 if q % 3 != 2 else 0.15)
                if q % 3 == 1:
                    put(s, strings(note, beat, 1), 0.12)
        q += 1
    put(stop, vibes(72, 2, 1), 0.3)
    put(stop, vibes(79, 2, 1), 0.2)
    # The last reel
    from_, end = at["hello"], at["end"]
    n = end + 2.5 - from_
    tt = times(n)
    low = sum(sine(hertz(m) * (1 + 0.004 * np.sin(tt * 0.5 + m)), n) for m in (36, 43, 48)) * 0.09
    put(from_, shape(low, 3, 2.5), 1)
    old, s = [76, 79, 84, 83, 81, 79, 81, 79, 76, 72, 74], from_ + 1.2
    i = 0
    while s < end - 1: # The same tune, as if remembered
        put(s, vibes(old[i % len(old)] - (0 if i < 14 else 0.4), 2.4, 1), 0.2)
        s += 1.55 if i % 4 != 3 else 2.9
        i += 1
    put(at["end"] + 0.4, vibes(72, 3, 1), 0.25)
    wow = 0.0016 * np.sin(2 * np.pi * 0.7 * times(t)) + 0.0004 * np.sin(2 * np.pi * 7 * times(t))
    where = np.clip(np.arange(len(out)) + np.cumsum(wow), 0, len(out) - 1)
    out = np.interp(where, np.arange(len(out)), out)
    pops = silence(t)
    for _ in range(int(t * 7)):
        j = dice.integers(0, len(pops) - 60)
        pops[j:j + 40] += dice.uniform(-1, 1) * np.hanning(40) * dice.random() ** 3
    return band(np.tanh(out * 1.4), 130, 5200) + pops * 0.25 + band(noise(t), 1500, 6000) * 0.012


# The colonel's office
def loop_red(): # Two bells and a buzz: it has never been a friendly telephone
    n = 1.6
    gate_ = (np.sin(2 * np.pi * 22 * times(n)) > 0).astype(float)
    x = silence(n)
    for i in range(35):
        x += mix(n, (i / 22, ring(1450 if i % 2 else 1840, [(1, 1, 0.35), (2.4, 0.5, 0.2), (4.1, 0.3, 0.1)], 0.5), 0.6))
    return room(mix(4.2, (0, shape(x * (0.8 + 0.2 * gate_), 0.005, 0.1), 1)), 0.5, 0.2, tail=False)


def breath():
    t = times(3.4)
    return shape(band(noise(3.4), 300, 1500) * (0.12 + 0.88 * np.sin(np.pi * np.clip((t % 1.7) / 1.5, 0, 1)) ** 2), 0.3, 0.4)


def dial():
    return decay(band(noise(0.03), 1800, 7000), 0.012) + mix(0.03, (0, ring(2600, METAL, 0.03), 0.3))


def bolts():
    return room(mix(0.9, (0, ring(420, METAL, 0.3), 0.6), (0.02, thump(110, 1600, 0.25), 1), (0.32, ring(380, METAL, 0.3), 0.6), (0.33, thump(90, 1500, 0.3), 1)), 0.4, 0.2)


def stuck():
    return room(mix(0.4, (0, thump(150, 1400, 0.15), 1), (0.09, thump(140, 1200, 0.12), 0.7)), 0.3, 0.15)


def lamp():
    return mix(0.3, (0, decay(band(noise(0.04), 1500, 7000), 0.02), 0.7), (0.05, ring(1700, METAL, 0.1), 0.5))


def model_hum():
    n = 4.0
    t = times(n)
    x = sum(sine(hertz(m) * (1 + 0.006 * np.sin(2 * np.pi * 0.6 * t + m)), n) for m in (57, 64.1, 69, 73.2)) * 0.25
    return room(shape(x, 1.2, 1.8), 1.0, 0.4)


def pip_on(): # One more of the eight lamps on the last drawer
    return ring(880, [(1, 1, 0.5), (3, 0.2, 0.2)], 0.7)


def last_drawer():
    return room(mix(2.0, (0, ring(660, BELL, 1.0), 0.3), (0.35, thump(120, 1500, 0.2), 0.8), (0.5, shape(band(noise(0.7), 150, 900), 0.1, 0.2), 0.5), (1.18, thump(90, 1200, 0.3), 0.7)), 0.5, 0.25)


def stamp():
    return room(mix(0.4, (0, thump(130, 1800, 0.2), 1), (0.01, ring(300, WOOD, 0.2), 0.5)), 0.25, 0.1)


def globe():
    t = times(3.4)
    return shape(band(noise(3.4), 250, 1100) * np.exp(-t * 0.9) * (0.75 + 0.25 * np.sin(2 * np.pi * np.cumsum(9 * np.exp(-t * 0.8)) / RATE)), 0.03, 0.6)


QUIET = {"loop_lab_files_projector": 0.5, "loop_lab_files_tail": 0.5, "loop_lab_files_elsewhere": 0.6}
MADE = {**{P + f.__name__: f for f in (pry, panel, shut, crowbar, gate, lamp_far, penny, penny_down, hum_tune, wind, balloon, gas, egg, egg_back, compasses, sash, spray, tin, hush, motor, motor_off, thread, burn, pip, slide_change, dimmer, mic, feedback, flip, music, breath, dial, bolts, stuck, lamp, model_hum, pip_on, last_drawer, stamp, globe)},
        **{"loop_" + P + f.__name__.removeprefix("loop_"): f for f in (loop_saucer, loop_elsewhere, loop_projector, loop_tail, loop_red)}}
rows = (ROOT / "docs/assets.csv").read_text()
for name, make in MADE.items():
    if len(sys.argv) > 1 and not any(word in name for word in sys.argv[1:]):
        continue
    save(name, make(), QUIET.get(name, 0.7))
    line = f"art/sounds/{name}.ogg,Made by tools/audio/lab_files.py,Made for Skyrise,Skyrise,Own work\n"
    if line not in rows:
        rows = rows.rstrip("\n") + "\n" + line
(ROOT / "docs/assets.csv").write_text(rows)
