#!/usr/bin/env python3
"""Makes the sounds of the keno lounge and the race book. Name some to make only those again."""
import sys

from synth import *

dice = np.random.default_rng(1962)


def casino_keno_ball():
    """A light ball sucked up a tube: a puff and a tick at the top."""
    puff = band(noise(0.34), 500, 2600) * np.linspace(0.2, 1, int(0.34 * RATE)) ** 2
    return room(mix(0.7, (0, puff, 0.35), (0.33, ring(1750, WOOD, 0.12), 0.9), (0.4, ring(1690, WOOD, 0.08), 0.4)), 0.4, 0.15)


def casino_keno_crayon():
    """Wax pressed twice across paper."""
    def stroke(seconds):
        grain = band(noise(seconds), 900, 4200)
        return shape(grain * (0.7 + 0.3 * np.sin(2 * np.pi * 47 * times(seconds))), 0.02, 0.05)
    return mix(0.42, (0, stroke(0.16), 0.8), (0.2, stroke(0.18), 1.0))


def casino_keno_stamp():
    """A counter stamp: the arm comes down, the springs answer."""
    thud = decay(sine(96, 0.2), 0.12) + decay(band(noise(0.2), 300, 2500), 0.05)
    return room(mix(0.6, (0, thud, 1), (0.02, ring(620, METAL, 0.2), 0.35), (0.16, ring(910, METAL, 0.12), 0.18)), 0.3, 0.12)


def casino_keno_post():
    """A trumpet in the brass grille calls the horses. The tune is the house's own."""
    tune = [(0, 67, .33), (.33, 72, .33), (.67, 76, .33), (1, 79, .5), (1.5, 79, .25), (1.75, 79, .25), (2, 76, .5), (2.5, 79, .25), (2.75, 76, .25), (3, 72, .5), (3.5, 76, .5), (4, 67, .33), (4.33, 72, .33), (4.67, 76, .33), (5, 79, 1.6)]
    out = silence(3.9)
    for beat, note, long in tune:
        f, t = hertz(note), times(long * 0.5 + 0.08)
        edge = np.minimum(t / 0.05, 1)
        x = sum(np.sin(2 * np.pi * f * k * t) * np.exp(-0.28 * k) * edge ** (k / 3) for k in range(1, 12))
        i = int(beat * 0.5 * RATE)
        x = shape(x, 0.012, 0.05)
        out[i:i + len(x)] += x[:len(out) - i]
    return room(band(out, 250, 5000), 1.2, 0.3)


def casino_keno_gate():
    """A bell struck once and the gate springing."""
    return room(mix(1.4, (0, ring(1480, BELL, 1.2), 0.8), (0.0, decay(band(noise(0.15), 200, 3000), 0.05), 0.9), (0.09, ring(400, METAL, 0.2), 0.5)), 0.8, 0.2)


def casino_keno_print():
    """A ratchet feeds a strip of card and a blade cuts it."""
    placed = [(i * 0.035, ring(1300 + 60 * (i % 2), WOOD, 0.05), 0.5) for i in range(11)]
    return room(mix(0.75, *placed, (0.44, decay(band(noise(0.2), 1200, 7000), 0.07), 1), (0.45, ring(850, METAL, 0.15), 0.4)), 0.3, 0.12)


def loop_casino_keno_blower():
    """A fan under glass and eighty light balls knocking about in it."""
    long = 4.0
    wind = band(noise(long), 120, 1100) * 0.5 + sine(118, long) * 0.12
    out = wind.copy()
    for _ in range(190):
        i = int(dice.random() * (long - 0.1) * RATE)
        tick = ring(1500 + dice.random() * 900, WOOD, 0.05) * dice.uniform(0.1, 0.5)
        out[i:i + len(tick)] += tick[:len(out) - i]
    return echo_loop(out, 0.4, 0.15)


def loop_casino_keno_hooves():
    """Tin horses on pins: a chain, and small hollow hooves in threes."""
    long = 2.4
    out = band(noise(long), 200, 900) * 0.08
    for i in range(48):
        at = i * long / 48
        tick = ring(2100, METAL, 0.04) * 0.08
        j = int(at * RATE)
        out[j:j + len(tick)] += tick[:len(out) - j]
    for horse in range(5):
        beat = long / 6
        for step in range(6):
            for off, loud in ((0, 1), (0.11, 0.7), (0.2, 0.85)):
                at = (step * beat + off + horse * 0.083) % (long - 0.12)
                knock = ring(430 + horse * 60 + off * 200, WOOD, 0.11) * loud * 0.5
                j = int(at * RATE)
                out[j:j + len(knock)] += knock[:len(out) - j]
    return echo_loop(out, 0.3, 0.1)


def loop_casino_keno_ticker():
    """A telegraph ticker: two type wheels, never quite even."""
    long = 2.0
    out = band(noise(long), 300, 1200) * 0.02
    at = 0.0
    while at < long - 0.08:
        key = decay(band(noise(0.04), 1500, 6000), 0.012) + ring(1900 + dice.random() * 300, WOOD, 0.04) * 0.6
        j = int(at * RATE)
        out[j:j + len(key)] += key[:len(out) - j] * dice.uniform(0.5, 1)
        at += dice.choice([0.045, 0.045, 0.09, 0.135])
    return echo_loop(out, 0.3, 0.1)


for name, made in list(globals().items()):
    if name.startswith(("casino_keno_", "loop_casino_keno_")) and getattr(made, "__module__", "") == "__main__":
        if name in sys.argv[1:] or (not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.5 if name.startswith("loop_") else 0.7, quality=1)
            print("made", name)
