#!/usr/bin/env python3
"""Makes the sounds of the Merrow House's cellar, laboratory, cold room and wine.

  tools/audio/haunted_lab.py            Make whatever is missing
  tools/audio/haunted_lab.py haunted_lab_brick   Make these again
"""
import sys

from synth import *


def crackle(seconds, rate, low=900, high=9000):
    return mix(seconds, *[(dice.uniform(0, seconds - 0.05), decay(band(noise(0.04), low, high), dice.uniform(0.003, 0.02)), dice.uniform(0.2, 1) ** 2) for _ in range(int(seconds * rate))])


# --- The machine

def loop_haunted_lab_arc():
    n = 5.0
    hum = np.sign(sine(60, n)) * 0.25 + np.sign(sine(120, n)) * 0.18
    x = band(hum + noise(n) * (0.4 + 0.6 * (sine(120, n) > 0.2)), 300, 7000) * (0.7 + 0.3 * band(noise(n), high=8) * 12)
    return seamless(x * 0.5 + crackle(n, 26), 0.8)


def loop_haunted_lab_hum():
    n = 6.0
    x = sine(60, n) + 0.5 * sine(120, n) + 0.25 * sine(180.3, n) + 0.1 * sine(300.6, n) + band(noise(n), 60, 400) * 0.6
    return seamless(x * (0.9 + 0.1 * sine(0.5, n)), 1.0)


def loop_haunted_lab_crank():
    n = 2.4
    x = band(noise(n), 150, 1400) * (0.5 + 0.25 * sine(1.6666, n)) * 0.6
    teeth = [(i * n / 32, ring(900 + 60 * (i % 3), WOOD, 0.05), 0.5) for i in range(32)]
    return seamless(x + mix(n, *teeth) + 0.1 * sine(220, n) * (1 + sine(5, n)) * 0.5, 0.3)


def haunted_lab_thunder():
    n = 7.0
    crack = mix(n, (0, decay(band(noise(0.5), 400, 9000), 0.12), 1.0), (0.03, crackle(0.8, 90, 300, 7000), 0.8))
    roll = band(noise(n), 25, 170) * np.exp(-times(n) * 0.75) * (1 + 1.6 * np.abs(band(noise(n), high=3)) * 20) * np.minimum(times(n) / 0.05, 1)
    return room(crack + roll * 1.6, 1.4, 0.3, 1500)


def haunted_lab_switch():
    return mix(0.8, (0, decay(band(noise(0.2), 400, 3000), 0.1, 0.05), 0.4), (0.16, ring(420, METAL, 0.3), 1), (0.165, ring(170, WOOD, 0.2), 1.2), (0.18, crackle(0.4, 60), 0.8))


def haunted_lab_spark():
    return mix(0.35, (0, decay(noise(0.1), 0.014, 0.0005), 1.0), (0.01, crackle(0.2, 60), 0.5), (0, decay(sine(slide(2400, 300, 0.05), 0.05), 0.02), 0.4))


def haunted_lab_jar_full():
    return mix(1.0, (0, ring(1240, GLASS, 0.9), 0.6), (0, crackle(0.25, 40), 0.3))


def haunted_lab_dial():
    return mix(0.12, (0, ring(1700, METAL, 0.06), 0.4), (0, decay(band(noise(0.04), 900, 5000), 0.012), 0.8))


def beat(first, second):
    thump = lambda p: mix(0.35, (0, decay(sine(slide(p * 1.7, p, 0.3, 0.4), 0.3), 0.16, 0.006), 1), (0, decay(band(noise(0.06), 200, 900), 0.03), 0.25))
    return mix(0.9, (0, thump(first), 1), (0.24, thump(second), 0.7), (0.02, ring(1500, METAL, 0.06), 0.1), (0.26, ring(1900, METAL, 0.05), 0.08), (0.5, ring(2300, WOOD, 0.03), 0.1))


def haunted_lab_heart():
    return beat(58, 72)


def haunted_lab_sheet():
    x = band(noise(1.5), 250, 3200) * np.abs(band(noise(1.5), high=6)) * 14
    return shape(x, 0.15, 0.6)


# --- Chemistry

def haunted_lab_drip_in():
    return mix(0.5, *[(i * 0.09, decay(sine(slide(500 + i * 80, 1300 + i * 90, 0.05), 0.05), 0.03), 0.6) for i in range(4)], (0, decay(band(noise(0.4), 500, 3000), 0.25, 0.05), 0.2))


def haunted_lab_fizz():
    return shape(band(noise(2.4), 2500, 9000) * np.exp(-times(2.4) * 1.4) * 0.5 + crackle(2.4, 160, 2000, 11000), 0.05, 0.5)


def haunted_lab_pop():
    return mix(0.6, (0, decay(sine(slide(300, 70, 0.15, 0.4), 0.15), 0.09), 1), (0, decay(band(noise(0.15), 300, 5000), 0.05), 0.7), (0.1, ring(2100, GLASS, 0.4), 0.15))


def haunted_lab_glow():
    x = sum(sine(p, 2.6) * a for p, a in ((440, 1), (662, 0.6), (881, 0.4), (1323, 0.2))) * (1 + 0.3 * sine(5, 2.6))
    return shape(x, 0.6, 1.5)


def haunted_lab_freeze():
    return mix(1.4, *[(dice.uniform(0, 1.0), ring(dice.uniform(2500, 5200), GLASS, 0.3), dice.uniform(0.1, 0.4)) for _ in range(26)], (0, shape(band(noise(1.2), 3000, 9000), 0.1, 0.8), 0.15))


def haunted_lab_smoke():
    return shape(band(noise(1.4), 200, 1600), 0.05, 1.2)


def haunted_lab_glass_note():
    return ring(980, GLASS, 1.2)


# --- The laboratory's other things

def haunted_lab_bones():
    return mix(0.9, *[(i * 0.055 + dice.uniform(0, 0.03), ring(dice.uniform(700, 1500), WOOD, 0.12), dice.uniform(0.3, 1)) for i in range(13)])


def haunted_lab_tone():
    return shape(sine(620, 0.09) + 0.2 * sine(1240, 0.09), 0.005, 0.01)


def loop_haunted_lab_tone():
    return seamless(sine(620, 1.5) + 0.2 * sine(1240, 1.5), 0.1)


def haunted_lab_sounder():
    return mix(0.1, (0, ring(1500, METAL, 0.05), 0.5), (0, ring(700, WOOD, 0.05), 1))


def haunted_lab_blink():
    return mix(0.12, (0, decay(band(noise(0.05), 300, 1800), 0.02), 1), (0.03, decay(sine(slide(300, 500, 0.05), 0.05), 0.03), 0.4))


def haunted_lab_chalk():
    x = band(noise(1.3), 1800, 7000) * (np.abs(band(noise(1.3), high=9)) * 16)
    return mix(1.4, (0, shape(x, 0.02, 0.05), 0.6), *[(t, decay(band(noise(0.03), 800, 5000), 0.01), 1) for t in (0, 0.3, 0.52, 0.95, 1.2)])


def loop_haunted_lab_xray():
    n = 4.0
    return seamless(sine(100, n) * 0.4 + band(np.sign(sine(100, n)), 600, 3000) * 0.4 + crackle(n, 8, 2000, 9000) * 0.6, 0.6)


# --- The cold room

def haunted_lab_drawer_out():
    x = band(noise(1.3), 80, 900) * (0.7 + 0.3 * sine(11, 1.3))
    return mix(1.7, (0, ring(520, METAL, 0.3), 0.6), (0.08, shape(x, 0.08, 0.2), 0.8), (1.3, ring(190, METAL, 0.4), 0.8))


def haunted_lab_drawer_in():
    x = band(noise(0.8), 80, 900) * (0.7 + 0.3 * sine(12, 0.8))
    return mix(1.5, (0, shape(x, 0.05, 0.1), 0.7), (0.78, ring(150, METAL, 0.6), 1.4), (0.8, ring(560, METAL, 0.3), 0.6))


def haunted_lab_knock():
    return room(mix(0.3, (0, ring(165, METAL, 0.25), 1), (0, decay(band(noise(0.05), 200, 1200), 0.03), 0.8)), 0.5, 0.35, 1500)


def haunted_lab_ice():
    return mix(0.6, (0, decay(band(noise(0.08), 1500, 9000), 0.03), 1), (0.01, ring(3100, GLASS, 0.3), 0.4), *[(0.06 + i * 0.05, ring(dice.uniform(3500, 6000), GLASS, 0.15), 0.15) for i in range(6)])


def loop_haunted_lab_drip():
    n = 9.0
    drop = lambda p: room(decay(sine(slide(p, p * 1.7, 0.06), 0.06), 0.045), 1.0, 0.5, 5000)
    return seamless(mix(n, *[(t, drop(p), l) for t, p, l in ((0.6, 900, 1), (2.9, 1040, 0.6), (4.1, 880, 0.9), (6.6, 960, 0.8), (7.3, 1200, 0.4))]) + band(noise(n), 60, 300) * 0.02, 0.8)


def haunted_lab_breath():
    return shape(band(noise(1.8), 400, 2600) * np.sin(np.linspace(0, np.pi, int(1.8 * RATE))) ** 2, 0.1, 0.4)


def haunted_lab_drain():
    """Somebody a long way down, humming."""
    n = 6.0
    out = silence(n)
    for start, note, long in ((0.2, 57, 1.1), (1.3, 60, 0.6), (1.9, 64, 1.4), (3.4, 62, 0.6), (4.0, 57, 1.6)):
        p = hertz(note)
        out += mix(n, (start, shape((sine(p * 1.0, long) + 0.4 * sine(p * 2, long) + 0.15 * sine(p * 3, long)) * (1 + 0.05 * sine(5, long)), 0.15, 0.3), 1))
    return room(band(out, 90, 900), 2.0, 1.2, 900)


def haunted_lab_scale():
    return mix(1.0, (0, ring(240, METAL, 0.5), 0.8), (0.1, ring(850, METAL, 0.2), 0.3), (0.3, ring(230, METAL, 0.4), 0.4))


# --- The cellar and the wine

def haunted_lab_brick():
    scrape = band(noise(0.45), 700, 5000) * np.linspace(1, 0.4, int(0.45 * RATE))
    return mix(1.2, (0, shape(scrape, 0.05, 0.1), 0.35), (0.5, ring(310, WOOD, 0.15), 1.2), (0.5, decay(band(noise(0.2), 200, 3000), 0.08), 0.9), (0.8, ring(1500, METAL, 0.12), 0.25), (0.95, ring(1500, METAL, 0.12), 0.2))


def haunted_lab_chisel():
    return mix(0.35, (0, ring(2100, METAL, 0.2), 0.6), (0, decay(band(noise(0.08), 900, 7000), 0.03), 1), (0.08, crackle(0.2, 50, 800, 4000), 0.25))


def haunted_lab_plane():
    return shape(band(noise(0.7), 900, 5000) * np.linspace(0.5, 1, int(0.7 * RATE)), 0.06, 0.12)


def haunted_lab_hammer():
    return mix(0.35, (0, ring(330, WOOD, 0.15), 1), (0, ring(1750, METAL, 0.12), 0.4), (0, decay(band(noise(0.05), 400, 4000), 0.02), 0.8))


def haunted_lab_coffin():
    x = band(noise(1.0), 90, 700) * 0.5 + np.sign(sine(slide(70, 130, 1.0), 1.0)) * band(noise(1.0), 300, 1500) * 0.5
    return mix(1.4, (0, shape(x, 0.1, 0.2), 0.6), (1.0, ring(130, WOOD, 0.3), 1.6))


def haunted_lab_squeak():
    n = 0.35
    return mix(n, (0, shape(sine(slide(3300, 4300, 0.09), 0.09), 0.01, 0.03), 0.8), (0.15, shape(sine(slide(3800, 3100, 0.12), 0.12), 0.01, 0.05), 0.6))


def haunted_lab_scurry():
    return mix(1.3, *[(i * 0.045 + dice.uniform(0, 0.012), decay(band(noise(0.02), 1200, 6000), 0.008), dice.uniform(0.3, 1)) for i in range(26)])


def loop_haunted_lab_rope():
    n = 3.0
    x = band(noise(n), 100, 700) * (0.6 + 0.4 * sine(3.3333, n))
    return seamless(x + mix(n, *[(i * 0.3, ring(420, WOOD, 0.1), 0.3) for i in range(10)]), 0.3)


def haunted_lab_blow():
    """A breath across a bottle, at middle C. Played faster and slower for the rest."""
    n = 1.3
    p = hertz(60)
    air = band(noise(n), p * 0.8, p * 1.25, 2) * 1.6 + band(noise(n), 800, 4000) * 0.12
    return shape(sine(p, n) + 0.12 * sine(p * 2, n) + 0.05 * sine(p * 3, n) + air, 0.07, 0.35)


def haunted_lab_cork():
    return mix(0.5, (0, shape(band(noise(0.2), 700, 3000), 0.05, 0.02), 0.25), (0.2, decay(sine(slide(420, 820, 0.05), 0.05), 0.035), 1), (0.2, decay(noise(0.04), 0.01), 0.4))


def haunted_lab_glug():
    return mix(1.6, *[(i * 0.17, decay(sine(slide(240 + i * 22, 420 + i * 30, 0.1), 0.1), 0.07, 0.01), 0.8) for i in range(8)], (0, shape(band(noise(1.5), 500, 2500), 0.1, 0.3), 0.15))


def haunted_lab_jingle():
    """The bells on a fool's cap, through brick."""
    return band(room(mix(2.4, *[(t, ring(p, BELL, 0.8), l) for t, p, l in ((0, 2900, .8), (.05, 3300, .5), (.35, 3050, .7), (.42, 2700, .4), (.9, 3200, .8), (.95, 2950, .5), (1.5, 2800, .3))]), 0.8, 0.5), high=2800)


def haunted_lab_shelf():
    x = band(noise(2.6), 40, 260) * (0.8 + 0.4 * sine(6, 2.6))
    return mix(3.2, (0, ring(900, GLASS, 0.4), 0.3), (0.1, ring(300, WOOD, 0.2), 1), (0.35, shape(x, 0.3, 0.4), 1), *[(0.5 + dice.uniform(0, 2), ring(dice.uniform(1400, 2600), GLASS, 0.3), 0.08) for _ in range(16)], (2.9, ring(100, WOOD, 0.3), 1.2))


if __name__ == "__main__":
    made = {n: f for n, f in list(globals().items()) if n.startswith(("haunted_lab_", "loop_haunted_lab_")) and callable(f)}
    for name in sys.argv[1:] or [n for n in made if not (OUT / f"{n}.ogg").exists()]:
        save(name, made[name](), 0.6, 1 if name.startswith("loop") else 2)
        print(name)
