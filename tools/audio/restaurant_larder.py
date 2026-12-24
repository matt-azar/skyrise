#!/usr/bin/env python3
"""Makes the sounds of the restaurant's cold larder, as art/sounds/*restaurant_larder_*.ogg.

  tools/audio/restaurant_larder.py            Make whatever is missing
  tools/audio/restaurant_larder.py NAME       Make these again
"""
import sys

from synth import *

STONE = [(1, 1, .05), (1.83, .7, .035), (3.1, .5, .02), (5.3, .3, .012)]


def grit(seconds, low, high, rate, spread=.6):
    """Many tiny knocks, as of something rough being dragged."""
    n = int(seconds * RATE)
    out = np.zeros(n)
    for _ in range(int(seconds * rate)):
        i = dice.integers(0, n)
        out[i] += dice.uniform(1 - spread, 1) * dice.choice([-1, 1])
    return band(out, low, high)


def restaurant_larder_shell():
    return mix(.4, (0, ring(1150, STONE, .2), .8), (.03, ring(1480, STONE, .2), .5), (.075, ring(980, STONE, .15), .3), (0, decay(band(noise(.1), 900, 6000), .03), .5))


def restaurant_larder_catch():
    return mix(.25, (0, ring(620, WOOD, .15), .8), (.012, ring(1900, STONE, .1), .5))


def restaurant_larder_creak():
    n = .34
    pulses = np.sign(sine(slide(46, 90, n), n)) * .5 + .5
    return mix(.45, (0, shape(band(noise(n) * pulses, 500, 3800), .02, .1), 1), (.3, ring(1250, STONE, .1), .4))


def restaurant_larder_slip():
    return mix(.4, (0, shape(band(noise(.14) + grit(.14, 900, 7000, 900) * 4, 1500, 8000), .004, .05), .8), (.13, ring(880, STONE, .15), .7))


def restaurant_larder_pop():
    suck = sine(slide(240, 760, .07), .07) * np.linspace(1, .1, int(.07 * RATE))
    return room(mix(.5, (0, ring(780, STONE, .2), 1), (0, decay(band(noise(.06), 700, 5000), .02), .9), (.02, suck, .5), (.1, decay(band(noise(.2), 400, 1800), .1), .15)), .3, .12)


def restaurant_larder_cut():
    n = .3
    return shape(band(noise(n), 700, 3200) * (.4 + .6 * np.abs(sine(38, n))) + sine(slide(210, 130, n), n) * .15, .03, .12)


def restaurant_larder_drip():
    return room(mix(.35, (0, sine(slide(900, 1700, .06), .06) * np.linspace(1, 0, int(.06 * RATE)), .8), (.1, sine(slide(700, 1500, .05), .05) * np.linspace(1, 0, int(.05 * RATE)), .4)), .5, .25)


def restaurant_larder_pearl():
    taps = [(t, ring(3300 * (1 + .02 * i), GLASS, .12), .9 * .6 ** i) for i, t in enumerate((0, .16, .27, .345, .395, .43, .455))]
    return room(mix(.8, *taps), .4, .15)


def restaurant_larder_squeeze():
    n = .3
    return shape(band(noise(n), 500, 2600) * (.5 + .5 * np.abs(sine(slide(20, 55, n), n))), .04, .12)


def restaurant_larder_ice():
    return room(mix(.7, *[(dice.uniform(0, .3), ring(dice.uniform(1500, 3800), GLASS, .1), dice.uniform(.2, .8)) for _ in range(16)], (0, decay(band(noise(.3), 1500, 9000), .12), .5), (0, ring(420, WOOD, .15), .5)), .4, .12)


def restaurant_larder_ping():
    return room(mix(1.6, (0, ring(1568, GLASS, 1.2), .6), (.09, ring(2349, GLASS, 1.0), .4), (.02, ring(784, [(1, 1, 1.1)], 1.4), .2)), 1.2, .3)


def restaurant_larder_steel():
    return mix(.5, (0, ring(1850, METAL, .4), .7), (0, decay(band(noise(.05), 2500, 9000), .015), .5))


def restaurant_larder_scoop():
    n = .42
    return mix(.6, (0, shape(band(noise(n), 300, 2000) * np.linspace(.4, 1, int(n * RATE)) + grit(n, 1200, 5000, 250) * 1.5, .05, .1), .8), (.4, ring(1320, METAL, .2), .25))


def restaurant_larder_salt():
    n = .8
    return shape(band(noise(n), 3500, 12000) * np.abs(np.sin(np.pi * times(n) / n)) + grit(n, 3000, 9000, 700) * 1.4, .08, .3)


def restaurant_larder_latch():
    return room(mix(.6, (0, ring(410, METAL, .25), .8), (0, decay(band(noise(.05), 600, 4500), .02), .8), (.13, ring(290, METAL, .3), 1), (.13, ring(170, WOOD, .15), .9)), .5, .15)


def restaurant_larder_thud():
    return room(mix(.6, (0, decay(sine(slide(95, 48, .25), .25), .18), 1), (0, decay(band(noise(.2), 80, 900), .08), .7), (.03, ring(330, METAL, .2), .2)), .5, .2)


def restaurant_larder_draft():
    n = 1.5
    return shape(band(noise(n), 180, 1100) + band(noise(n), 2500, 6000) * .12, .2, 1.0)


def restaurant_larder_slicer():
    n = 1.1
    spin = band(noise(n), 2500, 8000) * (.3 + .7 * np.sin(np.pi * times(n) / n) ** 2)
    ringing = sine(slide(1900, 2300, n), n) * np.sin(np.pi * times(n) / n) ** 2 * .12
    ticks = [(t, ring(520, METAL, .06), .35) for t in np.arange(.05, 1.05, .11)]
    return mix(1.4, (0, spin * .4 + ringing, 1), *ticks, (.5, shape(band(noise(.3), 600, 2500), .05, .1), .5))


def restaurant_larder_tap_glass():
    return mix(.35, (0, ring(2100, GLASS, .12), .7), (0, ring(700, WOOD, .06), .6), (.16, ring(2100, GLASS, .12), .6), (.16, ring(700, WOOD, .06), .5))


def restaurant_larder_hook():
    n = .9
    squeak = sine(slide(720, 560, .35) + 40 * np.sin(2 * np.pi * 21 * times(.35)), .35)
    return room(mix(n, (0, shape(squeak, .06, .12), .25), (.02, ring(640, METAL, .2), .3), (.45, shape(squeak[::-1].copy(), .06, .12), .15)), .5, .2)


def restaurant_larder_brush():
    strokes = [(t, shape(band(noise(.2), 1500, 7000), .06, .1), v) for t, v in ((0, .8), (.24, 1), (.5, .7))]
    return mix(.8, *strokes)


def restaurant_larder_eggs():
    return mix(.4, *[(dice.uniform(.02, .25), sine(slide(500, 1300, .015), .015) * np.linspace(1, 0, int(.015 * RATE)), dice.uniform(.2, .7)) for _ in range(14)])


def loop_restaurant_larder_scrape():
    return seamless(grit(3, 1200, 7000, 420) * 3 + band(noise(3), 1800, 5000) * .12, .5)


def loop_restaurant_larder_shave():
    body = band(noise(4), 2200, 9000) * (.45 + .35 * np.sin(2 * np.pi * 7.3 * times(4)) + .2 * np.sin(2 * np.pi * 11.9 * times(4)))
    return seamless(body * .6 + grit(4, 2500, 9000, 160) * 5 + sine(2650, 4) * .012, .6)


def loop_restaurant_larder_saw():
    stroke = np.abs(np.sin(2 * np.pi * 2.0 * times(4))) ** .6
    return seamless(band(noise(4) * (.6 + .4 * np.sign(sine(310, 4))), 900, 6500) * stroke, .5)


def loop_restaurant_larder_hiss():
    return seamless(band(noise(4), 3000, 11000) * (.7 + .3 * band(noise(4), None, 5)) + grit(4, 1000, 5000, 60) * 3, .8)


def loop_restaurant_larder_churn():
    n = 4.0
    wood = sum(np.concatenate([silence(k * .5), ring(p, WOOD, .3), silence(n)])[: int(n * RATE)] for k, p in enumerate((150, 190, 140, 205, 155, 185, 145, 200)))
    ice = grit(n, 900, 5000, 45) * 6 * (.5 + .5 * np.abs(sine(1.0, n)))
    return seamless(wood * .5 + ice * .5 + band(noise(n), 120, 700) * .35 * (.6 + .4 * sine(2.0, n)), .5)


if __name__ == "__main__":
    wanted = sys.argv[1:]
    for name, make in list(globals().items()):
        if "restaurant_larder_" in name and callable(make) and (name in wanted if wanted else not (OUT / f"{name}.ogg").exists()):
            save(name, make())
            print(name)
