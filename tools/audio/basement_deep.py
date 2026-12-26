"""Makes the sounds of the waterworks and the footings, floor basement_deep.
Run with names to make those again, or without to make the missing ones."""
import sys

from synth import *


def _vault(x, seconds=2.4, wet=0.35, bright=2600):
    return room(x, seconds, wet, bright)


def _drops(seconds, count, low=500, high=1500, loud=0.5):
    """Bubbles and drips: short tones that rise as they close."""
    out = silence(seconds)
    for _ in range(count):
        pitch, long = dice.uniform(low, high), dice.uniform(0.02, 0.07)
        drop = decay(sine(slide(pitch, pitch * dice.uniform(1.3, 2.0), long), long), long)
        i = dice.integers(0, len(out) - len(drop))
        out[i:i + len(drop)] += drop * loud * dice.uniform(0.2, 1)
    return out


def _slosh(seconds, low=200, high=1800, speed=3.0, depth=0.7):
    t = times(seconds)
    swell = 1 - depth * (0.5 + 0.5 * np.sin(2 * np.pi * speed * t + 1.5 * np.sin(2 * np.pi * speed * 0.37 * t)))
    return band(noise(seconds)[:len(t)], low, high) * swell


def _wood(pitch, seconds=0.4):
    return ring(pitch, [(1, 1, .16), (1.83, .7, .11), (2.71, .5, .07), (4.4, .3, .04)], seconds) + decay(band(noise(seconds), 80, 900), .06) * .7


def _iron(pitch, seconds=1.6):
    return ring(pitch, [(1, 1, 1.0), (1.47, .7, .8), (2.09, .6, .6), (2.56, .5, .5), (3.9, .3, .3), (5.3, .25, .2)], seconds)


def deep_splash(): return _vault(mix(1.4, (0, decay(band(noise(1.2), 150, 3500), .55, .01), 1), (.05, _drops(1.3, 30), .8)), 1.6)
def deep_wade(): return shape(_slosh(.8, 180, 1600, 2.2) + _drops(.8, 9, 350, 900, .25), .12, .4)
def deep_climb(): return _vault(mix(1.6, (0, shape(_slosh(.7, 200, 2200, 2), .1, .3), 1), (.3, _drops(1.2, 26, 700, 2200), .6), (.7, _wood(95), .5)), 1.2)
def deep_step_in(): return mix(1.2, (0, _wood(82), 1), (.12, _wood(105), .4), (.1, shape(_slosh(1.0, 150, 900, 2), .15, .5), .8))
def deep_oar(): return mix(1.1, (0, decay(band(noise(.4), 300, 2400), .22, .03), .8), (.08, shape(_slosh(.9, 150, 1100, 1.6), .2, .4), 1), (.4, _drops(.6, 9, 600, 1500), .35))
def deep_bump(): return _vault(mix(.9, (0, _wood(74, .6), 1), (.03, _wood(118, .4), .4), (.15, shape(_slosh(.7, 150, 900, 2), .1, .4), .4)), 1.8, .3)
def deep_plop(): return _vault(mix(.7, (0, decay(sine(slide(320, 950, .09), .09), .07), 1), (.05, _drops(.5, 7, 600, 1400), .5), (0, decay(band(noise(.3), 300, 2500), .12), .35)), 1.8, .35)
def deep_skip(): return _vault(mix(.4, (0, decay(sine(slide(900, 1900, .05), .05), .04), .7), (0, decay(band(noise(.2), 1200, 6000), .07), 1)), 1.6, .35)
def deep_throw(): return shape(band(noise(.35), 500, 2400) * np.sin(np.linspace(0, np.pi, int(.35 * RATE))) ** 2, .05, .1)
def deep_tap(): return mix(.25, (0, _wood(330, .2), .8), (0, decay(band(noise(.05), 1500, 6000), .02), .5))


def deep_rope():
    x = silence(.9)
    for i in range(26):
        x += mix(.9, (dice.uniform(0, .8), decay(band(noise(.06), 400, 2600), .04), dice.uniform(.2, .8)))
    return x + shape(band(noise(.9), 300, 1500), .1, .3) * .15


def deep_creak():
    t = times(1.1)
    rate = 34 + 16 * np.sin(2 * np.pi * .8 * t)
    clicks = (np.diff(np.floor(np.cumsum(rate) / RATE), prepend=0) > 0) * dice.uniform(.4, 1, len(t))
    x = sum(band(clicks, f * .9, f * 1.1) * w for f, w in ((310, 1), (690, .6), (1240, .3)))
    return shape(x, .2, .4)


def deep_chain():
    return _vault(mix(1.5, *[(i * .11 + dice.uniform(0, .04), _iron(dice.uniform(900, 1700), .35), dice.uniform(.3, .8)) for i in range(11)]), 1.4, .25)


def deep_gate():
    t = 2.6
    grind = band(noise(t), 60, 420) * (0.6 + .4 * np.sin(2 * np.pi * 7 * times(t)))
    return _vault(mix(3.4, (0, shape(grind, .3, .6), 1), (0, shape(sine(slide(96, 71, t), t) * band(noise(t), None, 30), .3, .5), 3), (2.5, _iron(88, .9), .5)), 3.0, .5)


def deep_rush(): return _vault(shape(band(noise(3.2), 120, 2600) * np.linspace(1, .3, int(3.2 * RATE)), .5, 1.6) + _drops(3.2, 90, 300, 1100, .2), 2)
def deep_bell(): return _vault(ring(294, [(.5, .4, 4), (1, 1, 3.2), (1.19, .5, 2.4), (1.56, .3, 1.6), (2, .5, 1.4), (2.66, .3, .8), (4.2, .2, .3)], 4.4), 3, .4)


def deep_bell_under():
    x = ring(147, [(.5, .8, 6), (1, 1, 5), (1.19, .5, 4), (2, .2, 2)], 7) * (1 + .3 * np.sin(2 * np.pi * .9 * times(7)))
    return room(band(x, None, 420), 4, .7, 500) + 0


def deep_match(): return mix(1.1, (0, shape(band(noise(.14), 2500, 9000), .02, .04), .7), (.13, decay(band(noise(.9), 700, 7000), .5, .03), 1))
def deep_puff(): return shape(band(noise(.4), 200, 1600), .04, .3)


def deep_coal():
    return mix(1.4, (0, shape(band(noise(.45), 700, 4000), .1, .15), .4), *[(.4 + dice.uniform(0, .6), decay(band(noise(.09), 300, 2800), .04), dice.uniform(.2, .8)) for _ in range(26)], (.42, _iron(410, .5), .25))


def deep_squeak():
    pitch = 1250 + 260 * np.sin(2 * np.pi * 1.7 * times(.7))
    return shape(sine(pitch, .7) * (.5 + .5 * np.sin(2 * np.pi * 43 * times(.7))) + band(noise(.7), 900, 3000) * .15, .08, .2)


def deep_steam(): return _vault(shape(band(noise(2.6), 1200, 9000), .15, 1.6), 1.6, .25)
def deep_pump(): return _vault(mix(1.3, (0, decay(sine(slide(75, 42, .5), .5), .4), 1), (.05, shape(band(noise(.9), 150, 900), .2, .5), .6), (.5, _iron(210, .5), .2)), 1.6, .3)


def deep_call():
    """A call and two echoes."""
    def voice(pitch, seconds, bright):
        t = times(seconds)
        glottis = sum(np.sin(2 * np.pi * np.cumsum(pitch * (1 + .02 * np.sin(2 * np.pi * 5 * t)) * np.linspace(1.05, .86, len(t))) / RATE * k) / k for k in range(1, 24))
        return shape(band(glottis, 350, 700) + band(glottis, 900, 1250) * .5 * bright, .08, .4)
    return room(mix(5.2, (0, voice(165, .75, 1), .55), (1.0, voice(163, .75, .6), .25), (1.9, voice(161, .8, .4), .13)), 3, .6, 1800)


def deep_ratchet(): return mix(.5, *[(i * .075, mix(.1, (0, _iron(1450, .08), .5), (0, decay(band(noise(.05), 1500, 7000), .02), .8)), 1) for i in range(6)])
def deep_chalk(): return mix(1.0, *[(at, shape(band(noise(long), 1700, 6500) * (.6 + .4 * np.sin(2 * np.pi * 60 * times(long))), .03, .04), .8) for at, long in ((0, .22), (.3, .16), (.52, .34))])
def deep_cork(): return mix(.35, (0, shape(band(noise(.12), 900, 3500), .05, .02), .25), (.12, decay(sine(slide(420, 720, .06), .06), .05), 1))
def deep_scrape(): return mix(1.1, *[(at, shape(band(noise(.38), 500, 3200), .05, .12), .9) for at in (0, .5)])
def deep_brush(): return mix(1.0, *[(at, shape(band(noise(.24), 2200, 8000), .08, .1), .7) for at in (0, .28, .56)])
def deep_mallet(): return _vault(mix(.6, (0, _wood(190, .4), 1), (0, decay(band(noise(.1), 400, 3000), .03), .7)), 1.2, .2)
def deep_coin(): return mix(1.6, (0, ring(2650, [(1, 1, .5), (1.52, .6, .35), (2.4, .4, .2)], .8), .5), (.16, ring(2650, [(1, 1, .4), (1.52, .6, .3)], .6), .35), (1.0, deep_plop()[:int(.6 * RATE)], .7))
def deep_dig(): return mix(.8, (0, shape(band(noise(.22), 500, 4500), .02, .12), .8), (.3, decay(band(noise(.4), 150, 1300), .25, .02), .8))


def deep_slab():
    long = 4.6
    grind = band(noise(long), 40, 300) * (.7 + .3 * band(noise(long), None, 9) * 8)
    return room(mix(6.0, (0, shape(grind, .8, .9), 1), (.2, shape(band(noise(long - .4), 500, 1600), .8, 1.2), .12), (4.4, decay(sine(slide(62, 34, 1.2), 1.2), 1.0), 1.4)), 4, .5, 1500)


def deep_knock(): return room(mix(2.6, *[(at, decay(sine(slide(92, 58, .4), .4), .3) + decay(band(noise(.4), 60, 380), .1) * .6, 1) for at in (0, .62, 1.24)]), 3.5, .5, 900)


def loop_deep_water():
    x = _slosh(13, 160, 900, .33, .75) * .5 + _slosh(13, 500, 1900, .71, .9) * .14 + _drops(13, 46, 380, 1100, .05)
    return seamless(x, 1.5)


def deep_stone_note():
    """A sound block of stone struck with a mallet: low and dry, with a long hum. A G."""
    knock = decay(band(noise(.12), 200, 1700), .035) * .8 + decay(sine(slide(150, 90, .12), .12), .06) * .8
    hum = ring(196, [(.5, .25, 3.2), (1, 1, 3.6), (2.0, .22, 1.8), (2.76, .4, 1.1), (5.4, .14, .4), (8.9, .07, .15)], 4.2)
    return _vault(mix(4.4, (0, knock, 1), (.002, shape(hum, .004, .6), .9)), 3.2, .3, 2000)


def loop_deep_rollers():
    """A block of stone creeping over logs on planks."""
    long = 6
    knocks = mix(long, *[(at + dice.uniform(-.05, .05), _wood(dice.uniform(58, 96), .35), dice.uniform(.25, .7)) for at in np.arange(.2, long - .4, .31)])
    return echo_loop(seamless(band(noise(long + 1), 45, 260) * 1.3 + band(noise(long + 1), 300, 900) * .12, 1)[:int(long * RATE)] + knocks, 1.6, .25, 1500)


def loop_deep_cistern():
    """A very large room holding its breath, with drips a long way off."""
    long = 23
    drips = mix(long, *[(dice.uniform(0, long - 1), decay(sine(slide(p, p * 1.5, .06), .06), .05), dice.uniform(.1, .5)) for p in dice.uniform(700, 1700, 13)])
    return seamless(room(drips, 4.5, .8, 3000, tail=False) + band(noise(long), 40, 170) * .1 + sine(55, long) * .012 * (1 + np.sin(2 * np.pi * times(long) / 11)), 3)


def loop_deep_hull(): return seamless(_slosh(9, 220, 1500, .9, .8) * .6 + _drops(9, 60, 350, 950, .14), 1.2)
def loop_deep_fill(): return seamless(band(noise(8), 110, 2100) * (.8 + .2 * np.sin(2 * np.pi * .8 * times(8))) + _drops(8, 190, 220, 800, .3), 1)
def loop_deep_fall(): return seamless(band(noise(11), 90, 5200) * .6 + band(noise(11), 60, 340) * 1.2 + _drops(11, 160, 300, 1100, .16), 1.5)


def loop_deep_engine():
    """One turn of the beam in four seconds: steam in, a sigh, a knock and the pump."""
    turn = lambda: mix(4.0, (.1, shape(band(noise(1.0), 700, 4500), .12, .6), .35), (1.05, _wood(62, .5), .7), (2.1, shape(band(noise(1.2), 500, 3200), .15, .8), .28), (3.05, _wood(55, .5), .8), (2.3, shape(_slosh(1.4, 150, 800, 1.2), .3, .5), .5))
    x = np.concatenate([turn() for _ in range(3)])
    return echo_loop(x + band(noise(len(x) / RATE), 40, 130)[:len(x)] * .12, 2, .3, 2400)


def loop_deep_pitch(): return seamless(_drops(6, 170, 160, 420, .5) + band(noise(6), 100, 500) * .06, .8)


def loop_deep_chamber():
    """Four very slow notes that never quite line up, all the same shaft."""
    long, x = 32, silence(32)
    for f, laps, loud in ((55, 3, 1), (82.5, 4, .55), (110, 5, .4), (164.8125, 7, .2), (220, 9, .1)):
        x += sine(round(f * long) / long, long) * loud * (.55 + .45 * np.sin(2 * np.pi * laps * times(long) / long + f))
    x += seamless(band(noise(long + 3), 60, 320), 3)[:len(x)] * .25
    return x


if __name__ == "__main__":
    wanted = sys.argv[1:]
    for name, make in list(globals().items()):
        if name.startswith(("deep_", "loop_deep_")) and callable(make):
            if name in wanted or not wanted and not (OUT / f"{name}.ogg").exists():
                save(name, make(), quality=1 if name.startswith("loop") else 2)
                print(name, (OUT / f"{name}.ogg").stat().st_size // 1024, "KB")
