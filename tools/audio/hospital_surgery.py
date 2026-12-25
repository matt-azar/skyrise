#!/usr/bin/env python3
"""Makes the operating room's sounds: Mr. Pemberton's works, the gas machine, the
sterilizer and the teaching record's music. Needs numpy, scipy, soundfile and ffmpeg."""
import sys

from synth import *

P = "hospital_surgery_"


def rim_bell():
    x = mix(1.3, (0, ring(2350, [(1, 1, 0.7), (2.76, 0.5, 0.4), (5.4, 0.2, 0.15)], 1.2), 1), (0.07, ring(2350, [(1, 1, 0.8), (2.76, 0.4, 0.4)], 1.2), 0.6))
    save(P + "bell", room(x, 0.5, 0.12), 0.5)


def forceps():
    for name, pitch in (("grip", 3100), ("open", 2500)):
        save(P + name, mix(0.25, (0, ring(pitch, [(1, 1, 0.05), (1.9, 0.6, 0.03)], 0.2, 0.01), 1), (0.03, decay(band(noise(0.05), 2500, 9000), 0.02), 0.5)), 0.4)


def dish():
    for i, pitch in enumerate((1240, 980, 1520)):
        x = mix(1.2, (0, ring(pitch, METAL, 1.1, 0.02), 1), (0.11, ring(pitch * 1.01, METAL, 1.0, 0.02), 0.45), (0.19, ring(pitch, METAL, 0.9, 0.02), 0.2))
        save(P + f"dish_{i}", room(x, 0.5, 0.15), 0.55)


def frog():
    def croak(base, long):
        t = times(long)
        pulse = np.maximum(np.sin(2 * np.pi * 34 * t), 0) ** 3
        return shape(band(noise(long) * 0.5 + np.sign(sine(base, long)), 300, 3200) * pulse, 0.01, 0.05)
    save(P + "croak", room(mix(0.7, (0, croak(210, 0.2), 1), (0.26, croak(260, 0.3), 1.1)), 0.4, 0.1), 0.5)


def works():
    save(P + "tock", mix(0.3, (0, ring(420, WOOD, 0.25), 1), (0.004, ring(1900, [(1, 1, 0.03)], 0.1), 0.4)), 0.5)
    save(P + "tick", mix(0.3, (0, ring(610, WOOD, 0.25), 1), (0.003, ring(2600, [(1, 1, 0.03)], 0.1), 0.45)), 0.45)
    save(P + "gear", mix(0.6, *[(0.04 * i, ring(1500 + 80 * (i % 3), METAL, 0.2, 0.03), 0.5 - 0.05 * i) for i in range(6)], (0.27, ring(700, METAL, 0.3), 1)), 0.5)
    save(P + "gear_slip", mix(0.5, *[(0.035 * i, ring(900 + 200 * (i % 2), METAL, 0.12, 0.08), 0.8) for i in range(8)]), 0.45)
    save(P + "hinge", mix(0.4, (0, shape(band(sine(slide(520, 760, 0.18), 0.18) * (0.5 + 0.5 * sine(90, 0.18)), 400, 3000), 0.02, 0.05), 0.35), (0.2, ring(1300, METAL, 0.18), 1)), 0.4)
    save(P + "latch", mix(0.3, (0, ring(1700, METAL, 0.2), 0.7), (0.05, ring(340, WOOD, 0.2), 1)), 0.5)
    t = times(1.0)
    save(P + "purr", shape(band(noise(1.0), 100, 900) * (0.5 + 0.5 * np.sin(2 * np.pi * 27 * t)), 0.1, 0.4), 0.3)


def bellows():
    for name, up in (("in", True), ("out", False)):
        n = band(noise(1.4), 250 if up else 180, 2400 if up else 1300)
        env = np.sin(np.pi * np.linspace(0, 1, len(n)) ** (0.8 if up else 0.6)) ** 1.4
        leather = band(noise(1.4), 60, 220) * env ** 3
        save(P + "breath_" + name, n * env + leather * 1.5, 0.35)
    long = 5.0
    t = times(long + 0.5)
    phase = (t % 5.0) / 5.0
    env = np.where(phase < 0.42, np.sin(np.pi * phase / 0.42), np.where(phase > 0.5, np.sin(np.pi * np.clip((phase - 0.5) / 0.44, 0, 1)) * 0.8, 0)) ** 1.5
    save("loop_" + P + "breath", seamless(band(noise(long + 0.5), 200, 1500) * env, 0.5), 0.3)
    save(P + "pip", ring(880, [(1, 1, 0.12), (2, 0.2, 0.06)], 0.3), 0.35)
    save(P + "cough", mix(0.7, (0, decay(band(noise(0.2), 300, 1800), 0.12, 0.01), 1), (0.24, decay(band(noise(0.25), 250, 1500), 0.15, 0.01), 0.8)), 0.4)


def cloth():
    save(P + "stitch", mix(0.35, (0, ring(230, [(1, 1, 0.05)], 0.1), 0.8), (0.03, shape(band(noise(0.28), 900, 5200), 0.03, 0.18) * np.linspace(0.4, 1, int(0.28 * RATE)), 0.6)), 0.4)
    save(P + "string", mix(0.5, (0, shape(band(noise(0.4), 700, 3200) * (0.6 + 0.4 * sine(43, 0.4)), 0.05, 0.2), 1)), 0.35)
    snap = decay(band(noise(0.12), 700, 6000), 0.03)
    stretch = shape(sine(slide(180, 340, 0.35), 0.35) * (0.5 + 0.5 * sine(61, 0.35)), 0.05, 0.05)
    save(P + "glove", mix(0.6, (0, stretch, 0.25), (0.36, snap, 1)), 0.5)
    save(P + "bristles", shape(band(noise(0.8), 1800, 7500) * (0.5 + 0.5 * np.abs(sine(4.2, 0.8))), 0.05, 0.2), 0.35)
    save(P + "flutter", shape(band(noise(0.7), 500, 4200) * np.maximum(sine(slide(26, 17, 0.7), 0.7), 0) ** 2, 0.04, 0.25), 0.3)


def machines():
    n = silence(6.5)
    for _ in range(150):
        long = dice.uniform(0.04, 0.09)
        f = dice.uniform(380, 900)
        b = shape(sine(slide(f, f * 1.7, long), long), 0.005, 0.03)
        i = int(dice.uniform(0, 6.4) * RATE)
        n[i:i + len(b)] += b[: len(n) - i] * dice.uniform(0.2, 1)
    save("loop_" + P + "bubbles", seamless(band(n, 200, 3000) + band(noise(6.5), 1500, 5000) * 0.03, 0.5), 0.35)
    t = times(6.5)
    lid = band(noise(6.5), 1800, 5200) * (0.25 + 0.2 * np.sin(2 * np.pi * 0.7 * t) ** 2)
    rattle = silence(6.5)
    for k in range(60):
        c = ring(1900 + dice.uniform(-300, 300), METAL, 0.08, 0.05)
        i = int((k * 0.105 + dice.uniform(0, 0.05)) * RATE)
        rattle[i:i + len(c)] += c[: len(rattle) - i] * 0.12
    save("loop_" + P + "simmer", seamless(lid + rattle + band(noise(6.5), 60, 240) * 0.8, 0.5), 0.35)
    h = band(noise(3.0), 1200, 9000)
    save(P + "hiss", h * np.exp(-times(3.0) * 1.3) * np.minimum(times(3.0) / 0.04, 1), 0.5)
    save(P + "wheel", mix(0.7, *[(0.09 * i, ring(260 + 12 * i, METAL, 0.12, 0.05), 0.6) for i in range(6)], (0.56, ring(150, METAL, 0.14), 1)), 0.45)
    save(P + "lever", mix(0.35, (0, ring(900, METAL, 0.12), 0.6), (0.07, ring(300, WOOD, 0.2), 1), (0.075, ring(2100, METAL, 0.1), 0.5)), 0.5)
    save(P + "arm", shape(band(sine(slide(130, 95, 1.1), 1.1) * (0.5 + 0.5 * sine(23, 1.1)), 90, 900) + band(noise(1.1), 200, 700) * 0.3, 0.15, 0.5), 0.3)
    save(P + "crank", mix(0.8, *[(0.1 * i, ring(1100, METAL, 0.09, 0.04), 0.8 if i % 2 else 0.5) for i in range(7)]), 0.4)
    save(P + "switch", mix(0.3, (0, ring(700, WOOD, 0.1), 1), (0.012, decay(band(noise(0.1), 1500, 6000), 0.02), 0.7)), 0.5)
    save(P + "sand", shape(band(noise(1.2), 3000, 9500) * np.linspace(1, 0.3, int(1.2 * RATE)), 0.05, 0.6), 0.22)
    save(P + "time_up", room(ring(1180, BELL, 1.5), 0.6, 0.2), 0.45)
    save(P + "casters", shape(band(noise(1.9), 90, 700) * (0.7 + 0.3 * sine(17, 1.9)) + band(noise(1.9), 2000, 4000) * 0.08, 0.25, 0.7), 0.35)
    t = times(4.0)
    save(P + "under", shape(sine(slide(330, 82, 4.0, 0.6), 4.0) * 0.6 + sine(slide(495, 123, 4.0, 0.6), 4.0) * 0.3 * (1 + 0.3 * np.sin(2 * np.pi * 3 * t)), 0.4, 1.6), 0.3)


def music():
    """The teaching record: a small foxtrot of our own, wound faster as it goes."""
    chords = [(48, (64, 67, 71)), (45, (64, 67, 72)), (50, (65, 69, 72)), (43, (65, 71, 74)), (48, (64, 67, 71)), (52, (62, 68, 71)), (50, (65, 69, 72)), (43, (65, 69, 71))]
    low, keys, lead = [], [], []
    for bar, (root, notes) in enumerate(chords):
        at = bar * 4
        low += [(at, root - 12 + 12 * (root < 45), 0.9, 0.7), (at + 2, root + 7 - 12, 0.9, 0.6)]
        keys += [(at + beat, n, 0.35, 0.28) for beat in (1, 3) for n in notes]
    tune = [(0, 76, 1), (1, 79, .5), (1.5, 83, 1), (3, 81, .5), (3.5, 79, .5), (4, 76, 1.5), (5.5, 72, .5), (6, 74, 1), (7.5, 76, .5), (8, 77, 1), (9, 81, .5), (9.5, 84, 1), (11, 83, .5), (11.5, 81, .5), (12, 79, 2.5),
            (16, 76, 1), (17, 79, .5), (17.5, 83, 1), (19, 84, .5), (19.5, 83, .5), (20, 80, 1.5), (21.5, 83, .5), (22, 86, 1), (23.5, 84, .5), (24, 81, 1), (25, 77, .5), (25.5, 74, 1), (27, 77, .5), (27.5, 81, .5), (28, 79, 1), (29.5, 74, .5), (30, 71, 1)]
    lead = [(a, n, l, 0.55) for a, n, l in tune]
    x = play(bass, low, 96, 32) * 0.7 + play(piano, keys, 96, 32, 0.1) * 0.8 + play(clarinet, lead, 96, 32, 0.12) * 0.42
    beat = int(60 / 96 * RATE)
    for i in range(32):
        s = brush(0.1, 0.22 if i % 2 else 0.1)
        x[i * beat:i * beat + len(s)] += s[: len(x) - i * beat]
    crackle = np.zeros(len(x))
    crackle[dice.integers(0, len(x), 140)] = dice.uniform(-1, 1, 140)
    x = band(echo_loop(x, 0.6, 0.15), 160, 4200) + band(crackle, 1000, 7000) * 0.5 + band(noise(len(x) / RATE)[: len(x)], 1500, 5000) * 0.006
    save("loop_" + P + "record", x, 0.5)
    comb = lambda n, s, l: ring(hertz(n), [(1, 1, 1.1), (3.0, 0.15, 0.3), (6.2, 0.1, 0.1)], 1.8) * l
    notes = [(0, 72, 1, .8), (1, 76, 1, .5), (2, 79, 1, .5), (3, 84, 2, .8), (5, 83, 1, .5), (6, 81, 1, .7), (7, 77, 1, .5), (8, 81, 1, .5), (9, 79, 2, .8), (11, 76, 1, .5), (12, 77, 1, .7), (13, 74, 1, .5), (14, 77, 1, .5), (15, 76, 1, .7), (16, 72, 1, .5), (17, 74, 1, .5), (18, 72, 3, .8)]
    notes += [(b * 3, n, 3, .35) for b, n in enumerate((60, 60, 57, 60, 55, 55, 60))]
    x = play(comb, notes, 132, 26)
    save(P + "waltz", room(x, 0.7, 0.2), 0.45)


ALL = [rim_bell, forceps, dish, frog, works, bellows, cloth, machines, music]
for make in ALL:
    if len(sys.argv) < 2 or make.__name__ in sys.argv[1:]:
        make()
