#!/usr/bin/env python3
"""Makes the sounds of the Lanthorn Library's circulation desk: tools/audio/lib_desk.py"""
import numpy as np
from synth import RATE, band, decay, dice, mix, noise, ring, room, save, shape, silence, sine, slide, times


def knock(pitch, seconds=0.12, bright=1800): # Wood on wood
    return decay(band(noise(seconds), pitch * 0.7, bright), seconds * 0.4) * 0.6 + decay(sine(slide(pitch * 1.5, pitch, seconds, 0.5), seconds), seconds * 0.55)


def tick(low, high, seconds=0.02): return decay(band(noise(seconds), low, high), seconds * 0.5, 0.0004)
def hiss(low, high, seconds, attack=0.05, release=0.1): return shape(band(noise(seconds), low, high), attack, release)
def bell(pitch, seconds, partials=((1, 1, 1.0), (2.0, .5, .8), (2.76, .5, .55), (5.4, .3, .25), (8.9, .15, .1))): return ring(pitch, [(r, l, f * seconds) for r, l, f in partials], seconds)


def put(name, length, *parts, peak=0.7, wet=0.18, hall=0.7): save(f"lib_desk_{name}", room(mix(length, *parts), hall, wet, 3500), peak)


def main():
    # The date stamp: rubber on card on oak, and the drawer under it answering
    put("stamp", .5, (0, tick(1200, 7000, .02), .5), (.004, knock(92, .2, 900), 1), (.012, decay(band(noise(.12), 60, 400), .08), .9), (.09, tick(1500, 5000, .02), .12), (.13, knock(210, .06), .08), peak=.9)
    put("roller", .12, (0, tick(2200, 8000, .012), .8), (.012, ring(3100, [(1, .4, .03), (1.7, .2, .02)], .05), .4), (.03, tick(1200, 4000, .014), .5), peak=.4)
    put("pen", .22, *[(.02 * i + dice.uniform(0, .008), hiss(2500, 9000, .03, .006, .015), .3 + .5 * dice.random()) for i in range(7)], peak=.3)
    put("dip", .5, (0, ring(2300, [(1, .5, .12), (2.3, .3, .06)], .3), .5), (.05, decay(sine(slide(500, 1100, .06), .06), .05), .5), (.16, ring(2500, [(1, .4, .1)], .2), .35), peak=.35)
    put("rock", .8, *[(i * .2, hiss(500, 2600, .18, .05, .09), .6) for i in range(4)], *[(i * .2 + .1, knock(150, .06), .15) for i in range(4)], peak=.35)
    # Paper and cards
    put("card", .2, (0, hiss(1500, 7000, .06, .01, .04), .7), (.045, tick(900, 5000, .03), .8), (.06, decay(sine(320, .05), .03), .25), peak=.4)
    put("leaf", .7, (0, hiss(900, 5000, .42, .16, .2) * (1 + .5 * np.sin(2 * np.pi * 17 * times(.42))), .7), (.38, hiss(300, 2500, .14, .01, .1), .8), peak=.45)
    # Books
    put("book_down", .35, (0, knock(120, .16, 700), 1), (.01, decay(band(noise(.1), 200, 1600), .06), .5), (.06, hiss(800, 3500, .08, .01, .06), .15), peak=.6)
    put("book_up", .35, (0, hiss(600, 3500, .16, .06, .08), .7), (.12, knock(180, .07, 900), .25), peak=.4)
    # The brass slot
    put("flap", .9, (0, hiss(700, 2500, .1, .05, .04), .25), (.02, ring(640, [(1, .5, .25), (2.3, .5, .2), (3.9, .4, .15), (6.1, .25, .08)], .5), .4), (.42, ring(610, [(1, .8, .4), (2.31, .6, .3), (3.87, .5, .2), (6.3, .3, .1)], .5), 1), (.42, knock(240, .07), .5), (.52, ring(620, [(1, .4, .2), (2.3, .3, .15)], .3), .4), peak=.65)
    slide_down = hiss(300, 1800, .8, .1, .2) * np.linspace(1, .35, int(.8 * RATE))
    put("slide", 1.7, (0, slide_down, .5), (.28, knock(210, .06), .2), (.55, knock(190, .06), .15), (.92, knock(82, .2, 500), .8), (.97, hiss(300, 1500, .1, .01, .08), .2), peak=.6, wet=.35, hall=1.0)
    # The card catalog
    run = hiss(180, 1400, .26, .06, .05) * (1 + .4 * np.sin(2 * np.pi * 38 * times(.26)))
    put("drawer_open", .5, (0, tick(1500, 5000, .02), .4), (.01, run, .6), (.24, knock(160, .08, 900), .5), (.26, ring(2100, [(1, .2, .05)], .1), .15), peak=.5)
    put("drawer_shut", .5, (0, run[::-1], .5), (.22, knock(125, .13, 800), 1), (.225, tick(1500, 6000, .02), .3), (.24, ring(1900, [(1, .3, .07)], .12), .15), peak=.6)
    # Bells: the desk's, and the lift's, which is larger and further off
    put("bell", 2.6, (0, bell(2350, 2.4), .8), (0, tick(3000, 9000, .008), .6), peak=.6, wet=.25, hall=1.6)
    put("lift_bell", 2.4, *[(t, bell(1180, 1.6), l) for t, l in ((0, .9), (.13, .7), (.26, .8), (.39, .6), (.52, .7), (.65, .4))], *[(i * .13, tick(2000, 8000, .008), .5) for i in range(6)], peak=.65, wet=.3, hall=1.6)
    # The lift
    creak = band(noise(2.2), 90, 700) * (.55 + .45 * np.sin(2 * np.pi * 5.5 * times(2.2)) ** 2)
    squeal = sine(520 + 60 * np.sin(2 * np.pi * 2.7 * times(2.2)), 2.2) * np.abs(np.sin(2 * np.pi * 2.75 * times(2.2))) ** 6
    put("rope", 2.7, (0, shape(creak, .12, .3), 1), (0, shape(squeal, .2, .4), .06), *[(.18 * i + .1, knock(110, .06, 500), .22) for i in range(11)], (2.15, knock(70, .22, 400), 1.2), (2.17, ring(420, [(1, .4, .2), (2.7, .3, .1)], .3), .25), peak=.65)
    put("lift_door", .6, (0, tick(1800, 6000, .02), .5), (.02, hiss(900, 3000, .22, .08, .08), .15), (.26, ring(880, [(1, .5, .18), (2.4, .4, .12), (4.1, .25, .07)], .3), .8), (.26, knock(230, .06), .5), peak=.5)
    # Somebody in the stacks: shoes on glass and iron, some way off, and a tune without words
    steps = [(.05 + i * .56 + dice.uniform(-.03, .03), mix(.4, (0, knock(140, .1, 700), .8), (.01, ring(330, [(1, .5, .16), (2.6, .4, .1), (4.4, .2, .05)], .3), .5)), .5 + .3 * np.sin(i / 7 * np.pi)) for i in range(8)]
    put("steps", 5.2, *steps, peak=.5, wet=.55, hall=1.8)
    tune, at = [], .1
    for note, beats in ((67, 1), (71, 1), (74, 1.5), (72, .5), (71, 1), (69, 1), (67, 2)):
        long = beats * .42; f = 440 * 2 ** ((note - 69) / 12) / 2; t = times(long)
        voice = sum(np.sin(2 * np.pi * f * k * t + .35 * k * np.sin(2 * np.pi * 5.1 * t) * np.minimum(t / .3, 1) * .2) * w for k, w in ((1, 1), (2, .28), (3, .07)))
        tune.append((at, shape(voice + band(noise(long), 300, 900) * .03, .07, .1), .6)); at += long * .97
    put("hum", at + .8, *tune, peak=.4, wet=.5, hall=1.8)
    # The till
    put("crank", .75, *[(.045 * i, tick(900, 4500, .02), .35 + .02 * i) for i in range(12)], (.08, hiss(300, 1200, .4, .1, .1), .15), (.55, knock(150, .1, 900), .8), (.56, ring(1250, [(1, .4, .1), (2.2, .3, .06)], .2), .3), peak=.5)
    put("till", 1.8, (0, knock(130, .1, 900), .6), (.01, bell(1760, 1.5), .7), (.03, run, .4), (.25, knock(110, .12, 700), .7), *[(.27 + .02 * i, ring(3800 + 330 * i, [(1, .3, .09), (1.6, .2, .05)], .15), .22) for i in range(4)], peak=.6)
    put("coin", .8, *[(t, ring(4100 * k, [(1, .6, .22), (1.52, .4, .15), (2.4, .3, .08)], .4), l) for t, k, l in ((0, 1, .9), (.09, 1.02, .5), (.15, .99, .35), (.19, 1.01, .25), (.215, 1, .15))], (0, knock(300, .04), .3), peak=.45)
    # Lost property
    put("cupboard", .9, (0, tick(1200, 5000, .02), .5), (.05, shape(sine(slide(240, 330, .45), .45) * np.abs(np.sin(2 * np.pi * 21 * times(.45))) ** 3, .1, .15), .16), (.05, hiss(200, 900, .45, .1, .2), .12), (.5, knock(130, .1, 700), .4), peak=.4)
    put("cloth", .4, (0, hiss(400, 2600, .28, .09, .14), 1), peak=.35)
    put("umbrella", .7, (0, tick(1500, 6000, .02), .6), (.02, hiss(200, 2200, .16, .02, .1), 1), (.15, decay(band(noise(.15), 80, 500), .09), 1.2), (.17, ring(1400, [(1, .3, .08)], .15), .2), peak=.6)
    put("teeth", .6, *[(i * .058, mix(.05, (0, tick(1800, 6500, .012), 1), (0, decay(sine(1150, .03), .012), .6)), .9 - .06 * i) for i in range(8)], peak=.5, wet=.1)
    spin = np.zeros(int(2.4 * RATE)); at, gap = 0.0, .012
    while at < 2.3:
        c = tick(1500, 6000, .008) * (1 - at / 2.5); i = int(at * RATE); spin[i:i + len(c)] += c[:len(spin) - i]; at += gap; gap *= 1.022
    put("skate", 2.6, (0, spin, .6), (0, shape(band(noise(2.4), 300, 1500) * np.linspace(1, .05, int(2.4 * RATE)), .1, .3), .25), peak=.4)


if __name__ == "__main__":
    main()
