#!/usr/bin/env python3
"""Makes the sounds of the hotel's kitchen, laundry and pantries, as art/sounds/hotel_*.ogg.

  tools/audio/hotel_kitchen.py            Make whatever is missing
  tools/audio/hotel_kitchen.py hotel_pan  Make these again
"""
import sys

from synth import *


def hotel_pan():
    return room(ring(392, [(1, 1, 1.6), (2.0, .35, .9), (2.74, .5, 1.0), (5.1, .3, .4), (7.9, .15, .15)], 1.8) + mix(1.8, (0, decay(band(noise(.04), 900, 5000), .015), .4)), .7, .15)


def hotel_cloche():
    return mix(.8, (0, ring(1050, METAL, .7), .7), (.03, ring(1630, GLASS, .5), .3), (.05, decay(band(noise(.06), 1500, 6000), .02), .3))


def hotel_china():
    return mix(.5, (0, ring(2350, GLASS, .3), .7), (.045, ring(3120, GLASS, .22), .5), (0, ring(900, WOOD, .1), .5), (.09, ring(2700, GLASS, .15), .2))


def hotel_stamp():
    return mix(.35, (0, decay(sine(slide(150, 60, .2), .2), .1), 1), (0, decay(band(noise(.1), 300, 2600), .035), .8), (.12, ring(520, WOOD, .1), .25))


def hotel_hatch():
    slideway = shape(band(noise(.42), 250, 2400) * (.6 + .4 * np.sign(sine(31, .42))), .05, .06)
    return mix(.7, (0, slideway, .4), (.4, ring(260, WOOD, .15), 1), (.41, decay(band(noise(.05), 300, 2000), .03), .6))


def hotel_chute():
    rush = band(noise(1.5), 150, 1100) * np.linspace(.2, 1, int(1.5 * RATE)) ** 2
    knocks = [(t, ring(p, METAL, .25), .25) for t, p in ((.25, 240), (.62, 210), (.95, 260))]
    return mix(1.9, (0, shape(rush, .1, .08), .8), *knocks, (1.5, decay(sine(slide(110, 45, .3), .3), .2), 1), (1.5, decay(band(noise(.3), 100, 900), .15), .9))


def hotel_toast():
    return mix(.7, (0, ring(640, METAL, .3), .7), (0, decay(band(noise(.06), 500, 4000), .02), .9), (.07, ring(980, METAL, .4), .4), (.02, sine(slide(300, 460, .12), .12) * np.linspace(1, 0, int(.12 * RATE)), .3))


def hotel_pour():
    n = 1.4
    gurgle = sum(sine(slide(p, p * 1.7, n) * (1 + .1 * np.sin(2 * np.pi * r * times(n))), n) * (.5 + .5 * np.sin(2 * np.pi * r * times(n))) for p, r in ((420, 9), (610, 13), (880, 17)))
    return shape(band(noise(n), 700, 5000) * .5 + gurgle * .16, .08, .25)


def hotel_press():
    hiss = band(noise(1.9), 2200, 11000) * np.concatenate([np.linspace(0, 1, int(.12 * RATE)), np.linspace(1, 0, int(1.9 * RATE) - int(.12 * RATE)) ** 1.6])
    return mix(2, (0, decay(sine(slide(120, 50, .3), .3), .15), .9), (0, ring(300, METAL, .3), .3), (.08, hiss, .8))


def hotel_gas_on():
    return mix(.6, (0, decay(band(noise(.04), 2000, 8000), .01), .7), (.09, decay(band(noise(.04), 2000, 8000), .01), .6), (.18, shape(band(noise(.4), 90, 700), .03, .3), 1))


def loop_hotel_gas():
    return seamless(band(noise(4), 200, 1500) + band(noise(4), 1800, 5200) * .25, .8)


def loop_hotel_simmer():
    x = band(noise(6), 120, 600) * .5
    for _ in range(90):
        p = dice.uniform(260, 620)
        blip = decay(sine(slide(p, p * 1.6, .07), .07), .05)
        i = int(dice.random() * (len(x) - len(blip)))
        x[i:i + len(blip)] += blip * dice.uniform(.1, .45)
    return seamless(x, .8)


def loop_hotel_kettle():
    t = times(4)
    x = sum(np.sin(2 * np.pi * f * t + d * np.sin(2 * np.pi * 7 * t)) * a for f, d, a in ((1980, .6, .7), (2310, .5, .5), (3960, .8, .15)))
    return x * .5 + seamless(band(noise(5), 1500, 7000), 1) * .5


def loop_hotel_dumbwaiter():
    t = times(4)
    x = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((55, 1), (110, .5), (165, .3))) * (.8 + .2 * np.sin(2 * np.pi * 1.5 * t))
    x = x * .5 + seamless(band(noise(5), 100, 900), 1) * .6
    for i in range(8):
        tick = ring(190 + 25 * (i % 2), WOOD, .15)
        j = int((i * .5 + .1) * RATE)
        x[j:j + len(tick)] += tick * .5
    return x


def loop_hotel_washer():
    t = times(4.5)
    slosh = seamless(band(noise(5.5), 150, 1600), 1) * (.35 + .65 * np.maximum(0, np.sin(2 * np.pi * t * 6 / 4.5)) ** 2)
    return slosh + sum(np.sin(2 * np.pi * f * t) * a for f, a in ((60, .35), (120, .2)))


if __name__ == "__main__":
    names = sys.argv[1:] or [n for n, f in list(globals().items()) if n.startswith(("hotel_", "loop_hotel_")) and callable(f)]
    for name in names:
        if sys.argv[1:] or not (OUT / f"{name}.ogg").exists():
            save(name, globals()[name](), quality=1)
            print(name)
