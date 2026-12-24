#!/usr/bin/env python3
"""Makes the sounds of the carhop's work at the Comet Diner. Name some to make only those again.

  tools/audio/diner_hop.py
  tools/audio/diner_hop.py diner_hop_bell
"""
import sys

from synth import *

STEELY = [(1, 1, 0.3), (1.52, 0.8, 0.26), (2.31, 0.7, 0.2), (3.37, 0.5, 0.15), (4.9, 0.35, 0.1), (6.8, 0.2, 0.06)]


def tick(low=900, high=6000, fade=0.012):
    return decay(band(noise(0.08), low, high), fade, 0.0005)


def china(pitch=1900):
    return ring(pitch, [(1, 1, 0.09), (1.83, 0.6, 0.07), (2.9, 0.4, 0.05), (4.6, 0.25, 0.03)], 0.25)


# Rolling

def loop_diner_hop_roll():
    """Eight hard little wheels on smooth ground, with loose bearings in them."""
    t = times(5)
    rumble = band(noise(5), 70, 420) * (0.8 + 0.2 * np.sin(2 * np.pi * 9 * t))
    whirr = band(noise(5), 1500, 4200) * (0.25 + 0.75 * np.maximum(np.sin(2 * np.pi * 31 * t + 2 * np.sin(2 * np.pi * 0.6 * t)), 0) ** 3)
    joints = mix(5, *[(0.36 * i + dice.uniform(0, 0.03), tick(200, 1600, 0.02), 0.5) for i in range(13)])
    return seamless(rumble * 1.4 + whirr * 0.28 + joints * 0.5)


def loop_diner_hop_gravel():
    grains = mix(5, *[(dice.uniform(0, 4.9), tick(500, 5200, dice.uniform(0.003, 0.014)), dice.uniform(0.1, 0.9)) for _ in range(900)])
    return seamless(band(noise(5), 60, 500) * 0.8 + grains * 0.55)


def diner_hop_push():
    return shape(band(noise(0.38), 500, 3000) * np.sin(np.linspace(0, np.pi, int(0.38 * RATE))) ** 1.5, 0.05, 0.15)


def diner_hop_bump():
    return room(mix(0.35, (0, decay(sine(slide(150, 80, 0.3), 0.3), 0.12), 1), (0, tick(200, 1500, 0.04), 0.6), (0.05, tick(1500, 5000, 0.01), 0.25)), 0.3, 0.12)


def diner_hop_laces():
    pull = band(noise(0.18), 1800, 7000) * np.sin(np.linspace(0, np.pi, int(0.18 * RATE)))
    return mix(0.75, (0, pull, 0.5), (0.24, pull, 0.6), (0.52, tick(300, 2400, 0.03), 0.8), (0.56, ring(900, METAL, 0.12), 0.12))


# Trays and dishes

def diner_hop_tray_down():
    return room(mix(0.6, (0, tick(300, 2600, 0.03), 0.8), (0, ring(410, STEELY, 0.5), 0.4), (0.05, ring(430, STEELY, 0.3), 0.15), (0.05, tick(600, 3000, 0.015), 0.3)), 0.4, 0.12)


def diner_hop_tray_up():
    scrape = shape(band(noise(0.16), 1500, 6000), 0.03, 0.1)
    return room(mix(0.5, (0, scrape, 0.35), (0.1, ring(520, STEELY, 0.35), 0.35)), 0.4, 0.12)


def diner_hop_plate():
    return room(mix(0.35, (0, china(), 0.6), (0, tick(400, 2600, 0.02), 0.7), (0.045, china(2050), 0.2)), 0.35, 0.1)


def diner_hop_rattle():
    return room(mix(0.8, *[(0.07 * i + dice.uniform(0, 0.03), china(dice.uniform(1600, 2500)), dice.uniform(0.2, 0.6)) for i in range(9)]), 0.35, 0.12)


def diner_hop_drop():
    return room(mix(1.0, (0, tick(200, 1800, 0.04), 1), (0, china(1500), 0.8), (0.16, china(1700), 0.45), (0.28, china(1850), 0.3), (0.37, china(1950), 0.2), (0.43, china(2000), 0.14), (0.47, china(2050), 0.1)), 0.5, 0.18)


def diner_hop_wash():
    drops = mix(1.2, *[(dice.uniform(0.1, 1.0), decay(sine(slide(dice.uniform(400, 700), dice.uniform(900, 1500), 0.06), 0.06), 0.05), dice.uniform(0.1, 0.4)) for _ in range(22)])
    slosh = shape(band(noise(1.1), 250, 1800) * (0.4 + 0.6 * np.sin(2 * np.pi * 2.2 * times(1.1)) ** 2), 0.03, 0.6)
    return room(mix(1.2, (0, slosh, 0.9), (0, drops, 0.6), (0.04, china(1400), 0.25), (0.3, china(1650), 0.15)), 0.4, 0.12)


# Money, paper and bells

def coin(pitch):
    return ring(pitch, [(1, 1, 0.14), (1.61, 0.7, 0.1), (2.43, 0.5, 0.08), (3.2, 0.3, 0.05)], 0.3)


def diner_hop_coins():
    return room(mix(0.7, (0, coin(4100), 0.5), (0.07, coin(4700), 0.45), (0.13, coin(3800), 0.4), (0.24, coin(4400), 0.25)), 0.3, 0.08)


def diner_hop_slot():
    return room(mix(0.9, (0, coin(4300), 0.4), (0.1, tick(900, 5000, 0.01), 0.4), (0.2, tick(700, 4000, 0.012), 0.4), (0.31, tick(500, 3000, 0.02), 0.5), (0.42, coin(3300), 0.25), (0.42, tick(200, 1500, 0.04), 0.7)), 0.3, 0.1)


def diner_hop_jar():
    return room(mix(0.8, *[(0.045 * i + dice.uniform(0, 0.03), coin(dice.uniform(3300, 5200)), dice.uniform(0.15, 0.45)) for i in range(9)], (0.05, ring(2300, GLASS, 0.5), 0.35)), 0.3, 0.1)


def diner_hop_punch():
    return room(mix(0.5, (0, tick(300, 2200, 0.04), 1), (0.01, ring(260, METAL, 0.25), 0.6), (0.14, ring(1350, BELL, 0.35), 0.25)), 0.3, 0.12)


def diner_hop_bell():
    """Two quick strokes on a small counter gong."""
    stroke = ring(1180, [(1, 1, 1.0), (2.01, 0.6, 0.7), (2.98, 0.35, 0.4), (4.17, 0.25, 0.25), (5.4, 0.12, 0.12)], 1.3)
    return room(mix(1.6, (0, stroke, 0.8), (0, tick(1500, 7000, 0.006), 0.3), (0.2, stroke, 1)), 0.6, 0.15)


def diner_hop_bike_bell():
    trill = mix(0.9, *[(0.045 * i, ring(2350 if i % 2 else 2480, [(1, 1, 0.5), (2.7, 0.4, 0.25), (5.1, 0.15, 0.1)], 0.6), 0.6 * 0.88 ** i) for i in range(9)])
    return room(trill, 0.4, 0.1)


def diner_hop_crackle():
    pops = mix(0.5, *[(dice.uniform(0, 0.45), tick(800, 4000, 0.004), dice.uniform(0.1, 0.8)) for _ in range(24)])
    return shape(band(noise(0.5), 600, 3200) * 0.18 + pops * 0.6, 0.005, 0.15)


# Things that open

def diner_hop_locker():
    return room(mix(0.7, (0, tick(500, 3500, 0.02), 0.7), (0.05, ring(210, STEELY, 0.5), 0.5), (0.12, shape(band(noise(0.3), 700, 2600), 0.08, 0.2), 0.12), (0.4, ring(180, STEELY, 0.25), 0.25)), 0.5, 0.18)


def diner_hop_lid():
    return room(mix(0.6, (0, shape(band(noise(0.35), 250, 1400), 0.1, 0.15), 0.3), (0.34, decay(sine(slide(130, 90, 0.2), 0.2), 0.12), 0.9), (0.34, tick(300, 1800, 0.03), 0.6)), 0.4, 0.12)


def diner_hop_bottle():
    drip = [(0.2 + 0.09 * i, decay(sine(slide(700, 1300, 0.05), 0.05), 0.04), 0.12) for i in range(5)]
    return room(mix(0.8, (0, shape(band(noise(0.35), 500, 2600), 0.05, 0.25), 0.4), (0.03, ring(1750, GLASS, 0.3), 0.4), (0.1, ring(1960, GLASS, 0.25), 0.25), *drip), 0.3, 0.1)


def diner_hop_uncap():
    hiss = decay(band(noise(0.6), 3500, 12000), 0.4, 0.004)
    return room(mix(0.9, (0, tick(700, 5000, 0.015), 1), (0, decay(sine(slide(300, 620, 0.06), 0.06), 0.05), 0.7), (0.01, hiss, 0.4), (0.25, coin(3900), 0.2), (0.33, coin(4000), 0.1)), 0.3, 0.1)


# Machines for a coin

def diner_hop_scale():
    """A clockwork spring that winds up and runs down."""
    ticks = [(1.0 * (i / 26) ** 0.8, tick(1200, 6000, 0.005), 0.4) for i in range(26)] + [(1.05 + 1.4 * (i / 18) ** 1.4, tick(1000, 5000, 0.006), 0.35) for i in range(18)]
    return room(mix(2.9, *ticks, (0, band(noise(0.9), 200, 900) * np.linspace(1, 0, int(0.9 * RATE)), 0.15), (2.6, ring(1500, BELL, 0.3), 0.4)), 0.3, 0.1)


def loop_diner_hop_horse():
    """A geared motor with hooves in it, and a little music box tune of our own."""
    beat, count = 0.28, 32 # Of 8.96 seconds
    notes = [0, 4, 7, 4, 9, 7, 4, 0, 2, 5, 9, 5, 7, 5, 2, -1, 0, 4, 7, 12, 11, 7, 9, 5, 4, 7, 2, 5, 0, None, 0, None]
    length = beat * count
    box = [(i * beat, ring(hertz(79 + n), [(1, 1, 0.45), (3.0, 0.25, 0.15), (5.8, 0.1, 0.06)], 0.55), 0.35) for i, n in enumerate(notes) if n is not None]
    hooves = [(i * beat * 2 + d, mix(0.12, (0, ring(p, WOOD, 0.12), 1), (0, tick(500, 2500, 0.01), 0.3)), 0.3) for i in range(count // 2) for d, p in ((0, 640), (0.15, 760))]
    t = times(length)
    motor = band(noise(length), 80, 400) * 0.12 + 0.05 * np.sin(2 * np.pi * round(118 * length) / length * t)
    return mix(length, *box, *hooves) + motor


for name, made in list(globals().items()):
    if name.startswith(("diner_hop_", "loop_diner_hop_")) and callable(made):
        if name in sys.argv[1:] or (not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.5 if name.startswith("loop_") else 0.7, quality=1)
            print("made", name)
