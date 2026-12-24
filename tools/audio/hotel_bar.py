#!/usr/bin/env python3
"""Makes the sounds of the hotel's bar and dining room.

  tools/audio/hotel_bar.py               Make whatever is missing
  tools/audio/hotel_bar.py hotel_match   Make these again
"""
import sys

from synth import *


def loop_hotel_shaker():
    beat = 1 / 7.0
    parts = []
    for i in range(14):
        at = i * beat + 0.02
        parts += [(at + dice.random() * 0.02, ring(dice.uniform(1500, 3400), GLASS, 0.12), 0.35) for _ in range(5)]
        parts += [(at, decay(band(noise(0.09), 500, 5000), 0.05), 1.0), (at, ring(980 if i % 2 else 860, METAL, 0.1), 0.3)]
    return seamless(mix(2.0 + 0.2, *parts), 0.2)


def hotel_clink():
    return room(mix(0.5, (0, ring(2650, GLASS, 0.45), 1), (0, decay(band(noise(0.02), 2000, 9000), 0.01), 0.4)), 0.3, 0.12)


def hotel_silver():
    return room(mix(1.3, (0, ring(1240, METAL, 0.9, 0.01), 0.8), (0.02, ring(1910, BELL, 1.0), 0.35), (0.09, ring(1260, METAL, 0.5), 0.35), (0, decay(band(noise(0.05), 1500, 7000), 0.03), 0.5)), 0.5, 0.2)


def hotel_match():
    scrape = shape(band(noise(0.34), 1800, 9000), 0.02, 0.06) * np.linspace(0.4, 1, int(0.34 * RATE))
    flare = decay(band(noise(1.0), 400, 6000), 0.55, 0.05)
    return mix(1.4, (0, scrape, 0.6), (0.3, flare, 1.0), (0.34, decay(band(noise(0.4), high=300), 0.25, 0.03), 1.5))


def hotel_snuff():
    return mix(0.5, (0, shape(band(noise(0.35), 300, 2500), 0.03, 0.25), 0.7), (0.06, decay(band(noise(0.2), 2500, 9000), 0.1), 0.3))


def hotel_cork():
    pop = decay(sine(slide(300, 900, 0.09, 0.5), 0.09), 0.06) + decay(band(noise(0.09), 300, 3000), 0.03) * 0.7
    fizz = decay(band(noise(1.6), 3000, 12000), 1.3, 0.05)
    return room(mix(1.8, (0, pop, 1.6), (0.05, fizz, 0.35)), 0.6, 0.3)


def hotel_microphone():
    thump = lambda: decay(sine(slide(150, 62, 0.3, 0.4), 0.3), 0.18) + decay(band(noise(0.3), 200, 1500), 0.03) * 0.5
    whine = shape(sine(1480, 0.9), 0.35, 0.5) * 0.06
    return room(mix(1.6, (0, thump(), 1), (0.24, thump(), 0.8), (0.5, whine, 1)), 1.6, 0.6, 2500)


def loop_hotel_fire():
    x = band(noise(9), 60, 420) * (0.8 + 1.2 * np.abs(band(noise(9), high=3)) * 20) * 0.7 + band(noise(9), 800, 4000) * 0.05
    for _ in range(70):
        at = dice.uniform(0, 8.7)
        x += mix(9, (at, decay(band(noise(0.06), dice.uniform(700, 2000), 7000), dice.uniform(0.006, 0.03)), dice.uniform(0.2, 1.3) ** 2))
    return seamless(x, 1.0)


def loop_hotel_static():
    x = band(noise(5), 600, 4200) * 0.35 * (0.8 + 0.4 * band(noise(5), high=4) * 12)
    x += band((dice.random(int(5 * RATE)) > 0.9996) * 1.0, 700, 5000) * 6
    return seamless(x, 0.6)


def loop_hotel_dance_band():
    """A slow tune of our own for clarinet, muted trumpet, strings, piano, bass and brushes, 32 bars at a stroll."""
    tempo, beats = 92, 128
    # Two bars of each: A (8 bars), A, B, A.
    A = [("F", 53, (65, 69, 72, 76)), ("Dm7", 50, (62, 65, 69, 72)), ("Gm7", 55, (62, 65, 70, 74)), ("C7", 48, (64, 67, 70, 74)),
         ("Am7", 57, (64, 67, 72, 76)), ("D7", 50, (66, 69, 72, 76)), ("Gm7", 55, (62, 65, 70, 74)), ("C7", 48, (64, 67, 70, 73))]
    B = [("Bb", 46, (62, 65, 69, 74)), ("Bbm", 46, (61, 65, 68, 73)), ("F", 53, (65, 69, 72, 76)), ("D7", 50, (66, 69, 72, 75)),
         ("G7", 55, (65, 71, 74, 77)), ("G7", 43, (65, 69, 71, 77)), ("C7", 48, (64, 70, 74, 77)), ("C7", 48, (64, 67, 70, 73))]
    tuneA = [(0, 72, 2.5), (2.5, 74, .5), (3, 76, 1), (4, 77, 2), (6, 74, 1.5), (7.5, 72, .5), (8, 70, 3), (11, 69, .5), (11.5, 67, .5), (12, 70, 3.5),
             (16, 72, 2), (18, 76, 1.5), (19.5, 72, .5), (20, 78, 2), (22, 76, 1), (23, 74, 1), (24, 74, 2.5), (26.5, 70, .5), (27, 67, 1), (28, 72, 3)]
    end = tuneA[:-5] + [(23, 74, 1), (24, 70, 1.5), (25.5, 69, .5), (26, 67, 2), (28, 65, 3.5)]
    tuneB = [(0, 77, 3), (3, 74, 1), (4, 73, 2), (6, 77, 2), (8, 76, 2.5), (10.5, 72, .5), (11, 69, 1), (12, 74, 3), (16, 71, 1.5), (17.5, 74, .5), (18, 77, 2), (20, 79, 1.5), (21.5, 77, .5), (22, 74, 2), (24, 76, 3), (28, 79, 1), (29, 77, 1), (30, 76, 1), (31, 74, 1)]
    form = [A, A, B, A]
    chords = [c for part in form for c in part]
    low, hands, pad, brushes = [], [], [], []
    for bar, (_, root, notes) in enumerate(chords):
        t = bar * 4
        root = root - 12 if root > 50 else root
        low += [(t, root, 1.7, .55), (t + 2, root + 7 if root < 45 else root - 5, 1.7, .45)]
        hands += [(t + b, n, .35, .16) for b in (1, 3) for n in notes]
        pad += [(t, n, 4, .16) for n in notes[:3]]
        for b in range(4):
            brushes += [(t + b, 0, .3, .5 if b % 2 else .28)] + ([(t + b + .5, 0, .1, .22)] if b % 2 else [])
    lead = lambda notes, at, loud: [(at + s, n, l * .96, loud) for s, n, l in notes]
    clar = lead(tuneA, 0, .5) + lead(end, 96, .5) + [(64 + s, n - 9 if n > 74 else n - 5, l * .9, .16) for s, n, l in tuneB if l >= 2]
    horn = lead(end, 32, .75) + lead(tuneB, 64, .75)
    def swept(_, seconds, loud): return brush(0.16, loud)
    total = [play(bass, low, tempo, beats), play(piano, hands, tempo, beats, .16), play(strings, pad, tempo, beats), play(clarinet, clar, tempo, beats, .16), play(muted_trumpet, horn, tempo, beats, .16), play(swept, brushes, tempo, beats, .16)]
    n = min(map(len, total))
    x = sum(p[:n] * w for p, w in zip(total, (.9, .8, .5, .55, .8, .35)))
    x = echo_loop(x, 1.4, 0.35, 3000)
    x = band(x, 210, 3600, 2) # Through a small old speaker.
    x = np.tanh(x / np.max(np.abs(x)) * 1.9)
    crackle = band((dice.random(n) > 0.99985) * 1.0, 700, 4500) * 2.2
    return x + crackle[:len(x)] + band(noise(len(x) / RATE + .01), 900, 4000)[:len(x)] * 0.012


if __name__ == "__main__":
    wanted = sys.argv[1:]
    for name, make in list(globals().items()):
        if name.startswith(("hotel_", "loop_hotel_")) and callable(make):
            if name in wanted or not wanted and not (OUT / f"{name}.ogg").exists():
                save(name, make(), quality=1 if "band" in name else 2)
                print(name, (OUT / f"{name}.ogg").stat().st_size // 1024, "KB")
