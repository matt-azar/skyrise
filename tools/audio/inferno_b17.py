#!/usr/bin/env python3
"""Makes the sounds of B17, the gilded offices: typing that is always behind the next ring, and gold leaf that stirs.

  tools/audio/inferno_b17.py
"""
from synth import *


def _key(loud):
    hit = band(noise(.05), 900, 5200)
    return mix(.09, (0, decay(hit, .022, .0006), .8), (.004, decay(sine(dice.uniform(170, 230), .06), .03), .5)) * loud


def loop_inferno_b17_office():
    """Three typists far off, all with the same words, a bell at each line's end, and the hum of the lamps."""
    long = 32.0
    t = times(long)
    dry = silence(long)
    beats, at = [], 0.0 # One line, typed over and over by all of them.
    line = np.random.default_rng(5)
    while at < 6.2:
        beats.append((at, line.uniform(.55, 1)))
        at += line.choice([.11, .13, .16, .34], p=[.4, .3, .2, .1])
    bell = ring(2093, [(1, 1, .7), (2.76, .3, .3)], 1.0)
    push = shape(band(noise(.45), 500, 2600), .05, .2) * np.linspace(.3, 1, int(.45 * RATE))
    for late, loud in ((0.0, 1.0), (2.7, .55), (5.1, .38)):
        for k in range(4):
            start = (k * 8.0 + late) % long
            parts = [(b, _key(v), 1) for b, v in beats] + [(6.3, bell, .22), (6.75, push, .28)]
            x = mix(8.0, *parts) * loud
            i = (np.arange(len(x)) + int(start * RATE)) % len(dry)
            dry[i] += x
    wet = np.concatenate([dry, dry])
    wet = room(band(wet, 180, 2100), 2.6, .72, 2400, False)[len(dry):2 * len(dry)] # Walls lie between.
    hum = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((120, .035), (240, .018), (360, .006)))
    air = seamless(band(noise(long + 2), 60, 260), 2.0)[:len(t)] * .30
    return wet / np.abs(wet).max() * .55 + hum + air


def _leaf(seed):
    r = np.random.default_rng(seed)
    out = silence(1.6)
    for _ in range(38):
        s = r.uniform(.004, .02)
        x = decay(band(noise(.05), r.uniform(2500, 5000), r.uniform(7000, 13000)), s, .0004)
        i = int(np.clip(r.normal(.55, .28), 0, 1.4) * RATE)
        out[i:i + len(x)] += x * r.uniform(.1, 1)
    return room(shape(out, .02, .3), 1.8, .35, 7000)


if __name__ == "__main__":
    for name, x, peak in (("loop_inferno_b17_office", loop_inferno_b17_office(), .5), *[(f"inferno_b17_leaf_{i}", _leaf(i), .35) for i in (1, 2, 3)]):
        save(name, x, peak)
        print(name, round(len(x) / RATE, 1), "s, loudness", round(20 * np.log10(np.sqrt(np.mean((x / np.abs(x).max() * peak) ** 2))), 1), "dB")
