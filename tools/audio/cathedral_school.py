#!/usr/bin/env python3
"""Makes the sounds of the cathedral's song school, library, north gallery and passages.

  python3 tools/audio/cathedral_school.py
"""
import sys

import numpy as np

sys.path.insert(0, __file__.rsplit("/", 1)[0])
from synth import *

N = "cathedral_school_"
wanted = sys.argv[1:]


def out(name, x, **k):
    if not wanted or name in wanted:
        save(name, x, **k)


def formants(x, peaks):
    return sum(band(x, max(f - w, 60), f + w, 1) * g for f, w, g in peaks)


def voice(note, seconds, seed):
    """A few boys singing "ah" together, each a hair out of tune."""
    own = np.random.default_rng(seed)
    t, total = times(seconds), silence(seconds)
    for _ in range(5):
        f = hertz(note) * 2 ** (own.uniform(-7, 7) / 1200)
        wobble = 1 + 0.0035 * np.sin(2 * np.pi * own.uniform(4.6, 5.6) * t + own.uniform(0, 6)) * np.clip(t / 0.7, 0, 1)
        phase = 2 * np.pi * np.cumsum(f * wobble) / RATE + own.uniform(0, 6)
        x = sum(np.sin(phase * k) / k ** 1.15 for k in range(1, int(9000 / f)))
        total += x * own.uniform(0.8, 1.1)
    total = formants(total, [(820, 130, 1.0), (1220, 140, 0.7), (2900, 220, 0.35), (3900, 300, 0.2)]) + total * 0.05
    total += band(own.uniform(-1, 1, len(total)), 1500, 6000) * 0.02 * np.abs(total).max()
    return shape(total, 0.09, 0.55)


for note in range(57, 79, 3):
    out(f"{N}ah_{note}", room(voice(note, 2.0, note), 1.6, 0.3), peak=0.6)

HAND = [(1, 1, 2.6), (3.0, 0.42, 0.9), (2.0, 0.05, 1.0), (5.6, 0.10, 0.35), (8.9, 0.05, 0.15)] # A handbell is tuned to its octave and twelfth
for note in (62, 64, 66, 67, 69, 71, 72, 74):
    out(f"{N}bell_{note}", mix(3.4, (0, ring(hertz(note + 12), HAND, 3.4, 0.0006), 1), (0, decay(band(noise(0.03), 2500, 9000), 0.02), 0.25)), peak=0.7)

t = times(6)
for note in (43, 50): # Lips on a wooden pipe: a buzz that the wood softens
    f = hertz(note) * (1 + 0.002 * np.interp(t, np.linspace(0, 6, 40), dice.normal(size=40)))
    phase = 2 * np.pi * np.cumsum(f) / RATE
    x = sum(np.sin(phase * k + 0.4 * k) / k ** 1.5 for k in range(1, 18))
    out(f"loop_{N}serpent_{note}", seamless(band(formants(x, [(330, 160, 1), (760, 200, 0.5), (1500, 350, 0.15)]) + x * 0.35 + band(noise(6), 300, 2500) * 0.05, None, 2600), 1.0), peak=0.6)
for note in (50, 57, 64): # A bow on gut
    f = hertz(note) * (1 + 0.0022 * np.sin(2 * np.pi * 4.7 * t))
    phase = 2 * np.pi * np.cumsum(f) / RATE
    x = sum(np.sin(phase * k + k * k) / k for k in range(1, 30))
    x = formants(x, [(290, 90, 1), (480, 110, 0.9), (1150, 300, 0.5), (2300, 600, 0.3)]) + 0.08 * x
    x *= 1 + 0.12 * np.interp(t, np.linspace(0, 6, 60), dice.normal(size=60))
    out(f"loop_{N}viol_{note}", seamless(x + band(noise(6), 900, 5000) * 0.02, 1.0), peak=0.55)
for note in (62, 69): # A wheel that never changes bow
    phase = 2 * np.pi * hertz(note) * t
    x = sum(np.sin(phase * k + 1.7 * k * k) / k ** 0.75 for k in range(1, 34))
    x = band(formants(x, [(600, 200, 0.7), (1400, 350, 1), (2800, 700, 0.8)]) + 0.1 * x, 200, 7000) * (1 + 0.14 * np.sin(2 * np.pi * 2 * t))
    out(f"loop_{N}hurdy_{note}", seamless(x, 1.0), peak=0.45)
drone = sum(sum(np.sin(2 * np.pi * hertz(q) * k * t + k * k) / k ** 0.8 for k in range(1, 24)) * g for q, g in ((38, 1), (50, 0.8), (57, 0.6)))
buzz = band(np.sign(np.sin(2 * np.pi * hertz(50) * t)) * np.clip(np.sin(2 * np.pi * 2 * t) - 0.3, 0, 1), 900, 5000)
out(f"loop_{N}drone", seamless(band(drone, 90, 3500) + buzz * 0.9, 1.0), peak=0.45)

u = times(1.1)
whistle = np.sin(2 * np.pi * 880 * u + 0.05 * np.sin(2 * np.pi * 5.5 * u)) + 0.08 * np.sin(2 * np.pi * 1760 * u) + 0.05 * np.sin(2 * np.pi * 2640 * u)
out(f"{N}bird", room(shape(whistle * (0.8 + 0.2 * np.exp(-u * 3)) + band(noise(1.1), 700, 3000) * 0.12, 0.05, 0.25), 1.8, 0.35), peak=0.6)

out(f"{N}tick", ring(1250, WOOD, 0.2) + ring(2600, WOOD, 0.2) * 0.4, peak=0.7)
out(f"{N}fork", decay(sine(440, 5), 4.5, 0.004) + decay(sine(440 * 6.27, 5), 0.35) * 0.3, peak=0.5)
out(f"{N}chalk", shape(band(noise(0.12), 1500, 7000) * (1 + np.sin(2 * np.pi * 190 * times(0.12))) + 0, 0.004, 0.05), peak=0.45)
wipe = band(noise(0.8), 400, 3500) * np.abs(np.sin(np.pi * times(0.8) / 0.4))
out(f"{N}wipe", shape(wipe, 0.05, 0.1), peak=0.35)
crackle = silence(0.7)
for at in dice.uniform(0, 0.6, 26):
    crackle += mix(0.7, (at, decay(band(noise(0.02), 2500, 9000), 0.01), dice.uniform(0.2, 1)))
out(f"{N}wrapper", crackle, peak=0.45)
out(f"{N}tin", mix(0.5, (0, ring(1900, METAL, 0.4), 0.7), (0.06, ring(2500, METAL, 0.3), 0.4)), peak=0.5)
out(f"{N}iron", mix(0.9, (0, ring(320, METAL, 0.8), 1), (0.05, band(noise(0.2), 300, 3000) * np.linspace(1, 0, int(0.2 * RATE)), 0.4)), peak=0.6)
fire = band(noise(7), 60, 500) * 0.35
for at in dice.uniform(0, 6.8, 60):
    fire += mix(7, (at, decay(band(noise(0.05), 900, 6000), dice.uniform(0.008, 0.03)), dice.uniform(0.1, 0.9)))
out(f"loop_{N}fire", seamless(fire, 1.0), peak=0.5)
out(f"{N}coal", mix(1.0, *[(a, ring(dice.uniform(500, 1200), WOOD, 0.2) + decay(band(noise(0.2), 500, 5000), 0.06), dice.uniform(0.3, 1)) for a in np.sort(dice.uniform(0, 0.75, 14))]), peak=0.6)
grit = band(noise(1.6), 900, 6500) * (0.55 + 0.45 * np.sin(2 * np.pi * 1.25 * times(1.6))) * (1 + 0.5 * band(noise(1.6), None, 40) * 8)
out(f"loop_{N}grind", seamless(grit, 0.4), peak=0.4)
scratch = band(noise(1.5), 2200, 8000) * (0.5 + 0.5 * np.clip(band(noise(1.5), None, 14) * 14, -1, 1))
out(f"loop_{N}quill", seamless(scratch, 0.3), peak=0.3)
out(f"loop_{N}rub", seamless(band(noise(1.5), 500, 2600) * (0.6 + 0.4 * np.sin(2 * np.pi * 2 * times(1.5))), 0.5), peak=0.25)
out(f"{N}done", room(mix(2.6, *[(i * 0.11, ring(hertz(q), HAND, 2.2, 0.0006), 0.5) for i, q in enumerate((79, 83, 86, 91))]), 1.6, 0.3), peak=0.5)
chain = mix(0.9, *[(a, ring(dice.uniform(1800, 4200), METAL, 0.25), dice.uniform(0.15, 0.7)) for a in np.sort(dice.uniform(0, 0.6, 17))])
out(f"{N}chain", chain, peak=0.5)
out(f"{N}cover", mix(0.6, (0.0, decay(band(noise(0.4), 80, 900), 0.12), 1), (0.05, shape(band(noise(0.35), 1200, 5000), 0.05, 0.2), 0.12)), peak=0.55)
out(f"{N}drawer", mix(0.6, (0, shape(band(noise(0.35), 180, 1500), 0.05, 0.1), 0.6), (0.33, ring(210, WOOD, 0.2), 1)), peak=0.5)
creak = silence(1.6)
for i, at in enumerate(np.cumsum(dice.uniform(0.012, 0.04, 50))):
    creak += mix(1.6, (at, ring(330 + 90 * np.sin(i / 9), WOOD, 0.12), dice.uniform(0.3, 0.8)))
out(f"{N}door", mix(2.0, (0, creak, 0.6), (0, ring(1400, METAL, 0.2), 0.5), (1.5, decay(band(noise(0.3), 60, 500), 0.12), 1)), peak=0.55)
out(f"{N}stone", shape(band(noise(0.9), 120, 1800) * (0.7 + 0.3 * np.sin(2 * np.pi * 23 * times(0.9))), 0.08, 0.25), peak=0.5)
squeak = sine(np.interp(times(1.5), [0, 0.35, 0.7, 1.1, 1.5], [1150, 1480, 1200, 1530, 1100]), 1.5) * np.clip(np.sin(2 * np.pi * 2.6 * times(1.5)), 0, 1)
out(f"{N}trolley", shape(band(noise(1.5), 60, 600) * 0.7 + band(squeak, 600, 5000) * 0.25, 0.1, 0.3), peak=0.5)
out(f"{N}dart", shape(band(noise(0.5), 500, 3000) * np.linspace(1, 0.1, int(0.5 * RATE)), 0.04, 0.2), peak=0.35)
pour = band(noise(1.8), 500, 4000) * 0.4 + sum(mix(1.8, (a, decay(sine(slide(q, q * 1.4, 0.06), 0.06), 0.04), 0.7)) for a, q in zip(np.sort(dice.uniform(0, 1.6, 44)), np.linspace(420, 1100, 44)))
out(f"{N}pour", shape(pour, 0.08, 0.2), peak=0.45)
out(f"{N}sip", shape(band(noise(0.5), 1200, 6000) * np.linspace(0.3, 1, int(0.5 * RATE)), 0.05, 0.05), peak=0.3)
out(f"{N}cloth", shape(band(noise(0.45), 300, 3200) * np.abs(np.sin(np.pi * times(0.45) / 0.22)), 0.03, 0.12), peak=0.35)
out(f"{N}lift", mix(0.9, (0, shape(band(noise(0.6), 100, 900), 0.1, 0.2), 0.35), (0.6, ring(2093, GLASS, 0.3), 0.5)), peak=0.4)
air = band(noise(9), 120, 900) * (0.6 + 0.4 * np.sin(2 * np.pi * times(9) / 4.5))
out(f"loop_{N}hush", seamless(air + sum(band(noise(9), f - 6, f + 6) * 4 for f in (294, 440)), 1.5), peak=0.3)
