#!/usr/bin/env python3
"""Makes the sounds of the secret lab's life sciences rooms.

  tools/audio/lab_life.py              Make whatever is missing
  tools/audio/lab_life.py NAME ...     Make these again

It works like sounds.py: each function's name is its file's name.
"""
import sys

from synth import *


def _clunk(pitch, seconds=0.3, dull=1800):
    return mix(seconds, (0, ring(pitch, METAL, seconds), 0.6), (0, decay(band(noise(0.1), 120, dull), 0.04), 1.0))


def _voice(pitch, breath=0.12, flutter=0.0, warm=0.5):
    """Specimen 9's voice: two soft whistles a fifth apart, as if blown across a jug. `pitch` is hertz over time."""
    n = len(pitch) / RATE
    t = np.arange(len(pitch)) / RATE
    wave = pitch * (1 + 0.012 * np.sin(2 * np.pi * 5.6 * t) + flutter * np.sin(2 * np.pi * 27 * t))
    x = sine(wave, n) + warm * 0.5 * sine(wave * 1.498, n, 1.0) + 0.16 * sine(wave * 2, n, 2.0) + 0.05 * sine(wave * 3.01, n)
    air = band(noise(n), 500, 2600)
    return x[: len(t)] + air[: len(t)] * breath


def _glide(seconds, *points):
    """Hertz over time through (place from 0 to 1, hertz) points, without corners."""
    n = int(seconds * RATE)
    line = np.interp(np.linspace(0, 1, n), [p[0] for p in points], [p[1] for p in points])
    k = int(0.03 * RATE)
    padded = np.concatenate([np.full(k, line[0]), line, np.full(k, line[-1])])
    return np.convolve(padded, np.ones(2 * k + 1) / (2 * k + 1), "valid")[:n]


def lab_life_nine_coo():
    return shape(_voice(_glide(0.75, (0, 392), (0.25, 466), (0.6, 440), (1, 330))), 0.07, 0.3)


def lab_life_nine_hello():
    """Two notes up, then a small flourish: what it says to someone it knows."""
    return mix(1.35, (0, shape(_voice(_glide(0.28, (0, 392), (1, 400))), 0.04, 0.1), 0.8), (0.3, shape(_voice(_glide(0.3, (0, 520), (1, 530))), 0.04, 0.12), 0.9),
               (0.64, shape(_voice(_glide(0.6, (0, 660), (0.3, 790), (0.5, 700), (0.7, 800), (1, 650)), flutter=0.02), 0.04, 0.28), 1.0))


def lab_life_nine_ask():
    return shape(_voice(_glide(0.5, (0, 420), (0.4, 400), (1, 690))), 0.05, 0.12)


def lab_life_nine_chirp():
    return mix(0.36, (0, shape(_voice(_glide(0.12, (0, 700), (1, 980)), 0.05), 0.01, 0.05), 1), (0.15, shape(_voice(_glide(0.16, (0, 780), (1, 1150)), 0.05), 0.01, 0.08), 0.9))


def lab_life_nine_no():
    """Polite, and final."""
    return mix(0.8, (0, shape(_voice(_glide(0.25, (0, 420), (1, 380)), 0.2), 0.03, 0.1), 0.8), (0.33, shape(_voice(_glide(0.42, (0, 350), (1, 262)), 0.25), 0.03, 0.2), 1))


def lab_life_nine_startle():
    return mix(0.5, (0, shape(_voice(_glide(0.16, (0, 620), (1, 900)), 0.3), 0.004, 0.08), 0.8), (0.12, shape(band(noise(0.35), 700, 3000), 0.02, 0.3), 0.35))


def lab_life_nine_yawn():
    return shape(_voice(_glide(1.7, (0, 300), (0.35, 560), (0.55, 540), (1, 210)), 0.35), 0.3, 0.6)


def lab_life_nine_sing():
    """One held A, played faster or slower for other notes."""
    return shape(_voice(_glide(0.62, (0, 425), (0.12, 440), (1, 440)), 0.07, warm=0.35), 0.03, 0.22)


def lab_life_nine_hop():
    return mix(0.3, (0, shape(_voice(_glide(0.16, (0, 380), (1, 640)), 0.1), 0.01, 0.06), 0.6), (0.17, decay(band(noise(0.12), 80, 500), 0.06), 1.0))


def lab_life_nine_pat():
    """The hem coming down on moss."""
    return mix(0.14, (0, decay(band(noise(0.1), 90, 700), 0.04), 1), (0.03, decay(band(noise(0.08), 1200, 4000), 0.03), 0.12))


def lab_life_nine_eat():
    """A meal, sat on: a pleased hum with something crisp going on underneath."""
    n = 4.2
    hum = _voice(_glide(n, (0, 300), (0.15, 330), (0.3, 300), (0.45, 345), (0.6, 310), (0.8, 370), (1, 330)), 0.08)
    crisp = [(dice.uniform(0.3, n - 0.5), decay(band(noise(0.05), 1500, 7000), 0.015 + 0.015 * dice.random()), dice.uniform(0.1, 0.4)) for _ in range(60)]
    return shape(hum * 0.5 * (0.7 + 0.3 * np.sin(2 * np.pi * 1.9 * times(n))) + mix(n, *crisp), 0.2, 0.5)


def loop_lab_life_nine_purr():
    n = 4.0
    t = times(n)
    beat = np.clip(np.sin(2 * np.pi * 21 * t), 0, 1) ** 2 * (0.65 + 0.35 * np.sin(2 * np.pi * 0.5 * t))
    return seamless(band(noise(n), 70, 420) * beat * 1.6 + 0.25 * beat * np.sin(2 * np.pi * 110 * t) + 0.08 * np.sin(2 * np.pi * 220 * t), 0.5)


def loop_lab_life_nine_sleep():
    n = 6.0
    t = times(n)
    into = np.clip(np.sin(2 * np.pi * t / 3), 0, 1) ** 1.4
    out = np.clip(-np.sin(2 * np.pi * t / 3), 0, 1) ** 1.4
    return seamless(band(noise(n), 300, 1300) * into * 0.5 + band(noise(n), 180, 800) * out * 0.7 + out * 0.12 * np.sin(2 * np.pi * 392 * t), 0.3)


def lab_life_chime():
    """An aluminum bar tuned to C, on felt."""
    n = 2.2
    return mix(n, (0, ring(523.25, [(1, 1, 1.6), (2.756, 0.32, 0.6), (5.404, 0.12, 0.2)], n), 1), (0, decay(band(noise(0.03), 1500, 5000), 0.008), 0.3))


def lab_life_glass_tap():
    return mix(0.7, (0, ring(410, [(1, 1, 0.16), (2.3, 0.5, 0.1), (5.2, 0.25, 0.05)], 0.3), 1), (0.24, ring(410, [(1, 1, 0.16), (2.3, 0.5, 0.1), (5.2, 0.25, 0.05)], 0.3), 0.8))


def lab_life_film():
    """A stiff sheet wobbling as it goes up into its clip."""
    n = 0.8
    t = times(n)
    wob = np.sin(2 * np.pi * (9 + 7 * t) * t)
    return mix(1.0, (0, shape(band(noise(n), 500, 4500) * (0.25 + 0.75 * np.clip(wob, 0, 1)) * np.exp(-t * 3), 0.01, 0.2), 1), (0, decay(sine(slide(130, 75, 0.4), 0.4), 0.2), 0.5), (0.55, _clunk(1500, 0.15, 6000), 0.5))


def lab_life_tubes():
    """Fluorescent tubes thinking it over, then catching."""
    n = 1.3
    t = times(n)
    buzz = np.sign(np.sin(2 * np.pi * 120 * t)) * 0.3 * ((t < 0.09) | ((t > 0.3) & (t < 0.36)) | (t > 0.62)) * np.where(t > 0.62, np.exp(-(t - 0.62) * 4), 1)
    return shape(mix(n, (0, _clunk(1100, 0.12, 5000), 0.8), (0, band(buzz, 200, 5000), 0.7), (0.05, ring(3100, GLASS, 0.3), 0.15), (0.62, ring(2900, GLASS, 0.4), 0.2)), 0.001, 0.2)


def loop_lab_life_tubes():
    n = 2.0
    t = times(n)
    return seamless(sum(np.sin(2 * np.pi * 120 * k * t + k) / k for k in range(1, 9)) * 0.3 + band(noise(n), 2000, 6000) * 0.04, 0.3)


def lab_life_drawer_out():
    n = 0.6
    return mix(0.75, (0, _clunk(800, 0.12, 4000), 0.4), (0.03, shape(band(noise(n), 200, 1700) * (0.6 + 0.4 * np.sin(2 * np.pi * 34 * times(n))), 0.05, 0.12), 0.6), (0.6, _clunk(210, 0.15), 0.6))


def lab_life_drawer_in():
    n = 0.42
    return mix(0.75, (0, shape(band(noise(n), 200, 1700) * (0.6 + 0.4 * np.sin(2 * np.pi * 40 * times(n))), 0.03, 0.05), 0.5), (0.42, _clunk(180, 0.3), 1))


def lab_life_can():
    return mix(0.35, (0, ring(740, METAL, 0.3), 0.5), (0, decay(band(noise(0.08), 200, 2500), 0.03), 0.8))


def lab_life_pour_dry():
    n = 0.9
    bits = [(dice.uniform(0, 0.7) ** 1.1, decay(ring(dice.uniform(1500, 3800), GLASS, 0.06), 0.03), dice.uniform(0.1, 0.5)) for _ in range(46)]
    return mix(n, *bits, (0, shape(band(noise(0.7), 1200, 5000), 0.05, 0.3), 0.18))


def lab_life_pour_wet():
    n = 0.9
    blobs = [(dice.uniform(0, 0.6), decay(sine(slide(160 + 200 * dice.random(), 420, 0.07), 0.07), 0.05), dice.uniform(0.3, 0.8)) for _ in range(9)]
    return mix(n, *blobs, (0, shape(band(noise(0.6), 150, 1500), 0.05, 0.3), 0.3))


def loop_lab_life_simmer():
    n = 4.0
    bubbles = [(dice.uniform(0, n - 0.1), decay(sine(slide(240 + 260 * dice.random(), 620, 0.05), 0.05), 0.04), 0.2 + 0.3 * dice.random()) for _ in range(90)]
    return seamless(band(noise(n), 2500, 7000) * 0.12 + mix(n, *bubbles), 0.5)


def lab_life_tray():
    n = 0.8
    return mix(1.3, (0, shape(band(noise(n), 250, 2400) * (0.5 + 0.5 * np.sin(2 * np.pi * 26 * times(n))), 0.05, 0.1), 0.45), (0.8, _clunk(330, 0.3), 0.9), (0.92, ring(1760, [(1, 1, 0.35), (2.7, 0.3, 0.1)], 0.38), 0.4))


def lab_life_rubber():
    """Thick rubber gloves taking hold."""
    n = 0.45
    t = times(n)
    return shape(band(noise(n), 300, 1600) * (0.35 + 0.65 * np.clip(np.sin(2 * np.pi * (38 + 60 * t) * t), 0, 1)) * np.exp(-t * 5), 0.01, 0.1)


def loop_lab_life_object():
    """The thing in the glove box, noticing."""
    n = 6.0
    t = times(n)
    return seamless(sum(a * np.sin(2 * np.pi * f * t) * (0.6 + 0.4 * np.sin(2 * np.pi * r * t + f)) for f, a, r in ((110, 1, 1 / 3), (165, 0.6, 0.5), (220.5, 0.4, 1 / 6), (330, 0.25, 2 / 3), (554, 0.1, 5 / 6))) * 0.5, 0.6)


def lab_life_object_open():
    n = 3.4
    notes = [(0.13 * k, ring(p, [(1, 1, 1.4), (2.0, 0.3, 0.8), (3.01, 0.12, 0.4)], 2.2), 0.5) for k, p in enumerate((330, 440, 495, 660, 880, 990, 1320))]
    return mix(n, *notes, (0, shape(band(noise(1.2), 2500, 9000), 0.5, 0.6), 0.1))


def lab_life_object_shut():
    return mix(1.4, *[(0.08 * k, ring(p, [(1, 1, 0.7), (2.0, 0.3, 0.4)], 0.9), 0.5) for k, p in enumerate((990, 660, 495, 330))])


def lab_life_dig():
    n = 0.5
    return mix(n, (0, shape(band(noise(0.35), 250, 2600), 0.02, 0.2), 0.8), (0.24, shape(band(noise(0.22), 200, 1800), 0.02, 0.12), 0.7))


def lab_life_packet():
    n = 0.6
    seeds = [(dice.uniform(0.02, 0.45), decay(band(noise(0.02), 3000, 9000), 0.006), dice.uniform(0.3, 0.9)) for _ in range(24)]
    return mix(n, *seeds, (0, shape(band(noise(0.4), 2500, 8000), 0.03, 0.2), 0.14))


def lab_life_beam():
    """The scale's platform taking a weight, and the beam settling."""
    knocks = [(0.12 + 0.17 * k, _clunk(1250 - 40 * k, 0.12, 5000), 0.5 * 0.7 ** k) for k in range(6)]
    return mix(1.4, (0, _clunk(95, 0.4, 700), 1), *knocks)


def lab_life_rod():
    n = 0.5
    return mix(0.7, (0, shape(band(noise(n), 1800, 6000) * (0.5 + 0.5 * np.sin(2 * np.pi * 55 * times(n))), 0.03, 0.08), 0.4), (0.5, _clunk(900, 0.15, 5000), 0.6))


def lab_life_pencil():
    n = 0.4
    return shape(band(noise(n), 1800, 7000) * (0.4 + 0.6 * np.abs(np.sin(2 * np.pi * 6 * times(n)))), 0.02, 0.06) * 0.6


def loop_lab_life_shower():
    n = 4.0
    return seamless(band(noise(n), 400, 9000) * 0.6 + band(noise(n), 90, 500) * 0.5, 0.6)


def lab_life_chain():
    return mix(0.4, *[(0.03 * k + dice.uniform(0, 0.02), decay(ring(dice.uniform(2200, 4200), METAL, 0.06), 0.03), 0.5) for k in range(7)], (0.2, _clunk(420, 0.2), 0.7))


def lab_life_towel():
    n = 0.35
    return mix(0.42, (0, shape(band(noise(n), 1000, 7000) * np.linspace(0.4, 1, int(n * RATE)), 0.02, 0.03), 0.7), (0.3, decay(band(noise(0.1), 800, 8000), 0.03), 1))


def lab_life_soap():
    return shape(mix(0.7, *[(dice.uniform(0, 0.6), decay(sine(slide(500, 900 + 500 * dice.random(), 0.03), 0.03), 0.02), 0.4) for _ in range(26)], (0, band(noise(0.7), 1500, 5000), 0.12)), 0.05, 0.2)


def loop_lab_life_incubator():
    n = 4.0
    t = times(n)
    ticks = [(k * 0.5, decay(ring(1900 - 300 * (k % 2), WOOD, 0.05), 0.02), 0.35) for k in range(8)]
    return seamless(0.35 * np.sin(2 * np.pi * 60 * t) + 0.18 * np.sin(2 * np.pi * 120 * t + 1) + band(noise(n), 100, 600) * 0.18 + mix(n, *ticks), 0.25)


def loop_lab_life_tanks():
    n = 5.0
    bubbles = []
    for _ in range(75):
        p = 420 + 900 * dice.random()
        bubbles.append((dice.uniform(0, n - 0.1), decay(sine(slide(p, p * 1.5, 0.05), 0.05), 0.035), 0.15 + 0.35 * dice.random()))
    return seamless(mix(n, *bubbles) + band(noise(n), 200, 900) * 0.06, 0.4)


def lab_life_ball():
    return mix(0.3, (0, decay(sine(slide(210, 130, 0.2), 0.2), 0.09), 1), (0, decay(band(noise(0.05), 300, 1800), 0.02), 0.5))


def lab_life_tape():
    """A tape recorder's big key going down."""
    return mix(0.4, (0, _clunk(260, 0.2, 3000), 1), (0.07, _clunk(520, 0.12, 4000), 0.5))


def loop_lab_life_tape():
    n = 3.0
    t = times(n)
    return seamless(band(noise(n), 1500, 7000) * 0.22 + 0.06 * np.sin(2 * np.pi * 60 * t) + band(noise(n), 100, 400) * 0.12 * (1 + np.sin(2 * np.pi * t)), 0.4)


QUIET = {"loop_lab_life_tubes": 0.3, "loop_lab_life_tape": 0.3, "loop_lab_life_incubator": 0.4, "loop_lab_life_tanks": 0.5, "loop_lab_life_nine_sleep": 0.45}


def main():
    here = [name for name, made in globals().items() if callable(made) and getattr(made, "__module__", "") == "__main__" and name != "main" and name[0] != "_"]
    for name in here:
        if name in sys.argv[1:] or (len(sys.argv) == 1 and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), QUIET.get(name, 0.7))
            print("made", name)


if __name__ == "__main__":
    main()
