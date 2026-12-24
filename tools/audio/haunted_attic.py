#!/usr/bin/env python3
"""Makes the sounds of the Merrow House's attic, belfry, studio and paper theater.

  tools/audio/haunted_attic.py                  Make whatever is missing
  tools/audio/haunted_attic.py haunted_attic_bell   Make these again

The tunes are our own.
"""
import sys

from synth import *


def haunted_attic_bell():
    """A tower bell, near C. The script pitches it for the others."""
    hum = [(0.5, 0.45, 5.0), (1, 0.9, 3.4), (1.2, 0.7, 2.6), (1.5, 0.35, 1.8), (2, 1.0, 2.2), (2.66, 0.35, 0.9), (3.0, 0.3, 0.8), (4.1, 0.2, 0.4), (5.3, 0.12, 0.25)]
    return mix(5.0, (0, ring(262, hum, 5.0, 0.001), 1), (0, ring(262.9, hum, 5.0, 0.001), 0.5), (0, decay(band(noise(0.06), 900, 5000), 0.03), 0.5))


def haunted_attic_rope():
    x = band(noise(0.7), 250, 1800) * np.sin(np.linspace(0, np.pi, int(0.7 * RATE)))
    return mix(0.9, (0, x, 0.6), (0.3, ring(140, WOOD, 0.3), 0.5))


def haunted_attic_bats():
    flaps = []
    for _ in range(150):
        t = dice.triangular(0, 0.9, 3.4)
        flaps.append((t, decay(band(noise(0.05), dice.uniform(200, 500), dice.uniform(1200, 2600)), 0.03), dice.uniform(0.2, 1)))
    for _ in range(26):
        t = dice.uniform(0.1, 2.8)
        flaps.append((t, shape(sine(slide(dice.uniform(6200, 8500), 5200, 0.035), 0.035), 0.005, 0.01), 0.1))
    return room(mix(3.8, *flaps), 1.0, 0.3)


def haunted_attic_coo():
    out = silence(1.7)
    for start, length, f in ((0, 0.3, 390), (0.38, 0.75, 430), (1.2, 0.34, 380)):
        pitch = f + 26 * np.sin(np.linspace(0, np.pi, int(length * RATE)))
        x = (sine(pitch, length) + 0.25 * sine(pitch * 2, length)) * (0.6 + 0.4 * sine(26, length))
        out = out + mix(1.7, (start, shape(x, 0.06, 0.1), 0.8))
    return out


def haunted_attic_wings():
    return mix(0.9, *[(0.02 + i * 0.075, decay(band(noise(0.08), 300, 2600), 0.045), 1 - i * 0.08) for i in range(10)])


def haunted_attic_peck():
    return mix(0.7, *[(t, ring(dice.uniform(900, 1500), WOOD, 0.06), dice.uniform(0.4, 1)) for t in np.sort(dice.uniform(0, 0.6, 9))])


def loop_haunted_attic_clock():
    """A heavy escapement: one swing each way every two seconds."""
    def beat(p):
        return mix(0.6, (0, ring(p, METAL, 0.3), 0.6), (0, decay(band(noise(0.06), 300, 3000), 0.03), 1), (0.05, ring(p * 0.5, WOOD, 0.2), 0.8))
    x = mix(4.0, (0.1, beat(430), 1), (1.1, beat(370), 0.9), (2.1, beat(430), 1), (3.1, beat(372), 0.9))
    return x + band(noise(4.0), 80, 300) * 0.003


def haunted_attic_wind():
    clicks = [(i * 0.16, mix(0.15, (0, ring(700, METAL, 0.12), 0.5), (0, decay(band(noise(0.05), 500, 4000), 0.02), 1)), 0.8) for i in range(11)]
    return mix(2.0, *clicks, (0, shape(band(noise(1.8), 100, 500), 0.2, 0.3), 0.25))


def haunted_attic_hands():
    return mix(1.6, *[(i * 0.05, ring(1300 + 40 * (i % 3), METAL, 0.05), 0.35) for i in range(24)], (1.25, ring(300, METAL, 0.3), 1))


def haunted_attic_spark():
    x = mix(0.5, (0, decay(noise(0.16), 0.03), 1), (0.01, decay(band(noise(0.3), 2500, 12000), 0.09), 0.8))
    return x


def loop_haunted_attic_static():
    x = band(noise(3.0), 150, 900) * (0.6 + 0.4 * sine(7, 3.0)) + 0.18 * band(noise(3.0), 4000, 12000)
    return seamless(x, 0.6)


def haunted_attic_thunder():
    n = 6.0
    t = times(n)
    x = band(noise(n), 28, 140) * 3 * np.exp(-t * 0.7) * (0.6 + 0.4 * np.abs(band(noise(n), high=3)) * 30)
    return shape(x + decay(noise(n), 0.12) * 0.7 + band(noise(n), 200, 900) * np.exp(-t * 2) * 0.4, 0.005, 1.5)


def haunted_attic_cap():
    return mix(0.25, (0, decay(band(noise(0.06), 300, 2200), 0.03), 1), (0.01, ring(520, WOOD, 0.12), 0.6))


def haunted_attic_plate():
    x = band(noise(0.35), 900, 5000) * np.linspace(0.2, 1, int(0.35 * RATE)) * 0.4
    return mix(0.7, (0, shape(x, 0.03, 0.03), 1), (0.34, ring(310, WOOD, 0.16), 1.0), (0.35, ring(2900, GLASS, 0.25), 0.25))


def haunted_attic_box_shutter():
    return mix(0.3, (0, decay(band(noise(0.04), 800, 6000), 0.015), 1), (0.07, decay(band(noise(0.04), 600, 5000), 0.02), 0.8), (0, ring(1900, METAL, 0.1), 0.25))


def haunted_attic_lid():
    x = band(noise(0.8), 200, 900) * 0.15
    creak = sum(sine(slide(210, 330, 0.8) * k + 9 * sine(17, 0.8), 0.8) / k for k in (1, 2, 3, 5)) * (0.5 + 0.5 * np.sign(sine(23, 0.8))) * 0.12
    return mix(1.2, (0, ring(900, METAL, 0.12), 0.5), (0.1, shape(x + creak, 0.1, 0.2), 1), (0.95, ring(120, WOOD, 0.24), 0.9))


def haunted_attic_lid_shut():
    return mix(0.6, (0, ring(105, WOOD, 0.4), 1.2), (0, decay(band(noise(0.2), 80, 900), 0.07), 1), (0.03, ring(800, METAL, 0.12), 0.25))


def haunted_attic_buttons():
    return mix(1.0, *[(t, ring(dice.uniform(1800, 4200), GLASS, 0.07), dice.uniform(0.2, 0.9)) for t in np.sort(dice.uniform(0, 0.8, 46))])


def haunted_attic_clack():
    return mix(0.6, *[(t, ring(dice.uniform(500, 950), WOOD, 0.1), dice.uniform(0.4, 1)) for t in (0, 0.05, 0.12, 0.16, 0.27, 0.33)])


def haunted_attic_card():
    return mix(0.6, (0, shape(band(noise(0.3), 1200, 7000), 0.05, 0.1), 0.4), (0.3, decay(band(noise(0.06), 400, 3000), 0.03), 1))


def haunted_attic_gears():
    return shape(mix(1.8, *[(i * 0.09, ring(850 + 60 * (i % 4), METAL, 0.08), 0.4) for i in range(19)]) + band(noise(1.8), 120, 700) * 0.15, 0.1, 0.3)


def haunted_attic_crank():
    return mix(0.35, *[(i * 0.07, ring(640, METAL, 0.09), 0.6) for i in range(4)], (0, shape(band(noise(0.3), 150, 900), 0.05, 0.1), 0.35))


def haunted_attic_flick():
    return decay(band(noise(0.06), 700, 6000), 0.02)


def haunted_attic_flutter():
    return mix(0.8, *[(i * 0.045 + dice.uniform(0, 0.01), decay(band(noise(0.04), 1500, 7000), 0.012), dice.uniform(0.3, 1)) for i in range(15)])


def haunted_attic_sheet_drop():
    x = band(noise(1.1), 200, 3500) * np.sin(np.linspace(0, np.pi, int(1.1 * RATE))) ** 1.5
    return x


def haunted_attic_tug():
    return mix(0.7, (0, shape(band(noise(0.5), 300, 2000), 0.05, 0.2), 0.7), (0.12, ring(95, WOOD, 0.3), 0.8))


def haunted_attic_breath():
    n = 3.2
    x = band(noise(n), 350, 1500) * (np.maximum(np.sin(np.linspace(0, 2 * np.pi, int(n * RATE))), 0) ** 1.4 + 0.75 * np.maximum(-np.sin(np.linspace(0, 2 * np.pi, int(n * RATE))), 0) ** 1.2)
    return shape(x, 0.1, 0.2)


# Music.

def reed(note, seconds, loud):
    """A barrel organ's pipe, a little out of tune with its neighbor."""
    f, t = hertz(note), times(seconds + 0.06)
    x = sum(np.sin(2 * np.pi * f * d * k * t) / k ** 1.3 for d in (0.996, 1.005) for k in (1, 2, 3, 4, 6))
    return shape(x * loud * 0.3 + band(noise(seconds + 0.06), 2000, 6000) * 0.012, 0.025, 0.05)


# In A minor, 24 bars of three. (bar, beat, note, beats)
WALTZ = [
    (0, 0, 76, 2), (0, 2, 74, 1), (1, 0, 72, 2), (1, 2, 71, 1), (2, 0, 69, 1), (2, 1, 71, 1), (2, 2, 72, 1), (3, 0, 71, 3),
    (4, 0, 74, 2), (4, 2, 72, 1), (5, 0, 71, 2), (5, 2, 69, 1), (6, 0, 68, 1), (6, 1, 69, 1), (6, 2, 71, 1), (7, 0, 69, 3),
    (8, 0, 76, 1), (8, 1, 77, 1), (8, 2, 76, 1), (9, 0, 81, 3), (10, 0, 79, 1), (10, 1, 77, 1), (10, 2, 74, 1), (11, 0, 79, 3),
    (12, 0, 77, 1), (12, 1, 76, 1), (12, 2, 74, 1), (13, 0, 76, 2), (13, 2, 72, 1), (14, 0, 71, 1), (14, 1, 68, 1), (14, 2, 71, 1), (15, 0, 69, 2), (15, 2, 71, 1),
    (16, 0, 72, 2), (16, 2, 76, 1), (17, 0, 75, 2), (17, 2, 72, 1), (18, 0, 74, 1), (18, 1, 71, 1), (18, 2, 68, 1), (19, 0, 72, 3),
    (20, 0, 77, 2), (20, 2, 74, 1), (21, 0, 76, 1), (21, 1, 72, 1), (21, 2, 69, 1), (22, 0, 71, 1), (22, 1, 72, 1), (22, 2, 68, 1), (23, 0, 69, 3),
]
CHORDS = [(45, 57, 60, 64), (45, 57, 60, 64), (41, 57, 60, 65), (40, 56, 59, 64), (38, 57, 62, 65), (40, 56, 59, 62), (40, 56, 59, 62), (45, 57, 60, 64),
    (45, 57, 60, 64), (41, 57, 60, 65), (38, 57, 62, 65), (43, 55, 59, 65), (38, 57, 62, 65), (45, 57, 60, 64), (40, 56, 59, 62), (45, 57, 60, 64),
    (45, 57, 60, 64), (47, 57, 60, 63), (40, 56, 59, 62), (45, 57, 60, 64), (38, 57, 62, 65), (45, 57, 60, 64), (40, 56, 59, 62), (45, 57, 60, 64)]


def waltz(beat, voice, low, high):
    placed = [((bar * 3 + at) * beat, voice(note, long * beat * 0.92, 1), high) for bar, at, note, long in WALTZ]
    for bar, (root, *rest) in enumerate(CHORDS):
        placed.append((bar * 3 * beat, voice(root, beat * 0.8, 1), low * 1.3))
        for k in (1, 2):
            placed += [((bar * 3 + k) * beat, voice(n, beat * 0.45, 1), low * 0.6) for n in rest]
    return mix(24 * 3 * beat, *placed)


def loop_haunted_attic_organ():
    x = waltz(0.42, reed, 0.45, 0.8)
    puff = np.tile(shape(band(noise(0.63), 100, 500), 0.2, 0.2), 200)[: len(x)]
    return echo_loop(x + puff * 0.04, 0.9, 0.2)


def loop_haunted_attic_cylinder():
    """The same waltz, hummed and scraped onto wax."""
    x = band(waltz(0.5, clarinet, 0.4, 1.0), 420, 2700)
    n = len(x) / RATE
    turn = 1 + 0.5 * sine(2.6, n) * 0.2
    hiss = band(noise(n), 900, 5200) * 0.07 * turn[: len(x)]
    ticks = mix(n, *[(k / 2.6, decay(noise(0.02), 0.004), 0.35) for k in range(int(n * 2.6))])
    return x + hiss[: len(x)] + ticks[: len(x)]


def haunted_attic_horn():
    """What is on the cylinder with no label: this building, a good while before there was one."""
    def step(p):
        return mix(0.35, (0, ring(p, WOOD, 0.2), 1), (0, decay(band(noise(0.1), 200, 2000), 0.04), 0.6))
    ding = ring(1150, BELL, 1.4)
    x = mix(13, (1.0, ding, 0.7), (1.9, shape(band(noise(1.6), 90, 700), 0.3, 0.4), 0.8), *[(4 + i * 0.72, step(150 + 12 * (i % 2)), 0.6 + i * 0.06) for i in range(8)],
        (10.6, haunted_attic_lid()[: int(0.9 * RATE)], 0.8))
    n = len(x) / RATE
    return band(x, 300, 3000) + band(noise(n), 900, 5200)[: len(x)] * 0.05


def haunted_attic_applause():
    """Gloved hands, a long way off."""
    claps = [(dice.triangular(0, 1.0, 3.6), decay(band(noise(0.06), 250, 1100), 0.03), dice.uniform(0.2, 0.9)) for _ in range(190)]
    return room(mix(4.2, *claps), 1.2, 0.5, 2000)


if __name__ == "__main__":
    made = {n: f for n, f in list(globals().items()) if n.startswith(("haunted_attic_", "loop_haunted_attic_")) and callable(f)}
    for name in sys.argv[1:] or [n for n in made if not (OUT / f"{n}.ogg").exists()]:
        save(name, made[name](), 0.6, 1 if name.startswith("loop") else 2)
        print(name)
    log = OUT.parents[1] / "docs/assets.csv"
    known = log.read_text()
    with log.open("a") as file:
        for name in made:
            if f"/{name}.ogg" not in known:
                file.write(f"art/sounds/{name}.ogg,Made by tools/audio/haunted_attic.py,Made for Skyrise,Skyrise,Own work\n")
