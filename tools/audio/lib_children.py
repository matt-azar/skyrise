#!/usr/bin/env python3
"""Makes the sounds of the children's room at the Lanthorn Library: tools/audio/lib_children.py [name ...]"""
import sys

from synth import *


def card(seconds, low=400, high=5000, flutter=22.0):
    """Big stiff paper on its way through the air."""
    t = times(seconds)
    wave = 0.55 + 0.45 * np.sin(2 * np.pi * flutter * t * (1 - 0.35 * t / seconds)) ** 2
    return band(noise(seconds), low, high) * wave * np.sin(np.pi * t / seconds) ** 1.4


def flap(loud=1.0, pitch=95): return mix(0.4, (0, decay(band(noise(0.35), 120, 2600), 0.12), loud), (0, decay(sine(slide(pitch, pitch * 0.6, 0.25), 0.25), 0.12), loud * 0.8))


def page(): return room(mix(3.6, (0.05, card(1.5, 250, 3200, 9), 0.6), (0.9, card(1.7, 500, 6000, 16), 0.5), (1.7, card(1.5, 200, 2400, 7), 0.7), (3.0, flap(0.8), 0.9), *[(0.4 + i * 0.27, flap(0.25, 160), 0.35) for i in range(9)]), 0.5, 0.2)
def rustle(): return mix(0.6, (0, card(0.5, 1200, 8000, 34), 0.8), (0.1, decay(band(noise(0.2), 2500, 9000), 0.05), 0.4), (0.27, decay(band(noise(0.2), 2000, 8000), 0.04), 0.3))
def slide_(): return mix(0.5, (0, card(0.4, 900, 5000, 40), 0.7), (0.36, decay(band(noise(0.1), 500, 3000), 0.03), 0.9))
def crank(): return room(mix(3.2, *[(0.04 + i * 0.115 + dice.uniform(0, 0.012), decay(band(noise(0.05), 1500, 7000), 0.018) + 0.25 * ring(2100, METAL, 0.05), 0.5 + 0.2 * (i % 4 == 0)) for i in range(26)]), 0.2, 0.15)
def growl():
    n = 1.5; t = times(n); f = 62 + 14 * np.sin(2 * np.pi * 0.7 * t); buzz = np.sign(sine(f, n)) * 0.5 + sine(f * 2, n) * 0.4
    return room(shape(band(buzz * (0.6 + 0.4 * np.sin(2 * np.pi * 23 * t)) + noise(n) * 0.12, 70, 900) * np.sin(np.pi * t / n), 0.1, 0.3), 0.4, 0.2)
def cards(): return room(mix(1.7, *[(0.02 + 1.3 * (i / 34) ** 0.8, decay(band(noise(0.08), 900, 7500), 0.03), dice.uniform(0.4, 0.9)) for i in range(34)], (0.1, card(1.3, 700, 6000, 26), 0.35)), 0.4, 0.2)
def thorns(): return room(mix(1.6, *[(dice.uniform(0, 1.2), decay(band(noise(0.06), 700, 5000), 0.02), dice.uniform(0.3, 1)) for _ in range(38)], (0.05, card(1.4, 300, 2800, 13), 0.5), (0.2, shape(band(np.sign(sine(slide(130, 190, 0.9), 0.9)), 200, 1500), 0.2, 0.3), 0.06)), 0.4, 0.2)
def whale():
    call = sine(slide(150, 88, 1.8, 1.6) + 5 * np.sin(2 * np.pi * 4.5 * times(1.8)), 1.8); call += 0.4 * sine(slide(300, 176, 1.8, 1.6), 1.8)
    return room(mix(2.9, (0, shape(call, 0.3, 0.8), 0.6), (1.2, card(1.5, 300, 4500, 5), 0.6), (1.55, flap(1, 60), 0.9)), 1.4, 0.4)
def wheel(): return room(mix(1.0, *[(i * 0.075, decay(band(noise(0.05), 1200, 5000), 0.015), 0.6) for i in range(8)], (0.62, ring(1568, GLASS, 0.4), 0.25)), 0.4, 0.2)
def bell(): return room(mix(2.4, (0, ring(1046.5, BELL, 2.2, 0.002), 0.8), (0.28, ring(1046.5, BELL, 2.0, 0.002), 0.5), (0, decay(band(noise(0.03), 3000), 0.01), 0.3)), 0.9, 0.25)
def creak(): return band(np.sign(sine(slide(95, 140, 0.5) * (1 + 0.05 * np.sin(2 * np.pi * 31 * times(0.5))), 0.5)), 260, 1800) * np.sin(np.pi * times(0.5) / 0.5) ** 2
def curtain(): return mix(1.1, (0, card(1.0, 500, 4200, 5), 0.7), *[(0.05 + i * 0.085, ring(dice.uniform(2600, 3400), METAL, 0.12), 0.14) for i in range(11)])
def click(): return mix(0.12, (0, decay(band(noise(0.05), 1500, 8000), 0.01), 0.9), (0.03, ring(1800, WOOD, 0.08), 0.5))
def stamp(): return mix(0.4, (0, decay(sine(slide(170, 90, 0.15), 0.15), 0.07), 0.9), (0, decay(band(noise(0.1), 300, 2500), 0.04), 0.6), (0.2, decay(band(noise(0.1), 1500, 6000), 0.03), 0.25))
def ink(): return mix(0.35, (0, decay(band(noise(0.2), 200, 1600), 0.06), 0.8), (0.12, decay(band(noise(0.2), 800, 3500), 0.05), 0.4))
def block(): return mix(0.25, (0, ring(720, WOOD, 0.2, 0.02), 0.9), (0.055, ring(860, WOOD, 0.15, 0.02), 0.35))
def marble(): return mix(0.5, (0, ring(3900, GLASS, 0.3), 0.6), (0.07, ring(4300, GLASS, 0.3), 0.35), (0.15, ring(3700, GLASS, 0.2), 0.2))
def flip(): return decay(band(noise(0.06), 1400, 8000), 0.02)
def push(): return room(mix(1.2, (0, decay(sine(slide(80, 55, 0.6), 0.6), 0.5), 0.7), (0.05, creak(), 0.35), (0.6, creak(), 0.2)), 0.4, 0.15)
def swell(): return mix(1.6, (0, shape(band(noise(1.5), 180, 1400) * np.sin(np.pi * times(1.5) / 1.5) ** 2, 0.2, 0.4), 1.0))
def drawer(): return mix(0.7, (0, shape(band(noise(0.5), 150, 1500), 0.05, 0.1), 0.6), (0.48, ring(210, WOOD, 0.2), 0.9))
def pull(): return mix(0.3, (0, ring(2400, METAL, 0.12), 0.4), (0.09, decay(band(noise(0.05), 1200, 6000), 0.012), 0.9))
def pencil(): return mix(0.8, *[(i * 0.16, band(noise(0.12), 2500, 7000) * np.sin(np.pi * times(0.12) / 0.12), 0.7) for i in range(4)])
def right(): return room(mix(1.8, *[(i * 0.13, vibes(n, 0.3, 0.6), 0.6) for i, n in enumerate((72, 76, 79, 84))]), 0.6, 0.25)
def owl(): return room(mix(1.6, (0, shape(sine(slide(420, 390, 0.3), 0.3), 0.06, 0.12), 0.5), (0.5, shape(sine(slide(430, 370, 0.7) + 7 * np.sin(2 * np.pi * 7 * times(0.7)), 0.7), 0.08, 0.3), 0.7)), 1.0, 0.3)


ALL = {"page": (page, .75), "rustle": (rustle, .5), "slide": (slide_, .5), "crank": (crank, .5), "growl": (growl, .6), "cards": (cards, .7), "thorns": (thorns, .6), "whale": (whale, .7), "wheel": (wheel, .5), "bell": (bell, .6),
       "creak": (creak, .3), "curtain": (curtain, .5), "click": (click, .5), "stamp": (stamp, .7), "ink": (ink, .4), "block": (block, .6), "marble": (marble, .45), "flip": (flip, .4), "push": (push, .6), "swell": (swell, .3), "drawer": (drawer, .5),
       "pull": (pull, .5), "pencil": (pencil, .35), "right": (right, .5), "owl": (owl, .5)}
for name in sys.argv[1:] or ALL:
    make, peak = ALL[name]
    save("lib_children_" + name, make(), peak)
