#!/usr/bin/env python3
"""Makes the sounds of the treasury and the chapel beside it: the echo organ's stopped wooden flute, silver, a gate and candles.

  python3 tools/audio/cathedral_treasury.py [NAME...]
"""
import sys

from synth import *

LOW, HIGH, STEP = 36, 96, 6 # The organ's recorded notes. game/props/cathedral/treasury_organ.gd knows them too.
SOUNDS = {}


def sound(make):
    SOUNDS[make.__name__] = make
    return make


def out(name, x, peak=0.6, wet=0.22, seconds=1.4):
    save("cathedral_treasury_" + name, room(x, seconds, wet, 3200) if wet else x, peak)


def flute(note):
    """A stopped wooden pipe: mostly the first and third partials, and breath. It repeats without a seam."""
    long = 2.0
    f = round(hertz(note) * long) / long # A whole number of waves
    t = times(long)
    drift = 0.0009 * f * np.sin(2 * np.pi * t / long * 9) / 9 # A little unsteady, and back where it began
    tone = sum(w * np.sin(2 * np.pi * k * f * t + k * drift * 6 + p) for k, w, p in ((1, 1.0, 0), (2, 0.05, 1), (3, 0.24, 2), (4, 0.012, 1), (5, 0.07, 3), (7, 0.02, 1)) if k * f < 9000)
    spectrum = np.fft.rfft(dice.normal(0, 1, len(t))) # Noise that repeats: only whole waves in it.
    hz = np.fft.rfftfreq(len(t), 1 / RATE)
    spectrum *= np.exp(-((hz - 2.6 * f) / (1.1 * f + 200)) ** 2) + 0.3 * np.exp(-((hz - f) / (0.05 * f + 8)) ** 2)
    breath = np.fft.irfft(spectrum, len(t))
    breath /= np.max(np.abs(breath))
    x = tone + breath * 0.055
    return x / np.max(np.abs(x)) * 0.5


def grind(seconds, low=90, high=900):
    x = band(noise(seconds), low, high)
    grains = np.interp(times(seconds), np.linspace(0, seconds, int(seconds * 70)), dice.uniform(0.1, 1, int(seconds * 70)) ** 2)
    return shape(x * grains, 0.03, 0.12)


STONE = [(1, 1, 0.09), (1.7, 0.6, 0.06), (2.9, 0.35, 0.04), (4.4, 0.2, 0.025)]


@sound
def flutes():
    for note in range(LOW, HIGH + 1, STEP):
        save(f"loop_cathedral_treasury_flute_{note}", flute(note), 0.5, 4)


@sound
def chiff(): # The pipe's lip before the note settles
    x = mix(0.12, (0, shape(band(noise(0.09), 700, 2600), 0.004, 0.07), 0.6), (0, shape(sine(slide(900, 1250, 0.07), 0.07), 0.004, 0.05), 0.25))
    out("chiff", x, 0.3, 0.15, 0.7)


@sound
def pump(): # Leather, a lever and air
    air = shape(band(noise(0.62), 120, 900), 0.2, 0.3) * 0.5
    creak = decay(sine(slide(190, 150, 0.16) + 12 * np.sin(np.linspace(0, 60, int(0.16 * RATE))), 0.16), 0.12, 0.02) * 0.4
    out("pump", mix(0.75, (0.0, air, 1), (0.04, creak, 1), (0.48, ring(110, WOOD, 0.2), 0.5)), 0.4, 0.15, 0.8)


@sound
def stop(): # A wooden slider
    out("stop", mix(0.3, (0, shape(band(noise(0.13), 300, 1800), 0.03, 0.06), 0.35), (0.12, ring(260, WOOD, 0.15), 1)), 0.45, 0.15, 0.7)


@sound
def match():
    x = mix(1.0, (0, shape(band(noise(0.2), 2000, 7000), 0.02, 0.1) * (0.5 + 0.5 * np.sign(np.sin(np.linspace(0, 260, int(0.2 * RATE))))), 0.5), (0.16, decay(band(noise(0.7), 300, 2600), 0.5, 0.05), 0.8))
    out("light", x, 0.35, 0.12, 0.8)


@sound
def lift():
    out("lift", mix(0.5, (0, grind(0.32, 150, 1500), 0.7), (0.0, ring(190, STONE, 0.2), 0.3)), 0.4, 0.25, 1.2)


@sound
def gate():
    t = 1.3
    squeal = sum(sine(slide(p, p * 1.18, t) + 9 * np.sin(np.linspace(0, 50, int(t * RATE))), t) * w for p, w in ((410, 1), (836, 0.6), (1290, 0.35)))
    x = shape(squeal * np.interp(times(t), np.linspace(0, t, 40), dice.uniform(0, 1, 40) ** 2), 0.1, 0.3) * 0.25
    out("gate", mix(1.8, (0, x, 1), (1.25, ring(330, METAL, 0.5), 0.7), (1.26, ring(140, STONE, 0.3), 0.5)), 0.45, 0.35, 1.8)


@sound
def casket(): # A small silver door
    out("casket", mix(0.6, (0, ring(2100, METAL, 0.15), 0.3), (0.05, shape(sine(slide(1500, 1900, 0.2), 0.2) * 0.12, 0.05, 0.1), 1), (0.24, ring(1450, GLASS, 0.3), 0.4)), 0.3, 0.2, 1.0)


@sound
def sprig():
    x = band(noise(0.4), 1200, 6000) * np.interp(times(0.4), np.linspace(0, 0.4, 24), dice.uniform(0, 1, 24) ** 3)
    out("sprig", shape(x, 0.02, 0.2), 0.22, 0.2, 1.0)


@sound
def silver():
    out("silver", ring(1180, [(1, 1, 0.9), (2.76, 0.5, 0.5), (5.4, 0.2, 0.2)], 1.2), 0.3, 0.3, 1.6)

if __name__ == "__main__":
    for name, make in SOUNDS.items():
        if len(sys.argv) < 2 or name in sys.argv[1:]:
            make()
            print(name)
