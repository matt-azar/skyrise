#!/usr/bin/env python3
"""Makes the sounds of the Comet Diner's grill and kitchen. Name some to make only those again."""
import sys

from synth import *


def _tick(low=900, high=6000, fade=0.012):
    return decay(band(noise(0.07), low, high), fade, 0.0005)


def _grains(seconds, count, low, high, fade=0.006, ease=1.0):
    return mix(seconds, *[(seconds * 0.94 * dice.uniform(0, 1) ** ease, _tick(low, high, fade * dice.uniform(0.5, 1.8)), dice.uniform(0.15, 1) ** 2) for _ in range(count)])


def _fry(seconds, thick=1.0):
    """Fat: a bright hiss that never holds still, with spits in it."""
    x = band(noise(seconds), 2600, 12000) * (0.55 + 0.45 * np.clip(band(noise(seconds), high=9) * 40, -1, 1)) * 0.35
    return x + _grains(seconds, int(150 * seconds * thick), 1500, 9000, 0.004) * 0.55 + band(noise(seconds), 300, 1200) * 0.08


# The steel

def loop_diner_grill_sizzle():
    return seamless(_fry(8), 1)


def diner_grill_lay():
    n = 1.5
    fall = np.exp(-times(n) * 2.6)
    return mix(n, (0, decay(band(noise(.06), 200, 1500), .03), .9), (0.01, _fry(n - .02, 2.2) * fall[: int((n - .02) * RATE)], 1.5))


def diner_grill_flip():
    whoosh = shape(band(noise(.34), 500, 2600) * np.sin(np.pi * np.linspace(0, 1, int(.34 * RATE))) ** 2, .02, .05)
    return mix(.75, (0, band(noise(.09), 1800, 7000) * np.linspace(1, 0, int(.09 * RATE)), .5), (.02, ring(1900, METAL, .2), .22), (.08, whoosh, .7), (.44, decay(band(noise(.1), 160, 1800), .04), 1))


def diner_grill_press():
    n = 1.3
    swell = np.minimum(times(n) / .12, 1) * np.exp(-np.maximum(times(n) - .3, 0) * 2.8)
    return mix(n, (0, _fry(n, 3) * swell, 1.5), (0, ring(420, METAL, .12), .2), (0, decay(band(noise(.2), 90, 500), .1), .5))


def diner_grill_scrape():
    n = .42
    grain = band(noise(n), 1400, 6500) * (.6 + .4 * np.sign(sine(slide(170, 120, n), n)))
    return shape(grain * .7 + sine(slide(2900, 2300, n), n) * .05 + band(noise(n), 300, 900) * .3, .03, .12)


def diner_grill_lift():
    return mix(.4, (0, band(noise(.12), 1800, 7000) * np.linspace(.3, 1, int(.12 * RATE)), .6), (.11, ring(1650, METAL, .25), .3), (.12, _tick(800, 5000), .5))


def diner_grill_plop():
    return mix(.25, (0, decay(sine(slide(210, 90, .12), .12), .06), .9), (0, decay(band(noise(.09), 300, 2600), .03), .7))


def diner_grill_squirt():
    n = .5
    t = times(n)
    flutter = .55 + .45 * np.sign(np.sin(2 * np.pi * np.cumsum(slide(38, 21, n)) / RATE))
    return shape(band(noise(n), 350, 2400) * flutter * (1 - t / n * .4) + band(noise(n), 90, 300) * flutter * .6, .02, .08)


# The fryer

def loop_diner_grill_fryer():
    x = band(noise(8), 900, 8000) * .4 + band(noise(8), 150, 700) * .45
    for _ in range(420):
        p = dice.uniform(240, 900)
        blip = decay(sine(slide(p, p * 1.9, .045), .045), .035)
        i = int(dice.random() * (len(x) - len(blip)))
        x[i:i + len(blip)] += blip * dice.uniform(.08, .4)
    return seamless(x, 1)


def diner_grill_dip():
    n = 2.0
    roar = band(noise(n), 700, 9000) * np.minimum(times(n) / .15, 1) * np.exp(-np.maximum(times(n) - .5, 0) * 1.5)
    return mix(n, (0, ring(1300, METAL, .3), .25), (.08, roar, .9), (.1, _grains(1.7, 160, 700, 6000, .008, .8), .7), (.08, decay(sine(slide(160, 70, .2), .2), .12), .5))


def diner_grill_basket_up():
    return mix(.9, (0, band(noise(.4), 900, 6000) * np.linspace(.7, 0, int(.4 * RATE)), .5), (.22, ring(1180, METAL, .3), .6), (.27, ring(1500, METAL, .25), .4), *[(.35 + i * .09, decay(sine(slide(700 + 90 * i, 1200, .03), .03), .02), .25) for i in range(5)])


def diner_grill_shake():
    beats = []
    for i in range(6):
        t = i * .12
        beats += [(t, ring(1250 + 60 * (i % 2), METAL, .14), .35), (t, _tick(500, 4500, .02), .8), (t + .03, _grains(.09, 12, 700, 4500, .006), .8)]
    return mix(.95, *beats)


def diner_grill_tip():
    return mix(.8, (0, _grains(.5, 70, 350, 3200, .012, .7), 1), (.05, ring(900, METAL, .3), .3), (.4, ring(1100, METAL, .25), .3))


def diner_grill_salt():
    return mix(.6, *[(.02 + i * .16, shape(band(noise(.09), 5000, 13000), .015, .05), 1) for i in range(3)], (.0, ring(2600, GLASS, .08), .15))


# Toast, china and paper

def diner_grill_toast_down():
    return mix(.4, (0, band(noise(.12), 500, 3500) * np.linspace(.3, 1, int(.12 * RATE)), .4), (.12, ring(620, METAL, .2), .7), (.12, _tick(400, 4000, .02), 1))


def diner_grill_toast_pop():
    return mix(.8, (0, _tick(500, 5000, .02), 1), (0, ring(740, METAL, .35), .6), (.01, sine(slide(260, 520, .16), .16) * np.linspace(1, 0, int(.16 * RATE)), .35), (.09, ring(1080, METAL, .4), .35), (.2, decay(band(noise(.06), 300, 1800), .02), .5))


def diner_grill_china():
    return mix(.5, (0, ring(2150, GLASS, .3), .55), (.05, ring(2850, GLASS, .2), .4), (0, ring(700, WOOD, .1), .8))


def diner_grill_bell():
    return room(ring(2093, [(1, 1, 1.5), (2.01, .4, .8), (2.76, .45, .9), (5.4, .2, .3), (8.9, .08, .1)], 1.9) + mix(1.9, (0, _tick(2000, 8000, .006), .5)), .5, .12)


def diner_grill_wheel():
    return mix(.3, (0, ring(1400, METAL, .12), .5), (0, _tick(900, 5200, .008), 1), (.05, _tick(1200, 6000, .006), .4))


def diner_grill_ticket():
    return mix(.4, (0, shape(band(noise(.2), 1500, 8000) * (.5 + .5 * band(noise(.2), high=60) * 12), .02, .08), .7), (.19, ring(1700, METAL, .1), .4), (.19, _tick(1000, 6000), .7))


def diner_grill_pencil():
    n = .5
    return shape(band(noise(n), 1800, 6500) * np.maximum(np.sin(2 * np.pi * 5.5 * times(n)), 0) ** .5, .01, .08)


def diner_grill_paper():
    return shape(_grains(.5, 45, 1200, 9000, .009), .01, .1)


def diner_grill_cloth():
    n = .55
    return shape(band(noise(n), 250, 2600) * (.4 + .6 * np.abs(np.sin(2 * np.pi * 3.1 * times(n)))), .06, .2)


# The kitchen

def diner_grill_chop():
    return mix(.28, (0, ring(310, WOOD, .14), 1), (0, _tick(1500, 8000, .01), .7), (0, band(noise(.03), 600, 3000), .3), (0, decay(sine(slide(170, 90, .08), .08), .05), .7))


def diner_grill_chipper():
    n = .55
    crunch = _grains(.3, 60, 500, 3600, .012, .6)
    return mix(1.0, (0, band(noise(.2), 200, 900) * np.linspace(.2, 1, int(.2 * RATE)), .4), (.12, crunch, 1), (.3, ring(250, METAL, .3), .6), (.31, decay(sine(slide(120, 60, .15), .15), .1), .8), (.5, _grains(.35, 14, 200, 1400, .02), .7))


def diner_grill_milk():
    n = 1.5
    t = times(n)
    fill = slide(420, 980, n)
    gurgle = sum(np.sin(2 * np.pi * np.cumsum(fill * k) / RATE + 2 * np.sin(2 * np.pi * r * t)) * (.5 + .5 * np.sin(2 * np.pi * r * t)) for k, r in ((1, 11), (1.4, 17)))
    return shape(band(noise(n), 600, 4500) * .5 + gurgle * .13, .06, .15)


def diner_grill_gulp():
    return mix(.65, *[(i * .27, decay(sine(slide(240, 130, .11), .11), .08), .8) for i in range(2)], *[(i * .27, band(noise(.07), 500, 2200) * np.linspace(1, 0, int(.07 * RATE)), .3) for i in range(2)])


def loop_diner_grill_mixer():
    t = times(6)
    motor = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((58, .6), (116, .5), (174, .3), (348, .15), (522, .12)))
    slap = sum(0 for _ in ())
    x = motor * (.85 + .15 * np.sin(2 * np.pi * 2 * t)) * .4 + seamless(band(noise(7), 250, 1800), 1) * (.12 + .5 * np.maximum(np.sin(2 * np.pi * 2 * t), 0) ** 6) + slap
    return x


def loop_diner_grill_washer():
    t = times(6)
    spray = seamless(band(noise(7), 500, 7000), 1) * (.6 + .4 * np.sin(2 * np.pi * 1.5 * t) ** 2)
    knocks = np.zeros(len(t))
    for i in range(18):
        k = ring(dice.uniform(1500, 2600), GLASS, .1)
        j = int((i / 18 + .01) * 6 * RATE)
        knocks[j:j + len(k)] += k[: len(knocks) - j] * dice.uniform(.05, .2)
    return spray * .6 + knocks + np.sin(2 * np.pi * 60 * t) * .15


def diner_grill_rack():
    n = .75
    roll = band(noise(n), 300, 2500) * (.5 + .5 * np.sign(sine(26, n))) * .5
    return mix(1.2, (0, ring(500, METAL, .3), .5), (.2, shape(roll, .05, .1), .8), (.95, ring(380, METAL, .25), .8), (.95, _tick(300, 2500, .03), .9))


def diner_grill_punch():
    return mix(.6, (0, _tick(700, 5000, .01), .5), (.06, decay(sine(slide(150, 55, .15), .15), .09), 1), (.06, _tick(300, 3500, .035), 1), (.06, ring(430, METAL, .25), .5), (.2, ring(2400, GLASS, .35), .35))


def diner_grill_switch():
    return mix(.12, (0, _tick(1200, 7000, .006), 1), (.02, ring(900, WOOD, .06), .6))


def diner_grill_tin():
    return mix(.3, (0, ring(780, METAL, .15), .6), (0, ring(260, WOOD, .1), .9), (.03, _tick(600, 4000), .5))


def diner_grill_wring():
    n = 1.1
    drips = [(.4 + i * .055, decay(sine(slide(q, q * 1.7, .04), .04), .03), .3) for i, q in enumerate(dice.uniform(500, 1300, 12))]
    return mix(n, (0, shape(band(noise(.5), 200, 1200) * (.6 + .4 * sine(slide(30, 60, .5), .5)), .05, .1), .6), (.3, shape(band(noise(.6), 700, 5000), .05, .4), .5), *drips)


def diner_grill_drip():
    return mix(.7, *[(i * .11, decay(sine(slide(q, q * 1.8, .05), .05), .035), .6 - i * .08) for i, q in enumerate((760, 980, 690, 1150, 840))])


def diner_grill_mop():
    n = .8
    return shape(band(noise(n), 180, 1700) * np.abs(np.sin(np.pi * 2 * np.linspace(0, 1, int(n * RATE)))) ** .8 + band(noise(n), 2500, 6000) * .12, .04, .15)


def diner_grill_rattle():
    return mix(.8, *[(t, ring(190, WOOD, .12), .9) for t in (0, .13, .24, .46)], *[(t + .01, ring(980, METAL, .08), .3) for t in (0, .13, .24, .46)], (0, decay(band(noise(.1), 80, 500), .05), .8))


def loop_diner_grill_fan():
    t = times(5)
    return seamless(band(noise(6), 120, 1400), 1) * (.8 + .2 * np.sin(2 * np.pi * 12 * t)) + np.sin(2 * np.pi * 60 * t) * .1


def loop_diner_grill_hood():
    t = times(6)
    return seamless(band(noise(7), 80, 900), 1) + sum(np.sin(2 * np.pi * f * t) * a for f, a in ((60, .14), (120, .1), (236, .05)))


# The cold room

def diner_grill_latch():
    return room(mix(1.1, (0, ring(230, METAL, .4), .9), (0, _tick(300, 3000, .03), .8), (.12, ring(165, METAL, .5), 1), (.13, decay(sine(slide(110, 45, .25), .25), .16), 1), (.26, shape(band(noise(.6), 300, 2500), .04, .5), .35)), .6, .15)


def diner_grill_shut():
    return room(mix(1.0, (0, decay(sine(slide(95, 38, .35), .35), .22), 1.2), (0, decay(band(noise(.3), 60, 700), .1), .9), (.05, ring(210, METAL, .45), .7), (.17, ring(300, METAL, .3), .6), (.17, _tick(400, 3500, .02), .6)), .6, .15)


def diner_grill_can():
    return room(ring(520, [(1, 1, .6), (1.51, .6, .5), (2.3, .5, .4), (3.7, .3, .2)], .9) + mix(.9, (0, _tick(600, 4000, .02), .6)), .5, .15)


def loop_diner_grill_cold():
    t = times(6)
    return seamless(band(noise(7), 90, 500), 1) * .6 + sum(np.sin(2 * np.pi * f * t) * a for f, a in ((60, .4), (120, .25), (180, .12), (300, .05))) * (.92 + .08 * np.sin(2 * np.pi * .5 * t))


if __name__ == "__main__":
    names = sys.argv[1:] or [n for n, f in list(globals().items()) if n.startswith(("diner_grill_", "loop_diner_grill_")) and callable(f)]
    for name in names:
        if sys.argv[1:] or not (OUT / f"{name}.ogg").exists():
            save(name, globals()[name](), quality=1)
    import soundfile as sf
    for name in names:
        x, rate = sf.read(OUT / f"{name}.ogg")
        print(f"{name:34} {len(x) / rate:5.2f} s   peak {np.max(np.abs(x)):.2f}   rms {20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9):6.1f} dB")
