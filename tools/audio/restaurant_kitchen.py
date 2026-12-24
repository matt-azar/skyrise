#!/usr/bin/env python3
"""Makes the sounds of the restaurant's kitchen, as art/sounds/*restaurant_kitchen_*.ogg.

  tools/audio/restaurant_kitchen.py              Make whatever is missing
  tools/audio/restaurant_kitchen.py whisk scrub  Make these again
"""
import sys

from synth import *


def restaurant_kitchen_whisk():
    wires = band(noise(.32), 1800, 7500) * np.sin(np.linspace(0, np.pi, int(.32 * RATE))) ** 2
    return mix(.45, (0, wires, .5), (.04, ring(1650, METAL, .2), .12), (.17, ring(1490, METAL, .2), .1), (0, shape(band(noise(.35), 200, 700), .08, .2), .5))


def restaurant_kitchen_flick():
    rush = band(noise(.3), 300, 2200) * np.sin(np.linspace(0, np.pi, int(.3 * RATE))) ** 3
    slap = decay(sine(slide(190, 80, .15), .15), .06) + decay(band(noise(.15), 500, 4000), .04) * .7
    spit = decay(band(noise(.7), 2500, 9000), .45) * .6
    return mix(1.3, (0, rush, .5), (.42, slap, 1), (.44, spit, .7))


def restaurant_kitchen_baste():
    x = decay(band(noise(.8), 2200, 9000), .5, .04)
    for _ in range(26):
        i = int(dice.random() * .5 * RATE)
        pop = decay(band(noise(.02), 1500, 7000), .006)
        x[i:i + len(pop)] += pop * dice.uniform(.3, 1)
    return x


def restaurant_kitchen_knife():
    return mix(.28, (0, ring(230, WOOD, .15), 1), (0, decay(band(noise(.05), 1200, 6000), .012), .7), (.004, ring(2900, METAL, .12), .05))


def restaurant_kitchen_sharp():
    t = times(1.1)
    return mix(1.4, (0, shape(band(noise(.22), 3000, 9000), .02, .12), .4), (.1, sum(np.sin(2 * np.pi * f * t) * np.exp(-t * d) * a for f, d, a in ((3150, 3.5, .5), (4870, 5, .3), (7320, 8, .2))), .5))


def restaurant_kitchen_scrub():
    n = int(.26 * RATE)
    return band(noise(.26), 900, 5200) * np.sin(np.linspace(0, np.pi, n)) ** 1.5 * (.6 + .4 * np.sign(sine(58, .26)))


def restaurant_kitchen_squeak():
    n = .22
    return shape(sine(slide(1150, 1750, n) * (1 + .015 * sine(47, n)), n) * .6 + band(noise(n), 1500, 5000) * .15, .02, .06)


def restaurant_kitchen_pestle():
    return mix(.4, (0, ring(410, WOOD, .15), .8), (0, ring(1180, GLASS, .15), .15), (.05, shape(band(noise(.28), 300, 2200), .03, .15), .6))


def restaurant_kitchen_rub():
    return band(noise(.2), 500, 2600) * np.sin(np.linspace(0, np.pi, int(.2 * RATE))) ** 2


def restaurant_kitchen_swing():
    creak = shape(band(np.sign(sine(slide(75, 120, .5), .5)), 500, 1900), .1, .2) * .12
    air = band(noise(.9), 80, 600) * np.sin(np.linspace(0, np.pi, int(.9 * RATE))) ** 2
    return mix(1.1, (0, air, .9), (.05, creak, 1), (.02, ring(120, WOOD, .2), .5))


def restaurant_kitchen_ticket():
    return mix(.6, (0, shape(band(noise(.24), 1500, 7000), .02, .1), .4), (.22, ring(1900, METAL, .2), .3), (.25, decay(band(noise(.04), 1000, 5000), .01), .5))


def restaurant_kitchen_spring_bell():
    out = silence(1.8)
    for i in range(7):
        b_ = ring(1420 + 14 * (i % 2), BELL, 1.0) * .8 ** i
        j = int((i * .13 + .01 * (i % 2)) * RATE)
        out[j:j + len(b_)] += b_[:len(out) - j]
    return room(out, .5, .15)


def loop_restaurant_kitchen_butter():
    x = band(noise(5), 1800, 8000) * .3
    for _ in range(420):
        pop = decay(band(noise(.03), 900, 5200), dice.uniform(.004, .015))
        i = int(dice.random() * (len(x) - len(pop)))
        x[i:i + len(pop)] += pop * dice.uniform(.1, .8)
    return seamless(x, .8)


def loop_restaurant_kitchen_hearth():
    """The range by itself: gas, iron and a pot somewhere in the middle of a thought."""
    x = band(noise(9), 90, 420) * .8 + band(noise(9), 900, 2600) * .08
    for _ in range(40):
        p = dice.uniform(220, 430)
        blip = decay(sine(slide(p, p * 1.5, .09), .09), .06)
        i = int(dice.random() * (len(x) - len(blip)))
        x[i:i + len(blip)] += blip * dice.uniform(.1, .4)
    return seamless(x, 1)


if __name__ == "__main__":
    makers = {name: maker for name, maker in globals().items() if "restaurant_kitchen_" in name and callable(maker)}
    for name, maker in makers.items():
        if any(word in name for word in sys.argv[1:]) or not (sys.argv[1:] or (OUT / f"{name}.ogg").exists()):
            save(name, maker())
            print(name)
