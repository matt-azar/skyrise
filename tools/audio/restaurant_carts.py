#!/usr/bin/env python3
"""Makes the sounds of the restaurant's trolleys, as art/sounds/restaurant_carts_*.ogg.

  tools/audio/restaurant_carts.py                       Make whatever is missing
  tools/audio/restaurant_carts.py loop_restaurant_carts_flame   Make these again
"""
import sys

from synth import *

RATTLE = [(2350, .5), (3120, .35), (2700, .4), (1850, .45), (3600, .25)]


def drops(length, count, low, high, loud=(.1, .45), long=.07):
    """Bubbles: short rising blips, scattered."""
    x = silence(length)
    for _ in range(count):
        p = dice.uniform(low, high)
        blip = decay(sine(slide(p, p * 1.7, long), long), long * .7)
        i = int(dice.random() * (len(x) - len(blip)))
        x[i:i + len(blip)] += blip * dice.uniform(*loud)
    return x


def restaurant_carts_push():
    """A trolley rolls over carpet: a rumble, two squeaks and everything on it chattering."""
    n = 1.5
    t = times(n)
    rumble = shape(band(noise(n), 50, 260) * (.6 + .4 * np.sin(2 * np.pi * 6 * t)), .15, .4)
    def squeak(p, long):
        return shape(sine(slide(p, p * 1.22, long, .6) * (1 + .012 * np.sin(2 * np.pi * 34 * times(long))), long) + .4 * sine(slide(p * 2.02, p * 2.5, long, .6), long), .04, .06)
    chatter = [(dice.uniform(.1, 1.2), ring(p * dice.uniform(.95, 1.05), GLASS, .12), loud * dice.uniform(.15, .4)) for p, loud in RATTLE * 3]
    return room(mix(n, (0, rumble, 1), (.18, squeak(1180, .2), .13), (.78, squeak(1290, .24), .16), *chatter), .5, .12)


def restaurant_carts_tick():
    """One tooth of the press's screw."""
    return mix(.22, (0, ring(410, METAL, .2), .6), (0, decay(band(noise(.03), 800, 5200), .012), .8), (.012, ring(1240, METAL, .1), .25))


def restaurant_carts_creak():
    """Silver under a load it was made for, but only just."""
    n = .9
    t = times(n)
    stick = np.sign(np.sin(2 * np.pi * np.cumsum(slide(38, 22, n)) / RATE)) * .5 + .5
    x = band(noise(n) * stick, 300, 1500) + .5 * sine(slide(330, 260, n) * (1 + .03 * np.sin(2 * np.pi * 27 * t)), n) * stick
    return room(shape(x, .08, .25), .5, .15)


def restaurant_carts_crunch():
    parts = []
    for i in range(16):
        at = dice.uniform(0, .5) ** 1.2
        parts.append((at, decay(band(noise(.05), dice.uniform(400, 900), dice.uniform(2200, 5200)), dice.uniform(.008, .03)), dice.uniform(.3, 1)))
    parts += [(.02, decay(sine(slide(170, 80, .15), .15), .08), .7), (.27, decay(sine(slide(150, 70, .15), .15), .08), .5)]
    return mix(.8, *parts)


def restaurant_carts_ignite():
    """Vapor catching: a soft, wide whoomp."""
    n = 1.3
    t = times(n)
    body = band(noise(n), 60, 700) * np.minimum(t / .07, 1) * np.exp(-t * 3.4)
    air = band(noise(n), 900, 4200) * np.minimum(t / .12, 1) * np.exp(-t * 5)
    return mix(n, (0, body, 1), (0, air, .3), (.02, decay(sine(slide(95, 48, .5), .5), .3), .5))


def restaurant_carts_cut():
    """A knife through a cheese, and the marble under it."""
    slip = shape(band(noise(.32), 700, 3600) * np.linspace(.3, 1, int(.32 * RATE)), .08, .04)
    return mix(.6, (0, slip, .3), (.31, ring(1520, METAL, .16), .35), (.31, ring(780, WOOD, .12), .9))


def restaurant_carts_rolltop():
    n = .95
    ribs = .55 + .45 * np.sign(sine(slide(34, 20, n), n))
    slideway = shape(band(noise(n), 350, 2600) * ribs, .05, .1)
    return mix(1.3, (0, slideway, .35), (.93, ring(1900, GLASS, .35), .55), (.93, ring(330, WOOD, .15), .9))


def restaurant_carts_dome():
    """A glass dome lifted off its plate."""
    return room(mix(1.2, (0, ring(1460, GLASS, 1.1), .6), (.012, ring(2190, GLASS, .8), .3), (0, decay(band(noise(.05), 2000, 7000), .01), .3)), .5, .12)


def restaurant_carts_plop():
    return mix(.5, (0, decay(sine(slide(300, 620, .1), .1), .07), .8), (.04, decay(band(noise(.2), 500, 3000), .06), .5), (.13, decay(sine(slide(520, 900, .06), .06), .04), .4))


def loop_restaurant_carts_simmer():
    return seamless(band(noise(6), 150, 700) * .16 + drops(6, 260, 420, 1250) + drops(6, 40, 240, 420, (.3, .6), .11), .8)


def loop_restaurant_carts_thick():
    """A sauce that has nearly become one: few bubbles, slow and heavy."""
    return seamless(band(noise(7), 90, 380) * .1 + drops(7, 42, 150, 330, (.4, .9), .14) + drops(7, 20, 420, 600), .8)


def loop_restaurant_carts_flame():
    """Spirit burning: hardly a sound, more a movement of the air."""
    n = 6
    flutter = band(np.abs(noise(n)), None, 9, 1)
    flutter = .5 + .5 * flutter / np.max(np.abs(flutter))
    return seamless(band(noise(n), 70, 520) * flutter + band(noise(n), 1500, 4800) * .07 * flutter, .8)


def loop_restaurant_carts_drip():
    """The last of a duck running into silver."""
    x = drops(5, 85, 900, 2100, (.1, .4), .05) + band(noise(5), 900, 3800) * .1
    for i in range(12):
        x += mix(5, (dice.uniform(0, 4.6), ring(dice.uniform(1900, 2300), GLASS, .2), .12))
    return seamless(x, .6)


def loop_restaurant_carts_rub():
    """A lump of sugar on orange peel."""
    n = 4
    stroke = np.clip(np.sin(2 * np.pi * 2.5 * times(n)), 0, 1) ** .6 + .6 * np.clip(-np.sin(2 * np.pi * 2.5 * times(n)), 0, 1) ** .6
    return seamless(band(noise(n), 1500, 7000) * stroke * (1 + .5 * np.sign(sine(140, n))), .4)


if __name__ == "__main__":
    makers = {name: made for name, made in list(globals().items()) if "restaurant_carts_" in name and callable(made)}
    for name in sys.argv[1:] or [name for name in makers if not (OUT / f"{name}.ogg").exists()]:
        x = makers[name]()
        assert len(x) > 0 and np.isfinite(x).all()
        save(name, x, .6)
        print(name, round(len(x) / RATE, 2), "s")
