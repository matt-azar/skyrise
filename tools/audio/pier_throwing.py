#!/usr/bin/env python3
"""Makes the sounds of Cloud Pier's skill games. Name some to make only those again."""
import sys

from synth import *

TIN = [(1, 1, 0.16), (1.83, 0.8, 0.12), (2.76, 0.6, 0.1), (4.1, 0.5, 0.06), (5.9, 0.35, 0.04)]
CHURN = [(1, 1, 0.3), (2.31, 0.75, 0.2), (3.87, 0.5, 0.14), (5.6, 0.3, 0.08)] # A hollow metal bottle


def _hit(low, high, seconds=0.05, fade=0.02):
    return decay(band(noise(seconds), low, high), fade, 0.0005)


def pier_throwing_whoosh():
    swell = np.sin(np.pi * np.linspace(0, 1, int(0.28 * RATE))) ** 2
    return band(noise(0.28), 380, 1500) * swell


def _bottle(pitch):
    return room(mix(0.5, (0, _hit(800, 6000), 0.8), (0, ring(pitch, CHURN, 0.45), 0.8), (0.07, ring(pitch * 1.07, CHURN, 0.3), 0.25)), 0.4, 0.15)


def pier_throwing_bottle_0():
    return _bottle(610)


def pier_throwing_bottle_1():
    return _bottle(740)


def pier_throwing_bottle_2():
    return _bottle(525)


def pier_throwing_lead():
    """The heavy one: hardly any ring in it."""
    return room(mix(0.5, (0, _hit(200, 1800, 0.08, 0.04), 1), (0, ring(148, [(1, 1, 0.12), (2.3, 0.6, 0.07), (4.1, 0.3, 0.05)], 0.3), 1)), 0.3, 0.12)


def pier_throwing_canvas():
    """A ball into the sagging cloth at the back."""
    return room(mix(0.4, (0, _hit(70, 420, 0.25, 0.14), 1), (0.01, _hit(900, 3000, 0.1, 0.05), 0.15)), 0.3, 0.1)


def pier_throwing_hood():
    """A tin hood let down on its chain, and landing."""
    links = [(i * 0.052 + dice.uniform(0, 0.012), ring(dice.uniform(1900, 3100), METAL, 0.07), dice.uniform(0.15, 0.4)) for i in range(14)]
    return room(mix(1.2, *links, (0.76, ring(236, TIN, 0.4), 1), (0.76, _hit(200, 2600, 0.08), 0.8)), 0.5, 0.18)


def pier_throwing_chain():
    links = [(i * 0.052 + dice.uniform(0, 0.012), ring(dice.uniform(1900, 3100), METAL, 0.07), dice.uniform(0.2, 0.5)) for i in range(15)]
    return room(mix(0.9, *links), 0.4, 0.15)


def _clink(pitch):
    return room(mix(0.4, (0, ring(pitch, GLASS, 0.35), 1), (0, _hit(3000, 9000, 0.02, 0.008), 0.4)), 0.3, 0.12)


def pier_throwing_clink_0():
    return _clink(2150)


def pier_throwing_clink_1():
    return _clink(2480)


def pier_throwing_clink_2():
    return _clink(1890)


def pier_throwing_ringed():
    """A ring that has caught a neck, going round and round and down."""
    hits, at, gap = [], 0.0, 0.085
    while at < 0.8:
        hits.append((at, ring(dice.uniform(1950, 2250), GLASS, 0.2), 0.35 + 0.65 * np.exp(-at * 2)))
        at += gap
        gap = max(gap * 0.88, 0.022)
    return room(mix(1.2, *hits), 0.4, 0.15)


def pier_throwing_pop_0():
    return room(mix(0.25, (0, _hit(300, 9000, 0.09, 0.03), 1), (0, decay(sine(slide(420, 130, 0.08), 0.08), 0.05), 0.7)), 0.5, 0.25)


def pier_throwing_pop_1():
    return room(mix(0.25, (0, _hit(250, 7000, 0.1, 0.035), 1), (0, decay(sine(slide(330, 110, 0.09), 0.09), 0.06), 0.8)), 0.5, 0.25)


def pier_throwing_fizz():
    """One too tired to pop."""
    lips = np.sign(np.sin(2 * np.pi * np.cumsum(slide(190, 70, 0.7) * (1 + 0.1 * np.sin(2 * np.pi * 13 * times(0.7)))) / RATE))
    return shape(band(lips * 0.5 + noise(0.7) * 0.4, 260, 2600) * np.linspace(1, 0.1, int(0.7 * RATE)), 0.005, 0.2)


def pier_throwing_stick():
    """A dart in soft wood."""
    return room(mix(0.35, (0, _hit(300, 3500, 0.04, 0.015), 0.9), (0, ring(210, WOOD, 0.2), 1), (0.01, decay(sine(62, 0.25) * sine(31, 0.25), 0.2), 0.5)), 0.3, 0.1)


def pier_throwing_glance():
    return room(mix(0.4, (0, ring(480, WOOD, 0.15), 0.6), (0, _hit(1500, 6000, 0.03, 0.012), 0.6), (0.2, ring(900, METAL, 0.15), 0.3)), 0.3, 0.1)


def pier_throwing_blow_up():
    """Air through a perished hose, and forty balloons creaking tight."""
    air = shape(band(noise(2.2), 500, 5200) * 0.35, 0.25, 0.7)
    squeaks = [(dice.uniform(0.3, 1.8), shape(np.sin(2 * np.pi * np.cumsum(slide(dice.uniform(500, 900), dice.uniform(900, 1500), 0.09)) / RATE), 0.02, 0.05), dice.uniform(0.04, 0.12)) for _ in range(16)]
    return room(mix(2.2, (0, air, 1), (0, ring(300, METAL, 0.1), 0.2), *squeaks), 0.3, 0.1)


def pier_throwing_shot():
    """An air rifle: a sharp cough, and the spring ringing behind it."""
    return room(mix(0.4, (0, _hit(350, 8000, 0.09, 0.028), 1), (0, decay(sine(slide(230, 90, 0.07), 0.07), 0.04), 0.9), (0.012, ring(410, METAL, 0.2), 0.18)), 0.5, 0.2)


def pier_throwing_pump():
    return mix(0.5, (0, _hit(700, 5000, 0.03, 0.012), 0.7), (0.05, shape(band(noise(0.15), 600, 2600), 0.05, 0.05), 0.2), (0.24, _hit(500, 4500, 0.04, 0.015), 1), (0.245, ring(520, METAL, 0.1), 0.3))


def pier_throwing_empty():
    return mix(0.15, (0, _hit(900, 5000, 0.03, 0.01), 1), (0, ring(1300, METAL, 0.06), 0.3))


def _tin(pitch):
    """A pellet on a tin bird, and the bird going over on its hinge."""
    return room(mix(0.6, (0, ring(pitch, TIN, 0.4), 1), (0, _hit(2500, 9000, 0.02, 0.006), 0.8), (0.13, ring(pitch * 0.52, TIN, 0.25), 0.55), (0.13, _hit(300, 2400, 0.04, 0.02), 0.4)), 0.5, 0.2)


def pier_throwing_tin_0():
    return _tin(880)


def pier_throwing_tin_1():
    return _tin(1010)


def pier_throwing_tin_2():
    return _tin(790)


def pier_throwing_tick():
    """A pellet that only found scenery."""
    return room(mix(0.2, (0, _hit(1200, 7000, 0.03, 0.01), 1), (0, ring(700, WOOD, 0.1), 0.6)), 0.3, 0.12)


def pier_throwing_spring():
    """A bird standing up again."""
    return mix(0.25, (0, ring(1500, METAL, 0.1), 0.3), (0.02, _hit(800, 5000, 0.03, 0.012), 0.8), (0.06, ring(930, TIN, 0.1), 0.3))


def pier_throwing_star():
    """An iron star spinning on a dry pin."""
    ticks = np.cumsum(np.linspace(0.045, 0.2, 13))
    return room(mix(1.7, (0, ring(1320, TIN, 0.5), 1), *[(t, ring(1700, METAL, 0.06), 0.28 * (1 - i / 16)) for i, t in enumerate(ticks)]), 0.4, 0.15)


def pier_throwing_pipe():
    """A clay pipe."""
    bits = [(dice.uniform(0.02, 0.35), ring(dice.uniform(2200, 4600), WOOD, 0.08), dice.uniform(0.1, 0.35)) for _ in range(9)]
    return room(mix(0.5, (0, _hit(1800, 9000, 0.05, 0.02), 1), (0, ring(1750, WOOD, 0.1), 0.7), *bits), 0.3, 0.12)


def pier_throwing_bell():
    """The bell behind the bull's-eye."""
    return room(ring(1480, BELL, 1.6), 0.8, 0.25)


def loop_pier_throwing_ducks():
    """The chain that carries the ducks: links over a sprocket and one dry roller."""
    out = band(noise(6), 70, 260) * 0.12
    for i in range(36):
        at = i / 6 + dice.uniform(0, 0.012)
        out += mix(6, (at, ring(620 + 60 * (i % 3), METAL, 0.06), 0.25), (at, _hit(500, 3200, 0.03, 0.012), 0.35))
    for i in range(4):
        out += mix(6, (i * 1.5 + 0.4, shape(sine(slide(1150, 1290, 0.22), 0.22), 0.08, 0.1), 0.05))
    return seamless(out)


def pier_throwing_mallet():
    """A rubber-faced mallet on an iron pad."""
    return room(mix(0.7, (0, decay(sine(slide(95, 42, 0.3), 0.3), 0.22), 1), (0, _hit(90, 1100, 0.09, 0.04), 0.9), (0.004, ring(310, METAL, 0.25), 0.25)), 0.8, 0.25)


def pier_throwing_puck():
    """The puck running up its wire."""
    n = 1.2
    whirr = band(noise(n), 1300, 3600) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * np.cumsum(slide(88, 20, n)) / RATE)))
    return shape(whirr * np.linspace(1, 0.05, int(n * RATE)) + sine(slide(760, 380, n), n) * 0.06 * np.linspace(1, 0, int(n * RATE)), 0.01, 0.2)


def pier_throwing_land():
    return room(mix(0.4, (0, ring(270, METAL, 0.3), 0.7), (0, _hit(150, 1700, 0.05, 0.025), 1), (0.11, ring(290, METAL, 0.15), 0.25)), 0.4, 0.15)


def pier_throwing_gong():
    """The big bell on top of the tower."""
    return room(mix(3.2, (0, ring(720, BELL, 3.0), 1), (0, ring(724, BELL, 3.0), 0.5), (0, _hit(1500, 7000, 0.02, 0.008), 0.6)), 1.4, 0.35)


def pier_throwing_horn():
    """The barker's speaker waking up: a click and a little hum."""
    hum = np.tanh(sine(60, 0.9) * 2) * 0.18 + band(noise(0.9), 400, 3000) * 0.08
    return mix(0.95, (0, _hit(400, 3500, 0.03, 0.012), 1), (0.02, shape(hum, 0.05, 0.3), 1))


for name, made in list(globals().items()):
    if name.startswith(("pier_", "loop_")) and getattr(made, "__module__", "") == "__main__":
        if name in sys.argv[1:] or (not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.5 if name.startswith("loop_") else 0.7, quality=1)
            print("made", name)
