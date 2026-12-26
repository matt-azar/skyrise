#!/usr/bin/env python3
"""Makes the sounds of the parking garage on B1 and B2.

  tools/audio/basement_garage.py               Make whatever is missing
  tools/audio/basement_garage.py garage_horn   Make these again
"""
import sys

from synth import *


def firing(rpm, seconds, rough, bright, cylinders=8):
    """An engine as its exhaust pulses: a whole number of turns, so it can repeat."""
    turns = max(2, round(rpm / 60 * seconds / 2) * 2)
    length = turns / (rpm / 60)
    n = int(length * RATE)
    out = np.zeros(n)
    fires = turns * cylinders // 2
    loud = 1 + rough * dice.uniform(-1, 1, cylinders) # Each cylinder has its own voice.
    late = rough * 0.12 * dice.uniform(-1, 1, cylinders)
    t = np.arange(int(0.09 * RATE)) / RATE
    for i in range(fires):
        c = i % cylinders
        at = int((i + late[c]) / fires * n)
        pulse = np.exp(-t * (55 + 40 * bright)) * np.sin(2 * np.pi * (62 + 9 * (c % 2)) * t) * loud[c]
        pulse += np.exp(-t * 130) * np.sin(2 * np.pi * (148 + 17 * (c % 3)) * t) * 0.6 * loud[c]
        out[(at + np.arange(len(t))) % n] += pulse * (1 + 0.1 * dice.normal())
    wind = np.fft.irfft(np.fft.rfft(dice.normal(size=n)) * np.where((np.fft.rfftfreq(n, 1 / RATE) > 250) & (np.fft.rfftfreq(n, 1 / RATE) < 2600), 1, 0), n)
    beat = 0.4 + 0.6 * np.abs(np.sin(np.pi * fires * np.arange(n) / n)) ** 2
    out += wind / np.abs(wind).max() * bright * 0.5 * beat
    tick = np.sin(2 * np.pi * round(1900 * length) / length * np.arange(n) / RATE) * np.abs(np.sin(np.pi * fires * np.arange(n) / n)) ** 24
    out += tick * 0.05
    return np.tanh(out / np.abs(out).max() * (1.4 + bright * 1.6))


def loop_garage_idle(): return firing(720, 4, 0.45, 0.25)


def loop_garage_drive(): return firing(2400, 3, 0.2, 0.75)


def loop_garage_small(): return firing(1600, 3, 0.3, 0.6, 4)


def starter(seconds, speed=1.0, fade=0.0):
    t = times(seconds)
    slow = speed * (1 - fade * t / seconds)
    lug = 0.55 + 0.45 * np.abs(np.sin(np.cumsum(slow) / RATE * np.pi * 5.2)) ** 0.7
    whine = sum(np.sin(2 * np.pi * np.cumsum(k * 310 * slow * (0.86 + 0.14 * lug)) / RATE) / k for k in (1, 2, 3, 5))
    return shape((band(whine, 250, 3500) * 0.6 + band(noise(seconds), 300, 2500) * 0.25) * lug, 0.02, 0.06)


def garage_crank():
    catch = firing(1100, 1.0, 0.5, 0.6)
    catch = shape(catch, 0.05, 0.5) * np.linspace(1, 0.5, len(catch))
    return room(mix(1.9, (0, starter(0.95), 0.7), (0.85, catch, 1.1)), 0.7, 0.2)


def garage_crank_weak(): return room(mix(2.3, (0, starter(2.0, 0.8, 0.55), 0.8), (2.0, decay(band(noise(0.1), 500, 3000), 0.03), 0.6)), 0.7, 0.2)


def garage_click(): return mix(0.12, (0, ring(1900, METAL, 0.06), 0.4), (0, decay(band(noise(0.05), 1200, 7000), 0.012), 1))


def garage_stop():
    x = firing(600, 1.0, 0.6, 0.2)
    return room(mix(1.0, (0, shape(x[: int(0.7 * RATE)], 0.01, 0.5), 1), (0.62, decay(sine(slide(70, 35, 0.2), 0.2), 0.14), 1.0)), 0.6, 0.2)


def garage_horn():
    t = times(0.62)
    x = sum(np.sign(np.sin(2 * np.pi * f * t)) * 0.4 + np.sin(2 * np.pi * f * 3.01 * t) * 0.3 for f in (349, 440))
    return room(shape(band(x, 300, 4200), 0.012, 0.05), 1.9, 0.5)


def garage_horn_small():
    t = times(0.42)
    return room(shape(band(np.sign(np.sin(2 * np.pi * 523 * t)) * 0.5 + np.sin(2 * np.pi * 1571 * t) * 0.4, 500, 6000), 0.01, 0.04), 1.7, 0.45)


def loop_garage_squeal():
    n = 3.0
    t = times(n)
    x = 0
    for f, d, w in ((880, 11, 1.0), (1010, 17, 0.7), (1330, 23, 0.35), (1765, 9, 0.25)):
        wander = f * (1 + 0.02 * band(noise(n), high=6) * 40)
        x = x + sine(wander, n) * w * (0.7 + 0.3 * np.sin(2 * np.pi * d * t))
    return seamless(x * 0.7 + band(noise(n), 700, 3800) * 0.7, 0.6)


def loop_garage_scrape(): return seamless(band(noise(2.4), 350, 5200) * (0.6 + 0.4 * band(noise(2.4), high=30) * 14) + sine(1240, 2.4) * 0.06, 0.4)


def loop_garage_roll(): return seamless(band(noise(3.2), 60, 520) + band(noise(3.2), 900, 2600) * 0.09, 0.5)


def garage_thud():
    return room(mix(0.8, (0, decay(sine(slide(120, 48, 0.25, 0.4), 0.25), 0.18), 1.4), (0, decay(band(noise(0.3), 150, 2400), 0.09), 1.0), (0.01, ring(310, METAL, 0.6, 0.03), 0.25)), 1.2, 0.35)


def garage_door():
    return room(mix(0.7, (0, decay(band(noise(0.05), 900, 5000), 0.015), 0.5), (0.05, ring(520, METAL, 0.16), 0.2), (0.12, decay(sine(slide(105, 60, 0.22), 0.22), 0.13), 1.3), (0.12, decay(band(noise(0.15), 200, 1800), 0.05), 0.9)), 0.9, 0.3)


def garage_glove(): return mix(0.4, (0, decay(band(noise(0.04), 900, 5000), 0.012), 0.8), (0.1, decay(band(noise(0.12), 200, 1500), 0.05), 0.9), (0.1, ring(240, WOOD, 0.15), 0.6))


def garage_bell():
    one = ring(1560, BELL, 1.1) + ring(2340, BELL, 1.1) * 0.5
    return room(mix(1.7, (0, one, 1), (0.17, one, 0.9)), 1.6, 0.4)


def garage_shutter():
    x = silence(1.6)
    for i in range(30):
        x += mix(1.6, (0.02 + i * 0.045 + dice.uniform(0, 0.012), ring(dice.uniform(260, 520), METAL, 0.22, 0.05), 0.5 * (1 - i / 40)), (0.02 + i * 0.045, decay(band(noise(0.05), 600, 4500), 0.02), 0.5))
    return room(mix(1.8, (0, x, 1), (1.42, decay(sine(slide(90, 45, 0.25), 0.25), 0.2), 1.6)), 1.8, 0.45)


def loop_garage_lift():
    t = times(4)
    return seamless((sum(np.sin(2 * np.pi * 59 * k * t) / k for k in (1, 2, 4, 6)) * 0.4 + band(noise(4), 700, 2600) * 0.35) * (1 + 0.15 * np.sin(2 * np.pi * 7 * t)), 1)


def garage_hiss(): return room(decay(band(noise(1.1), 1800, 11000), 0.8, 0.01), 0.6, 0.15)


def loop_garage_air(): return seamless(band(noise(2.4), 2200, 9000) * (0.75 + 0.25 * np.sin(2 * np.pi * 9 * times(2.4))), 0.4)


def loop_garage_wash():
    n = 6
    x = band(noise(n), 500, 7000) * (0.7 + 6 * np.abs(band(noise(n), high=5)))
    slap = silence(n)
    for i in range(int(n * 5)):
        slap += mix(n, (i / 5 + 0.01, decay(band(noise(0.18), 120, 1300), 0.12, 0.03), 1.6))
    return seamless(x + slap + sine(118, n) * 0.12, 1)


def loop_garage_fan():
    n = 6
    t = times(n)
    return seamless(band(noise(n), 40, 420) * (0.65 + 0.35 * np.sin(2 * np.pi * 2.5 * t)) + sine(46, n) * 0.05, 1)


def garage_drip(): return room(decay(sine(slide(820, 1650, 0.07, 1.6), 0.07), 0.05), 1.8, 0.7)


def garage_ratchet(): return mix(0.75, *[(i * 0.055, decay(band(noise(0.03), 1500, 8000), 0.008), 0.6) for i in range(11)], *[(i * 0.055, ring(2600, METAL, 0.03), 0.25) for i in range(11)])


def garage_drawer(): return mix(0.55, (0, shape(band(noise(0.4), 250, 2200), 0.05, 0.1), 0.5), (0.36, ring(420, METAL, 0.18), 0.4), (0.36, decay(band(noise(0.1), 300, 3000), 0.04), 0.9))


def garage_ticket():
    grind = shape(np.sign(sine(96, 0.42)) * 0.3 + band(noise(0.42), 700, 3500) * 0.6, 0.01, 0.04)
    return room(mix(1.0, (0, decay(sine(slide(160, 80, 0.1), 0.1), 0.06), 1), (0.12, grind, 0.6), (0.58, decay(band(noise(0.08), 400, 4000), 0.03), 1.2), (0.6, ring(1870, BELL, 0.4), 0.25)), 0.8, 0.25)


def garage_coins(): return mix(0.9, *[(0.05 + 0.13 * i + dice.uniform(0, 0.04), ring(dice.uniform(3200, 5200), METAL, 0.22), 0.5) for i in range(5)], (0.7, decay(band(noise(0.1), 300, 2500), 0.04), 0.8))


def garage_cone(): return room(mix(0.4, (0, decay(sine(slide(330, 210, 0.1), 0.1), 0.07), 1), (0, decay(band(noise(0.08), 500, 3000), 0.03), 0.7)), 0.7, 0.25)


def garage_key(): return mix(0.5, *[(0.03 * i + dice.uniform(0, 0.02), ring(dice.uniform(3600, 6200), METAL, 0.12), 0.4) for i in range(6)])


def garage_arm(): return room(mix(1.2, (0, shape(np.sign(sine(slide(70, 92, 0.8), 0.8)) * 0.2 + band(noise(0.8), 300, 1500) * 0.4, 0.05, 0.1), 0.7), (0.8, decay(sine(slide(130, 70, 0.15), 0.15), 0.1), 1.1), (0.8, ring(380, METAL, 0.3), 0.3)), 1.0, 0.3)


def garage_pail():
    """An empty oil pail knocked over on concrete."""
    return room(mix(0.8, (0, ring(dice.uniform(400, 440), METAL, 0.5, 0.04), 0.9), (0, decay(band(noise(0.08), 500, 6000), 0.025), 0.8), (0.004, ring(172, METAL, 0.3, 0.05), 0.5), (0.11, ring(505, METAL, 0.3, 0.05), 0.35), (0.19, ring(470, METAL, 0.25, 0.05), 0.2)), 1.1, 0.3)


def garage_tire():
    """A loose tire landing on its tread."""
    return room(mix(0.5, (0, decay(sine(slide(118, 70, 0.2), 0.2), 0.12), 1.3), (0, decay(band(noise(0.15), 120, 1100), 0.05), 0.9), (0.02, ring(205, [(1, 1, 0.1), (1.7, 0.5, 0.06)], 0.2), 0.4)), 0.8, 0.25)


def garage_can(): return room(mix(1.1, (0, decay(sine(slide(140, 70, 0.15), 0.15), 0.08), 0.8), (0.35, ring(620, METAL, 0.3), 0.6), (0.42, decay(band(noise(0.2), 400, 4000), 0.08), 1.0), (0.62, ring(560, METAL, 0.25), 0.4)), 0.5, 0.2)


def garage_drink(): return mix(1.3, (0, decay(band(noise(0.5), 2500, 11000), 0.35), 1.0), (0, ring(1500, METAL, 0.08), 0.6), (0.75, decay(sine(slide(240, 160, 0.12), 0.12), 0.09), 0.5), (1.0, decay(sine(slide(230, 150, 0.12), 0.12), 0.09), 0.4))


def loop_garage_groove():
    """What WQVR plays: eight bars that never get to the singing."""
    tempo, beats = 92, 32
    chords = [(57, 60, 64, 67), (62, 65, 69, 72), (57, 60, 64, 67), (55, 59, 62, 65)]
    keys, low, pad, drums, hats = [], [], [], [], []
    for bar in range(8):
        c, t = chords[bar % 4], bar * 4
        for at, long, loud in ((0, .7, .55), (1.5, .4, .4), (2.75, .3, .35), (3.5, .4, .45)):
            keys += [(t + at, n, long, loud * (.9 if n != c[0] else .7)) for n in c]
        root = c[0] - 24
        low += [(t, root, .9, .9), (t + 1.5, root, .3, .7), (t + 2, root + 12, .3, .6), (t + 2.5, root + 7, .4, .7), (t + 3.25, root + 10, .25, .6), (t + 3.5, root + 12, .4, .7)]
        pad += [(t, n + 12, 4, .25) for n in c[1:]]
        drums += [(t, 0, .2, .9), (t + 1.5, 0, .2, .6), (t + 2.5, 0, .2, .8), (t + 1, 1, .2, .5), (t + 3, 1, .2, .55), (t + 3.75, 1, .2, .15)]
        hats += [(t + i / 2, 0, .1, .32 if i % 2 else .2) for i in range(8)]
    tune = [(8, 76, 1.4, .5), (9.5, 74, .4, .45), (10, 72, 1.8, .5), (12.5, 69, .4, .4), (13, 72, .9, .5), (14, 74, 1.8, .5), (24, 79, 1.4, .5), (25.5, 76, .4, .45), (26, 74, 1.8, .5), (28.5, 72, .4, .4), (29, 69, 2.5, .5)]
    def kit(note, seconds, loud): return snare(loud) if note else kick(loud)
    def hat(_, seconds, loud): return brush(0.05, loud)
    x = [play(electric_piano, keys, tempo, beats), play(bass, low, tempo, beats), play(strings, pad, tempo, beats), play(kit, drums, tempo, beats), play(hat, hats, tempo, beats), play(vibes, tune, tempo, beats)]
    n = min(map(len, x))
    x = sum(p[:n] * w for p, w in zip(x, (.5, 1.0, .35, .9, .8, .7)))
    x = band(np.tanh(x / np.abs(x).max() * 1.7), 180, 4200)
    return x + band(noise(n / RATE + .01), 1500, 5000)[:n] * 0.012


def loop_garage_ballad():
    """The other end of the dial: a slow waltz for a guitar and nobody."""
    tempo, beats = 84, 48
    chords = [(48, 52, 55, 60), (53, 57, 60, 65), (48, 52, 55, 60), (55, 59, 62, 65)] * 2 + [(53, 57, 60, 65), (48, 52, 55, 60), (50, 53, 57, 60), (55, 59, 62, 67)] + [(48, 52, 55, 60), (53, 57, 60, 65), (55, 59, 62, 65), (48, 52, 55, 60)]
    picks, low, tune = [], [], []
    for bar, c in enumerate(chords):
        t = bar * 3
        picks += [(t + s, n, 1.2, .6) for s, n in ((0.5, c[1]), (1, c[2]), (1.5, c[3]), (2, c[2]), (2.5, c[1]))]
        low += [(t, c[0] - 12, 2.4, .7)]
    steel = [(0, 76, 2.6), (3, 77, 1.8), (5, 74, 1), (6, 72, 5), (12, 79, 2.6), (15, 77, 1.8), (17, 76, 1), (18, 74, 5), (24, 81, 2.6), (27, 79, 2.6), (30, 77, 1.8), (32, 76, 1), (33, 74, 2.6), (36, 76, 2.6), (39, 72, 2.6), (42, 71, 2.6), (45, 72, 2.8)]
    def slider(note, seconds, loud):
        t = times(seconds + 0.6)
        f = hertz(note) * (1 - 0.06 * np.exp(-t * 9)) * (1 + 0.004 * np.sin(2 * np.pi * 5.5 * t) * np.minimum(t, 1))
        p = 2 * np.pi * np.cumsum(f) / RATE
        return shape((np.sin(p) + .4 * np.sin(2 * p) + .2 * np.sin(3 * p)) * np.exp(-t * .6) * loud, .03, .4)
    x = [play(pluck, picks, tempo, beats), play(bass, low, tempo, beats), play(slider, [(a, n, l, .5) for a, n, l in steel], tempo, beats)]
    n = min(map(len, x))
    x = sum(p[:n] * w for p, w in zip(x, (1.0, .8, .55)))
    x = band(np.tanh(echo_loop(x, 1.0, .25) / np.abs(x).max() * 1.5), 200, 3800)
    return x + band(noise(n / RATE + .01), 1500, 5000)[:len(x)] * 0.02


def loop_garage_talk():
    """A man reading something, too far down the band to follow."""
    n = 14.0
    out, at = silence(n), 0.3
    while at < n - 1.0:
        for _ in range(dice.integers(4, 11)):
            long = dice.uniform(0.09, 0.22)
            f = dice.uniform(95, 135) * np.linspace(1.05, 0.92, int(long * RATE))
            x = sum(sine(f * k, long) / k for k in range(1, 26))
            a, b = dice.uniform(300, 750), dice.uniform(900, 2100)
            x = band(x, a * .85, a * 1.15) + band(x, b * .92, b * 1.08) * .6
            out += mix(n, (min(at, n - .3), shape(x, .02, .04), dice.uniform(.6, 1)))
            at += long + dice.uniform(0.01, 0.05)
            if at > n - 1.0: break
        at += dice.uniform(0.3, 0.9)
    out = band(out, 350, 2300)
    return seamless(out / np.abs(out).max() + band(noise(n), 700, 4500) * 0.13 * (1 + .6 * np.sin(2 * np.pi * .31 * times(n))), 0.5)


if __name__ == "__main__":
    wanted = sys.argv[1:]
    for name, make in list(globals().items()):
        if name.startswith(("garage_", "loop_garage_")) and callable(make):
            if name in wanted or not wanted and not (OUT / f"{name}.ogg").exists():
                save(name, make(), quality=1 if name in ("loop_garage_talk", "loop_garage_groove", "loop_garage_ballad") else 2)
                print(name, (OUT / f"{name}.ogg").stat().st_size // 1024, "KB")
