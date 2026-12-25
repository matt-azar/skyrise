#!/usr/bin/env python3
"""Makes the sounds of the jazz club's band room and dressing room in art/sounds.

  tools/audio/jazz_back.py          Make whatever is missing
  tools/audio/jazz_back.py NAME     Make these again

Taps are a plate of aluminum struck on a maple board: a click, a few short high partials that
differ a little each time, and the board answering underneath. Little Hatch's pad is a stick on
gum rubber over a wood block.
"""
import sys

from synth import *


def burst(seconds, low, high, fade, attack=0.001):
    return decay(band(noise(seconds), low, high), fade, attack)


def plate(pitch, bright, fade):
    """The little metal plate under a tap shoe."""
    parts = [(1, 0.8, fade), (1.63, 0.9 * bright, fade * 0.8), (2.31, 0.7 * bright, fade * 0.6), (3.17, 0.45 * bright, fade * 0.4)]
    return ring(pitch, parts, 0.16, 0.03)


def board(pitch, loud, fade=0.05):
    return ring(pitch, [(1, 1, fade), (1.9, 0.5, fade * 0.7), (3.4, 0.25, fade * 0.4)], 0.22, 0.05) * loud


def tap(pitch, bright, fade, wood, thud):
    x = mix(0.3, (0, burst(0.02, 2500, 14000, 0.004), 1.0), (0.0006, plate(pitch, bright, fade), 0.55), (0, board(wood, thud), 1.0), (0, burst(0.05, 140, 900, 0.018), thud * 0.5))
    return room(x, 0.18, 0.10, 6000)


def heel(n):
    return tap(1750 * (0.94 + 0.04 * n), 0.6, 0.022, 165 + 9 * n, 0.95)


def toe(n):
    return tap(2650 * (0.94 + 0.04 * n), 1.0, 0.018, 260 + 14 * n, 0.45)


def stamp(n):
    return mix(0.45, (0, heel(n), 1.0), (0.004, toe(n + 1), 0.7), (0, ring(82 + 6 * n, [(1, 1, 0.12), (2.1, 0.4, 0.06)], 0.3), 1.0))


def brush_(n):
    """The ball of the foot swept forward: a scuff that ends in a tick."""
    scuff = band(noise(0.06), 1800, 9000) * np.linspace(0.15, 1, int(0.06 * RATE)) ** 2
    return mix(0.3, (0, scuff, 0.35), (0.055, toe(n), 0.8))


def jazz_back_tap_slide():
    n = 0.5
    x = band(noise(n), 900, 7000) * np.interp(times(n), [0, 0.05, 0.3, 0.46, 0.5], [0, 0.7, 1, 0.5, 0])
    x *= 1 + 0.35 * np.sin(2 * np.pi * np.cumsum(slide(95, 60, n)) / RATE)
    return mix(0.75, (0, x, 0.4), (0.47, heel(1), 0.9))


def pad(pitch, loud, click):
    x = mix(0.25, (0, ring(pitch, [(1, 1, 0.035), (2.24, 0.5, 0.02), (3.9, 0.25, 0.012)], 0.2, 0.03), loud), (0, burst(0.012, 1200, 6500, 0.005), click), (0, burst(0.05, 200, 1100, 0.02), 0.45 * loud))
    return room(x, 0.35, 0.16, 3500)


def jazz_back_pad_buzz():
    out = silence(0.6)
    for i in range(16):
        out = mix(0.6, (0, out, 1), (0.018 + i * 0.027, pad(330, 0.5, 0.25)[:9000], 0.35 + 0.4 * i / 16))
    return out


def jazz_back_pad_rim():
    return room(mix(0.25, (0, ring(880, WOOD, 0.2), 0.9), (0, ring(2350, WOOD, 0.1), 0.5), (0, burst(0.01, 2000, 9000, 0.004), 0.5)), 0.4, 0.2)


def jazz_back_hat():
    """A pair of small cymbals closed with the foot."""
    return room(burst(0.14, 5200, 12500, 0.045), 0.2, 0.08, 9000)


def horn(note, seconds, start=0.04):
    f, t = hertz(note), times(seconds)
    wobble = 0.006 * np.sin(2 * np.pi * 5.4 * t) * np.clip((t - 0.25) / 0.4, 0, 1)
    scoop = -0.35 * np.exp(-t / 0.03)
    phase = 2 * np.pi * np.cumsum(f * 2 ** ((scoop + wobble * 12) / 12)) / RATE
    swell = np.minimum(t / start, 1) * (0.75 + 0.25 * np.exp(-t * 2))
    x = sum(np.sin(phase * k + 0.3 * k) * np.exp(-max(k * f - 1500, 0) / 1900) * (swell ** (0.6 + 0.16 * k)) for k in range(1, 19) if k * f < 12000)
    return shape(x + band(noise(seconds), 1500, 6000) * 0.03, 0.006, 0.07)


def jazz_back_horn_open():
    return room(horn(67, 0.9), 0.6, 0.22)


def jazz_back_horn_1():
    return room(horn(65, 0.9), 0.6, 0.22)


def jazz_back_horn_2():
    return room(horn(66, 0.9), 0.6, 0.22)


def jazz_back_horn_3():
    return room(horn(64, 0.9), 0.6, 0.22)


def jazz_back_horn_stuck():
    """Air, and half of two notes at once."""
    n = 0.8
    x = (horn(65, n) * 0.4 + horn(66.4, n) * 0.5) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * np.cumsum(slide(23, 31, n)) / RATE)))
    return room(band(x, 300, 2600) + band(noise(n), 500, 4000) * 0.5, 0.4, 0.2)


def jazz_back_horn_phrase():
    """A slow blue phrase, for a horn that works again."""
    notes = [(0, 67, 0.5), (0.52, 70, 0.22), (0.76, 72, 0.6), (1.5, 73, 0.12), (1.62, 72, 0.3), (1.94, 70, 0.3), (2.26, 67, 1.6)]
    return room(mix(4.1, *[(a, horn(n, b), 0.9) for a, n, b in notes]), 1.1, 0.3)


def reed(note, seconds, rough):
    f, t = hertz(note), times(seconds)
    phase = 2 * np.pi * np.cumsum(f * (1 + 0.004 * np.sin(2 * np.pi * 5.2 * t) * np.clip((t - 0.3) / 0.4, 0, 1) + rough * 0.02 * band(noise(seconds), None, 40) * 9)) / RATE
    x = sum(np.sin(phase * k) / k ** 0.95 * (1.5 if k in (3, 4, 5) else 1) for k in range(1, 16))
    return shape(band(x, 120, 5200) + band(noise(seconds), 900, 5000) * (0.12 + rough * 1.4), 0.03, 0.09)


def jazz_back_reed_hard():
    """A reed too thick to speak: mostly breath."""
    return room(reed(58, 0.8, 1.0) * 0.4 + band(noise(0.8), 700, 3500) * shape(np.ones(int(0.8 * RATE)), 0.1, 0.2), 0.3, 0.12)


def jazz_back_reed_thin():
    """Shaved too far: it squeals."""
    n = 0.7
    x = reed(58, n, 0.3) * 0.3 + sine(slide(1900, 2380, n, 0.5) * (1 + 0.012 * np.sin(2 * np.pi * 31 * times(n))), n) * shape(np.ones(int(n * RATE)), 0.02, 0.08)
    return room(x, 0.3, 0.12)


def jazz_back_reed_good():
    return room(mix(2.6, (0, reed(58, 0.5, 0), 1), (0.5, reed(62, 0.3, 0), 0.9), (0.8, reed(65, 0.3, 0), 0.9), (1.1, reed(68, 1.3, 0), 1)), 0.8, 0.25)


def jazz_back_sax_leak():
    return room(reed(53, 0.9, 0.7) * 0.6 + band(noise(0.9), 2500, 7500) * 0.35 * shape(np.ones(int(0.9 * RATE)), 0.05, 0.1), 0.3, 0.12)


def jazz_back_sax_good():
    return room(mix(2.4, (0, reed(53, 0.35, 0), 1), (0.35, reed(56, 0.35, 0), 0.9), (0.7, reed(58, 0.35, 0), 1), (1.05, reed(53, 1.1, 0), 1)), 0.8, 0.25)


def jazz_back_shave():
    return band(noise(0.22), 2200, 9500) * np.interp(times(0.22), [0, 0.03, 0.16, 0.22], [0, 0.8, 1, 0]) * (1 + 0.6 * np.sin(2 * np.pi * 210 * times(0.22)))


def jazz_back_valve():
    """A piston dropped home: a small oiled clunk."""
    return mix(0.3, (0, burst(0.06, 600, 3000, 0.03, 0.02), 0.25), (0.05, ring(1250, METAL, 0.2), 0.45), (0.05, ring(300, WOOD, 0.1), 0.7), (0.11, ring(1420, METAL, 0.1), 0.15))


def jazz_back_thread():
    """A cap turned a little on its thread."""
    return mix(0.25, *[(0.02 + i * 0.022, ring(2600 + 90 * i, METAL, 0.05), 0.2 + 0.05 * (i % 3)) for i in range(8)], (0, band(noise(0.2), 2500, 8000) * shape(np.ones(int(0.2 * RATE)), 0.05, 0.08), 0.25))


def jazz_back_press():
    """A steam iron set down on damp wool."""
    n = 1.1
    hiss = band(noise(n), 2500, 11000) * np.interp(times(n), [0, 0.06, 0.4, 1.1], [0, 1, 0.45, 0])
    return mix(n, (0, hiss, 0.5), (0, burst(0.1, 80, 500, 0.05), 0.9), (0, ring(700, METAL, 0.2), 0.08))


def jazz_back_pipe():
    """Water hammer, once, somewhere in the wall."""
    return room(mix(0.7, (0, ring(410, METAL, 0.6), 0.8), (0, ring(178, WOOD, 0.2), 0.7), (0.13, ring(415, METAL, 0.5), 0.35)), 0.7, 0.3)


def jazz_back_box():
    """The knob of the wall speaker."""
    return mix(0.2, (0, ring(700, WOOD, 0.1), 0.6), (0, burst(0.05, 1500, 5000, 0.01), 0.6), (0.06, burst(0.1, 300, 3000, 0.04), 0.3))


def loop_jazz_back_hiss():
    """An empty stage through a cheap speaker: hum, hiss and a room."""
    t = times(7)
    x = band(noise(7), 400, 3600) * 0.1 + np.sin(2 * np.pi * 120 * t) * 0.10 + np.sin(2 * np.pi * 240 * t) * 0.05 + np.sin(2 * np.pi * 360 * t) * 0.03
    return seamless(x * (1 + 0.1 * np.sin(2 * np.pi * t / 6)), 1.0)


def loop_jazz_back_surface():
    """The end of a record, going round."""
    turn = 60 / 78
    n = turn * 8
    x = band(noise(n), 700, 5000) * 0.10
    for i in range(8):
        x = mix(n, (0, x, 1), (i * turn + 0.05, burst(0.02, 800, 5000, 0.006), 0.8), (i * turn + 0.33, burst(0.02, 800, 5000, 0.004), 0.25))
    return x


def jazz_back_polish():
    return band(noise(0.16), 900, 5200) * np.interp(times(0.16), [0, 0.05, 0.12, 0.16], [0, 1, 0.8, 0])


MADE = {k: v for k, v in list(globals().items()) if k.startswith(("jazz_back", "loop_jazz_back"))}
for kind, make, count in (("heel", heel, 4), ("toe", toe, 4), ("stamp", stamp, 2), ("brush", brush_, 3)):
    for i in range(count):
        MADE[f"jazz_back_tap_{kind}_{i}"] = lambda make=make, i=i: make(i)
for i, (pitch, loud, click) in enumerate([(318, 1, 0.9), (326, 1, 0.8), (311, 0.9, 1.0)]):
    MADE[f"jazz_back_pad_{i}"] = lambda q=(pitch, loud, click): pad(*q)
MADE["jazz_back_pad_soft"] = lambda: pad(340, 0.5, 0.25)

for name in sys.argv[1:] or MADE:
    if sys.argv[1:] or not (OUT / f"{name}.ogg").exists():
        save(name, MADE[name](), peak=0.75, quality=3)
        print(name)
