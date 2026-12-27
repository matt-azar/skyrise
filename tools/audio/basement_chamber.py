"""Makes the sounds of the years outside the chamber at the bottom, floor basement_deep.
They are heard through thick stone, so all of them are soft and dull.
Run with names to make those again, or without to make the missing ones."""
import sys

from synth import *


def _through(x, high=2400): return band(room(x, 1.6, .3, high, tail=False), 45, high)


def _surf(long, laps, low=120, high=900, floor=.25):
    """Waves on a shore, a few to the loop, none quite like the last."""
    t = times(long); out = silence(long)
    for lap, loud in laps: out += band(noise(long), low, high)[:len(out)] * (floor + (.5 + .5 * np.sin(2 * np.pi * lap * t / long + lap)) ** 3) * loud
    return out


def _wind(long, low, high, laps=3):
    t = times(long); return band(noise(long), low, high)[:len(t)] * (.6 + .4 * np.sin(2 * np.pi * laps * t / long + 1.3 * np.sin(2 * np.pi * t / long)))


def _bird(pitch, notes, step=.13, turn=1.25, long=.09):
    return mix(notes * step + .3, *[(i * step, decay(sine(slide(pitch * dice.uniform(.94, 1.06), pitch * turn * dice.uniform(.94, 1.06), long), long), long * .6, .01), dice.uniform(.5, 1)) for i in range(notes)])


def _gull(pitch=1150):
    def cry(p): return shape(sum(sine(slide(p * k * 1.12, p * k * .86, .34, .7), .34) / k for k in (1, 2, 3)), .04, .16)
    return mix(1.9, *[(i * .42, cry(pitch * f), loud) for i, (f, loud) in enumerate(((1, 1), (.97, .8), (.94, .6), (.9, .35)))])


def _goose(pitch):
    def honk(p): return shape(band(sum(sine(slide(p * k * .9, p * k, .19, .5), .19) / k ** .7 for k in range(1, 9)), 300, 2200), .02, .07)
    return mix(.6, (0, honk(pitch), 1), (.24, honk(pitch * 1.35), .7))


def _hoof(): return ring(dice.uniform(330, 420), [(1, 1, .03), (2.3, .6, .02)], .12) + decay(band(noise(.12), 500, 2500), .015) * .6
def _bell(pitch, seconds=5): return ring(pitch, [(.5, .5, 3.2), (1, 1, 2.4), (1.19, .6, 1.7), (1.5, .4, 1.3), (2, .5, 1.1), (2.66, .25, .6)], seconds)
def _creak(pitch): return shape(band(noise(.5), pitch * .92, pitch * 1.08), .15, .25)


def _cart(long=6.0):
    """A horse and cart that come by and go off again."""
    step = .29; hoofs = [(i * step + dice.uniform(-.02, .02), _hoof(), dice.uniform(.6, 1)) for i in range(1, int((long - .4) / step))]
    x = mix(long, *hoofs) + band(noise(long), 90, 420) * .16
    return x * np.sin(np.pi * times(long) / long) ** 1.5


def _horn(pitch, seconds):
    return shape(band(sum(sine(pitch * k * f, seconds) / k for k in range(1, 7) for f in (1, 1.007)), 60, 900), min(.25, seconds * .2), min(.6, seconds * .4))


def _put(long, *placed): return mix(long, *placed)[:len(silence(long))]


def loop_deep_year_1609():
    """First light on the marsh: small waves, reeds and geese far off."""
    long = 25; song = [(dice.uniform(0, 22), _bird(dice.uniform(2300, 3300), int(dice.integers(2, 7)), dice.uniform(.09, .17)), dice.uniform(.03, .10)) for _ in range(15)]
    geese = [(9 + i * .47 + dice.uniform(-.1, .1), _goose(dice.uniform(400, 520)), .05 + .05 * np.sin(np.pi * i / 13)) for i in range(13)]
    return seamless(_through(_put(long, *song, *geese), 3400) + _surf(long, ((5, .3), (7, .2))) + _wind(long, 900, 2600) * .05, 2)


def loop_deep_year_1664():
    """A fair day: gulls, a mallet at the wharf, and the mill turning."""
    long = 24; mallet = [(3 + i * .62, ring(520, [(1, 1, .05), (2.6, .5, .03)], .2), .10) for i in range(5)] + [(15 + i * .66, ring(500, [(1, 1, .05), (2.6, .5, .03)], .2), .07) for i in range(4)]
    mill = [(i * 2.0 + .3, _creak(410 if i % 2 else 360), .22) for i in range(11)]; gulls = [(t, _gull(dice.uniform(1050, 1300)), g) for t, g in ((1.5, .06), (8.2, .10), (10.9, .05), (19.5, .08))]
    return seamless(_through(_put(long, *mallet, *mill, *gulls), 3000) + _surf(long, ((5, .22), (6, .18))) + _wind(long, 200, 700) * .16, 2)


def loop_deep_year_1791():
    """Carts on the cobbles, a church bell across the roofs, and rigging."""
    long = 26; bells = [(11 + i * 2.5, _bell(392), .11) for i in range(3)]; rig = [(dice.uniform(0, 24), _creak(dice.uniform(300, 520)), dice.uniform(.08, .2)) for _ in range(9)]
    return seamless(_through(_put(long, (1.5, _cart(8), .30), (15.5, _cart(7), .22), *bells, *rig, (20, _gull(), .05)), 2600) + _surf(long, ((6, .14), (7, .12))) + _wind(long, 150, 600) * .12, 2)


def loop_deep_year_1846():
    """Dusk: more carts, a steamboat's paddles, and its bell."""
    long = 26; paddle = band(noise(long), 80, 520) * (.35 + .65 * (.5 + .5 * np.sin(2 * np.pi * 39 * times(long) / long)) ** 4) * (.5 - .5 * np.cos(2 * np.pi * times(long) / long))
    beats = [(6.2, _bell(622, 3), .07), (7.1, _bell(622, 3), .06)]
    return seamless(_through(_put(long, (.5, _cart(7), .30), (8, _cart(9), .34), (17, _cart(8), .26), *beats), 2300) + paddle[:len(silence(long))] * .34 + band(noise(long), 60, 260) * .22, 2)


def loop_deep_year_1931():
    """Evening traffic, horns some streets off, a liner, and rivets high up."""
    long = 27; t = times(long); traffic = band(noise(long), 50, 420) * (.6 + .25 * np.sin(2 * np.pi * 2 * t / long) + .15 * np.sin(2 * np.pi * 5 * t / long + 1))
    toots = [(4.1, _horn(349, .28), .05), (4.55, _horn(349, .4), .05), (12.3, _horn(294, .5), .04), (21.6, _horn(415, .25), .035)]
    rivets = [(s + i * .075, ring(1500, [(1, 1, .02), (1.7, .6, .015)], .06), .05) for s in (8.0, 9.6, 17.8) for i in range(14)]
    return seamless(_through(_put(long, *toots, *rivets, (14.5, _horn(98, 3.2), .16)), 2600) + traffic * .5, 2)


def loop_deep_year_2091():
    """Still water between the towers. A bell on a buoy, and birds that live up there now."""
    long = 28; buoy = [(t, _bell(466, 4.5), g) for t, g in ((3, .06), (4.6, .035), (15.2, .055), (22.1, .04))]
    laps = [(dice.uniform(0, 26), decay(sine(slide(p, p * 1.6, .09), .09), .07), dice.uniform(.03, .10)) for p in dice.uniform(260, 620, 34)]; birds = [(dice.uniform(6, 26), _bird(dice.uniform(1500, 2100), 3, .24, .86, .16), .035) for _ in range(5)]
    return seamless(_through(_put(long, *buoy, *laps, *birds), 2600) + _surf(long, ((5, .13), (9, .10)), 90, 500) + _wind(long, 120, 420, 2) * .10, 2)


def deep_elevated():
    """A train on the elevated: it comes, passes over the joints and goes."""
    long = 9.0; t = times(long); near = np.exp(-((t - 4.3) / 1.9) ** 2)
    joints = mix(long, *[(s + d, ring(140, [(1, 1, .09), (2.4, .7, .06), (5.1, .3, .03)], .3) + decay(band(noise(.3), 200, 1800), .04), 1) for s in np.arange(.4, 8.2, .82) for d in (0, .13)])[:len(t)]
    whine = band(noise(long), 700, 1500)[:len(t)] * .25
    return shape(_through((joints * .8 + band(noise(long), 50, 400)[:len(t)] * 1.0 + whine) * near, 1900), .3, .8)


if __name__ == "__main__":
    wanted = sys.argv[1:]
    for name, make in list(globals().items()):
        if name.startswith(("deep_", "loop_deep_")) and callable(make):
            if name in wanted or not wanted and not (OUT / f"{name}.ogg").exists():
                save(name, make(), peak=.5, quality=1); print(name, (OUT / f"{name}.ogg").stat().st_size // 1024, "KB")
