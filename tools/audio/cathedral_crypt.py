#!/usr/bin/env python3
"""Makes the crypt's sounds: the echo organ's stopped wooden flute, water, stone, silver and one old bell.

  python3 tools/audio/cathedral_crypt.py [NAME...]
"""
import sys

from synth import *

LOW, HIGH, STEP = 36, 96, 6 # The organ's recorded notes. game/props/cathedral/crypt_organ.gd knows them too.
SOUNDS = {}


def sound(make):
    SOUNDS[make.__name__] = make
    return make


def out(name, x, peak=0.6, wet=0.22, seconds=1.4):
    save("cathedral_crypt_" + name, room(x, seconds, wet, 3200) if wet else x, peak)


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


@sound
def flutes():
    for note in range(LOW, HIGH + 1, STEP):
        save(f"loop_cathedral_crypt_flute_{note}", flute(note), 0.5, 4)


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
def drip():
    x = silence(0.4)
    for start, low, high, loud in ((0, 700, 1500, 1), (0.055, 1100, 1900, 0.35)):
        x = mix(0.4, (0, x, 1), (start, decay(sine(slide(low, high, 0.09, 1.6), 0.09), 0.07, 0.003), loud))
    out("drip", x, 0.35, 0.6, 2.2)


def babble(seconds, count, low, high, long=(0.02, 0.07)):
    x = silence(seconds)
    for _ in range(count):
        n = dice.uniform(*long)
        f = dice.uniform(low, high)
        x = mix(seconds, (0, x, 1), (dice.uniform(0, seconds - n), decay(sine(slide(f, f * dice.uniform(1.2, 1.8), n), n), n * 0.8, 0.004), dice.uniform(0.1, 1) ** 2))
    return x


@sound
def trickle():
    x = babble(7, 420, 500, 2300) + band(noise(7), 900, 4200) * 0.035
    save("loop_cathedral_crypt_trickle", seamless(echo_loop(x, 1.8, 0.45, 3000)), 0.3)


@sound
def dip():
    out("dip", mix(1.1, (0, shape(band(noise(0.3), 300, 1600), 0.03, 0.25), 0.4), (0.05, babble(0.7, 26, 260, 800, (0.04, 0.1)), 1), (0.6, babble(0.45, 9, 900, 2000), 0.4)), 0.5, 0.35, 1.8)


@sound
def pour():
    x = babble(1.7, 90, 380, 1300, (0.03, 0.08)) * np.linspace(1, 0.5, int(1.7 * RATE)) + shape(band(noise(1.7), 700, 3000), 0.1, 0.5) * 0.06
    out("pour", x, 0.45, 0.25, 1.2)


@sound
def swallow():
    x = mix(0.9, *[(at, decay(sine(slide(240, 130, 0.11), 0.11), 0.1, 0.02), 1) for at in (0.1, 0.42)], (0.66, shape(band(noise(0.2), 500, 1800), 0.08, 0.1), 0.18))
    out("swallow", x, 0.35, 0.1, 0.5)


@sound
def coin(): # Into the water
    x = mix(0.9, (0, ring(2900, METAL, 0.3), 0.3), (0.02, decay(sine(slide(420, 1250, 0.12, 1.4), 0.12), 0.1, 0.002), 1), (0.03, decay(band(noise(0.12), 900, 5000), 0.08), 0.4), (0.12, babble(0.4, 7, 700, 1600), 0.4))
    out("coin", x, 0.45, 0.5, 2.0)


@sound
def coins(): # Fingers in a dish of them
    out("coins", mix(0.5, *[(dice.uniform(0, 0.3), ring(dice.uniform(2300, 4600), METAL, 0.2), dice.uniform(0.2, 0.7)) for _ in range(8)]), 0.35, 0.15, 0.8)


@sound
def match():
    x = mix(1.0, (0, shape(band(noise(0.2), 2000, 7000), 0.02, 0.1) * (0.5 + 0.5 * np.sign(np.sin(np.linspace(0, 260, int(0.2 * RATE))))), 0.5), (0.16, decay(band(noise(0.7), 300, 2600), 0.5, 0.05), 0.8))
    out("light", x, 0.35, 0.12, 0.8)


@sound
def trim():
    snip = mix(0.25, (0, shape(band(noise(0.07), 2500, 8000), 0.02, 0.02), 0.5), (0.06, ring(3100, METAL, 0.18), 0.8))
    out("trim", mix(0.8, (0, snip, 0.8), (0.34, snip, 1)), 0.35, 0.15, 0.8)


@sound
def oil():
    x = babble(1.5, 34, 170, 420, (0.06, 0.13)) + shape(band(noise(1.5), 150, 500), 0.2, 0.5) * 0.1
    out("oil", x, 0.4, 0.12, 0.8)


@sound
def bloom(): # A flame taking hold
    x = shape(band(noise(1.4), 90, 700), 0.25, 1.0) * np.linspace(1, 0.4, int(1.4 * RATE)) + shape(sine(hertz(69), 1.4), 0.5, 0.8) * 0.05 + shape(sine(hertz(76), 1.4), 0.6, 0.7) * 0.035
    out("bloom", x, 0.4, 0.5, 2.4)


def grind(seconds, low=90, high=900):
    x = band(noise(seconds), low, high)
    grains = np.interp(times(seconds), np.linspace(0, seconds, int(seconds * 70)), dice.uniform(0.1, 1, int(seconds * 70)) ** 2)
    return shape(x * grains, 0.03, 0.12)


STONE = [(1, 1, 0.09), (1.7, 0.6, 0.06), (2.9, 0.35, 0.04), (4.4, 0.2, 0.025)]


@sound
def stone(): # Set down in its place
    out("stone", mix(0.9, (0, grind(0.35), 0.8), (0.32, ring(118, STONE, 0.35), 1), (0.32, decay(band(noise(0.2), 80, 1400), 0.1), 0.8)), 0.65, 0.3, 1.6)


@sound
def lift():
    out("lift", mix(0.5, (0, grind(0.32, 150, 1500), 0.7), (0.0, ring(190, STONE, 0.2), 0.3)), 0.4, 0.25, 1.2)


@sound
def rock(): # A stone that does not fit
    out("rock", mix(1.0, *[(at, ring(p, STONE, 0.3), v) for at, p, v in ((0.0, 150, 1), (0.21, 128, 0.7), (0.38, 150, 0.45), (0.5, 128, 0.25), (0.59, 150, 0.12))]), 0.5, 0.25, 1.2)


@sound
def knock(): # Wedges struck out from under the timber
    hit_one = lambda p: ring(p, [(1, 1, 0.12), (2.4, 0.5, 0.07), (4.3, 0.3, 0.04)], 0.3) + decay(band(noise(0.3), 300, 3000), 0.04) * 0.5
    out("knock", mix(1.6, (0, hit_one(210), 0.8), (0.42, hit_one(225), 0.9), (0.84, hit_one(190), 1), (0.95, grind(0.3, 80, 600), 0.6), (1.15, ring(95, STONE, 0.4), 0.7)), 0.65, 0.3, 1.8)


@sound
def settle(): # An arch taking its own weight. Low, and a long time dying
    x = mix(2.6, (0, grind(0.9, 50, 420), 0.7), (0.6, ring(72, [(1, 1, 0.8), (1.52, 0.5, 0.5), (2.1, 0.3, 0.3)], 1.6), 1), (0.62, decay(band(noise(0.6), 50, 500), 0.4), 0.8), (1.5, grind(0.4, 200, 1400), 0.12))
    out("settle", x, 0.7, 0.5, 3.0)


@sound
def bell(): # Sund's, cracked a little and very old
    parts = [(0.5, 0.55, 6.5), (1, 1, 5.0), (1.183, 0.6, 3.6), (1.19, 0.35, 3.2), (1.506, 0.35, 2.4), (2.0, 0.6, 2.2), (2.52, 0.25, 1.2), (2.66, 0.25, 1.0), (3.01, 0.22, 0.8), (4.1, 0.14, 0.5), (5.4, 0.08, 0.3)]
    x = ring(311, parts, 7.0) + decay(band(noise(7.0), 1500, 5000), 0.03) * 0.5
    x += decay(np.sign(sine(311 * 2.02, 7.0)) * band(noise(7.0), 600, 2500), 0.5) * 0.05 # The crack buzzes
    save("cathedral_crypt_bell", shape(room(x, 3.0, 0.35, 2600), 0.001, 1.5), 0.7, 3)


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
def crate():
    creaks = [(at, decay(sine(slide(p, p * 0.8, 0.12) + 20 * np.sin(np.linspace(0, 70, int(0.12 * RATE))), 0.12), 0.1, 0.02), 0.5) for at, p in ((0.02, 420), (0.17, 360), (0.3, 480))]
    out("crate", mix(0.9, *creaks, (0.46, ring(170, WOOD, 0.25), 1), (0.46, decay(band(noise(0.2), 150, 1500), 0.08), 0.5)), 0.5, 0.2, 1.0)


@sound
def straw():
    x = band(noise(0.7), 1800, 8000) * np.interp(times(0.7), np.linspace(0, 0.7, 60), dice.uniform(0, 1, 60) ** 3)
    out("straw", shape(x, 0.03, 0.2), 0.3, 0.08, 0.5)


@sound
def sprig():
    x = band(noise(0.4), 1200, 6000) * np.interp(times(0.4), np.linspace(0, 0.4, 24), dice.uniform(0, 1, 24) ** 3)
    out("sprig", shape(x, 0.02, 0.2), 0.22, 0.2, 1.0)


@sound
def tap(): # Knuckles on hollow plaster
    out("tap", mix(0.5, *[(at, ring(p, [(1, 1, 0.05), (2.1, 0.5, 0.03), (3.7, 0.3, 0.02)], 0.15), v) for at, p, v in ((0, 420, 0.8), (0.16, 432, 1))]), 0.35, 0.2, 0.9)


@sound
def page():
    x = band(noise(0.45), 900, 7000) * np.interp(times(0.45), [0, 0.06, 0.2, 0.32, 0.45], [0, 0.7, 0.25, 0.9, 0])
    out("page", x, 0.25, 0.08, 0.5)


@sound
def silver():
    out("silver", ring(1180, [(1, 1, 0.9), (2.76, 0.5, 0.5), (5.4, 0.2, 0.2)], 1.2), 0.3, 0.3, 1.6)


if __name__ == "__main__":
    for name, make in SOUNDS.items():
        if len(sys.argv) < 2 or name in sys.argv[1:]:
            make()
            print(name)
