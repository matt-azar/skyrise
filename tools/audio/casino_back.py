#!/usr/bin/env python3
"""Makes the sounds of the Desert Comet's cage, count room, vault and Eye. Name some to make only those again."""
import sys

from synth import *

COIN = [(1, 1, 0.16), (1.52, 0.7, 0.12), (2.31, 0.6, 0.1), (3.4, 0.35, 0.06)]


def tap(pitch, seconds=0.12, wood=WOOD):
    return mix(seconds, (0, ring(pitch, wood, seconds), 1), (0, decay(band(noise(0.02), 1500, 7000), 0.012), 0.5))


def casino_back_tick():
    """One mark of the vault's dial."""
    return mix(0.07, (0, ring(3100, METAL, 0.06), 0.4), (0, decay(band(noise(0.02), 2500, 9000), 0.008), 0.7))


def casino_back_pickup():
    """One wheel of the lock catching the next."""
    return mix(0.3, (0, ring(410, METAL, 0.25), 0.8), (0.004, decay(band(noise(0.1), 200, 1800), 0.05), 0.8))


def casino_back_stuck():
    return room(mix(0.6, (0, ring(150, METAL, 0.4), 1), (0.09, ring(140, METAL, 0.4), 0.5), (0, decay(band(noise(0.2), 100, 900), 0.1), 0.6)), 0.5, 0.2)


def casino_back_vault():
    """The wheel spins, the bolts draw back one after another, and the door sighs open."""
    bolts = [(0.5 + i * 0.16, mix(0.5, (0, ring(120 + i * 9, METAL, 0.45), 1), (0, decay(band(noise(0.2), 80, 1200), 0.1), 1)), 0.8) for i in range(6)]
    wheel = [(i * 0.07, tap(900 + i * 20), 0.25) for i in range(8)]
    sigh = band(noise(2.2), 60, 500) * np.sin(np.pi * np.linspace(0, 1, int(2.2 * RATE))) ** 1.5
    return room(mix(4.2, *wheel, *bolts, (1.7, sigh, 0.8), (3.4, ring(66, METAL, 0.7), 0.7)), 1.6, 0.35)


def casino_back_coin():
    return mix(0.3, (0, ring(3900, COIN, 0.28), 0.6), (0, tap(1700, 0.05), 0.3))


def casino_back_coins():
    """A handful sliding into a brass tray."""
    return room(mix(1.2, *[(abs(dice.normal(0, 0.24)), ring(dice.uniform(3000, 5200), COIN, 0.25), dice.uniform(0.2, 0.6)) for _ in range(22)]), 0.4, 0.15)


def casino_back_bag():
    """A leather bag of coin set down."""
    return mix(0.7, (0, decay(band(noise(0.3), 60, 420), 0.14), 1.4), *[(0.02 + dice.uniform(0, 0.2), ring(dice.uniform(2200, 3600), COIN, 0.12), 0.12) for _ in range(14)])


def casino_back_scale():
    """The platform sinks and the drums turn over."""
    return mix(1.3, (0, ring(210, METAL, 0.5), 0.6), *[(0.15 + i * 0.09, tap(1500 + (i % 3) * 200, 0.08), 0.5) for i in range(10)], (1.05, ring(1760, BELL, 0.25), 0.25))


def casino_back_crimp():
    """The paper is folded over and the roll drops."""
    paper = band(noise(0.35), 1500, 9000) * np.abs(np.sin(np.linspace(0, 40, int(0.35 * RATE)))) ** 2
    return mix(1.0, (0, shape(paper), 0.5), (0.4, tap(420, 0.2), 0.9), (0.55, tap(380, 0.2), 0.5))


def casino_back_paper():
    x = band(noise(0.4), 1800, 9000) * (0.4 + 0.6 * np.abs(np.sin(np.linspace(0, 17, int(0.4 * RATE)))))
    return shape(x, 0.03, 0.2)


def casino_back_stamp():
    return mix(0.35, (0, decay(band(noise(0.2), 80, 700), 0.06), 1.3), (0, ring(260, WOOD, 0.2), 0.8))


def casino_back_drawer():
    x = band(noise(0.35), 300, 3000) * np.linspace(0.3, 1, int(0.35 * RATE))
    return mix(0.6, (0, shape(x, 0.02, 0.05), 0.35), (0.33, ring(480, METAL, 0.2), 0.6))


def casino_back_bell():
    return room(ring(2090, BELL, 1.4), 0.8, 0.2)


def casino_back_glass():
    """A shutter sliding away from a mirror."""
    x = band(noise(0.3), 700, 4500) * np.sin(np.pi * np.linspace(0, 1, int(0.3 * RATE)))
    return mix(0.6, (0, x, 0.6), (0.27, tap(760, 0.2), 0.7))


def casino_back_dice():
    """Two dice across felt."""
    return mix(1.0, *[(0.06 * i ** 1.25 + dice.uniform(0, 0.02), tap(dice.uniform(1700, 2600), 0.08), 0.8 * 0.8 ** i) for i in range(10)])


def casino_back_chip():
    return mix(0.2, (0, ring(2700, WOOD, 0.12), 0.8), (0.02, ring(3300, GLASS, 0.1), 0.25))


def casino_back_right():
    """Upstairs has it: two soft bells."""
    return room(mix(1.6, (0, ring(988, BELL, 1.0), 0.6), (0.16, ring(1318, BELL, 1.2), 0.6)), 1.0, 0.25)


def casino_back_wrong():
    t = times(0.45)
    return shape(np.sin(2 * np.pi * 147 * t) + 0.5 * np.sign(np.sin(2 * np.pi * 147 * t)) * 0.5, 0.01, 0.12)


def casino_back_receiver():
    return mix(0.35, (0, tap(620, 0.15), 0.9), (0.08, tap(840, 0.12), 0.6), (0.02, ring(1900, BELL, 0.3), 0.08))


def casino_back_ringing():
    """A telephone ringing far down the line, once."""
    t = times(1.7)
    tone = (np.sin(2 * np.pi * 440 * t) + np.sin(2 * np.pi * 480 * t)) * 0.5
    return shape(band(tone, 300, 3000), 0.03, 0.08)


def casino_back_pour():
    x = band(noise(1.6), 300, 2600) * (0.6 + 0.4 * band(noise(1.6), None, 12) * 20)
    return shape(x, 0.1, 0.3)


def loop_casino_back_sorter():
    """The chip sorter: a motor and a wheel full of chips."""
    n = 3.0
    hum = sine(118, n) * 0.35 + sine(236, n) * 0.15
    ticks = mix(n, *[(i / 14.0, tap(1900 + 300 * (i % 4), 0.06), 0.35) for i in range(int(n * 14))])
    return seamless(hum + ticks, 0.4)


for name, made in list(globals().items()):
    if name.startswith(("casino_", "loop_")) and getattr(made, "__module__", "") == "__main__":
        if name in sys.argv[1:] or (not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.5 if name.startswith("loop_") else 0.7, quality=1)
            print("made", name)
