#!/usr/bin/env python3
"""Makes the sounds of the restaurant's pastry kitchen, as art/sounds/*restaurant_pastry_*.ogg.

  tools/audio/restaurant_pastry.py                           Make whatever is missing
  tools/audio/restaurant_pastry.py restaurant_pastry_tink    Make these again
"""
import sys

from synth import *


def loop_restaurant_pastry_whisk():
    """Wires round a copper bowl, about three times a second."""
    x = band(noise(5), 400, 1500) * .12
    for i in range(30):
        at = i / 6 + dice.uniform(-.01, .01)
        hit = ring(dice.uniform(1500, 1900), METAL, .16) * .3 + shape(band(noise(.16), 900, 4200), .05, .08)
        j = int(max(at, 0) * RATE)
        n = min(len(hit), len(x) - j)
        x[j:j + n] += hit[:n] * dice.uniform(.35, .6)
    return seamless(x, 1)


def restaurant_pastry_sigh():
    return shape(band(noise(.9), 500, 2600) * np.linspace(1, .1, int(.9 * RATE)) ** 1.5, .12, .3) + shape(sine(slide(420, 210, .9), .9), .15, .4) * .06


def restaurant_pastry_fold():
    """Something thick turned over."""
    n = .42
    wet = band(noise(n), 200, 1300) * np.sin(np.linspace(0, np.pi, int(n * RATE))) ** 1.5
    return mix(.5, (0, wet, 1), *[(dice.uniform(.05, .33), decay(sine(slide(p, p * 1.7, .05), .05), .03), .16) for p in dice.uniform(240, 560, 6)])


def restaurant_pastry_rim():
    return mix(.3, (0, shape(band(noise(.2), 1800, 5200), .05, .1), .3), (.02, shape(sine(slide(1250, 1330, .22), .22), .07, .1), .25))


def restaurant_pastry_door():
    """A heavy iron door on a spring."""
    creak = shape(sine(slide(310, 190, .3), .3) * (.5 + .5 * np.sign(sine(46, .3))), .05, .1)
    return mix(1.0, (0, band(creak, 200, 1800), .25), (.28, ring(150, METAL, .5), .8), (.28, decay(sine(slide(120, 55, .25), .25), .15), 1), (.31, ring(410, METAL, .3), .3))


def loop_restaurant_pastry_oven():
    """Fire behind iron, and now and then a tick of hot metal."""
    x = band(noise(7), 60, 320) + band(noise(7), 300, 900) * .15
    for _ in range(9):
        i = int(dice.random() * 6.6 * RATE)
        t = ring(dice.uniform(900, 2100), METAL, .12) * .1
        x[i:i + len(t)] += t
    return seamless(x, 1)


def restaurant_pastry_pull():
    n = .5
    return shape(band(noise(n), 500, 2400) * (.6 + .4 * sine(38, n)), .12, .2) * .6 + shape(sine(slide(190, 330, n), n), .1, .2) * .3


def restaurant_pastry_creak():
    n = .8
    ticks = silence(n)
    for t in np.cumsum(dice.uniform(.012, .05, 24)):
        c = decay(band(noise(.02), 1500, 7000), .008) * dice.uniform(.3, 1)
        i = int(t * RATE)
        if i + len(c) < len(ticks):
            ticks[i:i + len(c)] += c
    return ticks + shape(sine(slide(520, 700, n), n), .2, .3) * .08


def restaurant_pastry_glint():
    return room(mix(1.2, *[(i * .07, ring(p, GLASS, .7), .5) for i, p in enumerate((1568, 1976, 2349, 3136))]), .9, .25)


def restaurant_pastry_tink():
    """Thin sugar breaking."""
    return mix(.7, (0, decay(band(noise(.05), 3000, 12000), .012), 1), *[(dice.uniform(0, .22), ring(dice.uniform(2600, 5200), GLASS, .25), dice.uniform(.15, .5)) for _ in range(9)])


def restaurant_pastry_set():
    return mix(.2, (0, decay(sine(slide(260, 130, .1), .1), .05), .8), (0, decay(band(noise(.05), 1200, 5000), .012), .5))


def loop_restaurant_pastry_threads():
    """Sugar threads: hardly anything."""
    x = band(noise(5), 5000, 11000) * (.5 + .5 * np.sin(2 * np.pi * 1.4 * times(5))) * .4
    for _ in range(26):
        i = int(dice.random() * 4.6 * RATE)
        t = ring(dice.uniform(3800, 6400), GLASS, .3) * .12
        x[i:i + len(t)] += t
    return seamless(x, 1)


def loop_restaurant_pastry_scrape():
    """Steel over marble, there and back."""
    t = times(5)
    sweep = np.abs(np.sin(2 * np.pi * .75 * t)) ** .7
    return seamless(band(noise(5), 1400, 5200) * sweep + band(noise(5), 300, 900) * sweep * .5, 1)


def restaurant_pastry_drop():
    return mix(.22, (0, decay(sine(slide(330, 760, .08), .08), .05), .8), (0, decay(band(noise(.06), 400, 1600), .03), .4))


def restaurant_pastry_knock():
    return mix(.5, (0, ring(430, METAL, .25), .6), (0, decay(sine(slide(170, 80, .15), .15), .07), 1), (0, decay(band(noise(.05), 700, 4500), .015), .7))


def restaurant_pastry_sift():
    x = silence(1.1)
    for i in range(7):
        s_ = shape(band(noise(.12), 2200, 8000), .03, .06)
        j = int(i * .14 * RATE)
        x[j:j + len(s_)] += s_ * (.7 + .3 * (i % 2))
    return x


def restaurant_pastry_pipe():
    n = 1.1
    return shape(band(noise(n), 350, 1500) * (.5 + .5 * sine(7, n) ** 2), .1, .25)


def restaurant_pastry_bird():
    """A bellows and a slide whistle, about as big as a thimble."""
    song = [(0, 2900, 3500, .16), (.2, 3500, 2900, .14), (.38, 2700, 3900, .3), (.85, 3700, 3700, .08), (.97, 3700, 3700, .08), (1.09, 3700, 4100, .22), (1.6, 4200, 2600, .5), (2.4, 2900, 3500, .16), (2.6, 3500, 2900, .14),
            (2.8, 3100, 4300, .34), (3.4, 4000, 4000, .07), (3.5, 3600, 3600, .07), (3.6, 4000, 4000, .07), (3.7, 3600, 3600, .07), (3.8, 4000, 4000, .07), (3.9, 3600, 2700, .4), (4.7, 2700, 3900, .5), (5.4, 3900, 3300, .5)]
    placed = []
    for at, a, c, n in song:
        glide = slide(a, c, n) * (1 + .018 * np.sin(2 * np.pi * 27 * times(n)))
        placed.append((at, shape(sine(glide, n) + sine(glide * 2, n) * .12, .012, min(.05, n / 2)), .6))
        placed.append((at, shape(band(noise(n), 3000, 9000), .01, .03), .035))
    whir = band(noise(6.2), 700, 2200) * (.5 + .5 * np.sign(sine(23, 6.2))) * .025
    return room(mix(6.3, (0, shape(whir, .1, .3), 1), *placed), .6, .18)


if __name__ == "__main__":
    made = {k: v for k, v in list(globals().items()) if "restaurant_pastry_" in k}
    for name, make in made.items():
        if name in sys.argv[1:] or (len(sys.argv) == 1 and not (OUT / f"{name}.ogg").exists()):
            save(name, make())
            print(name)
