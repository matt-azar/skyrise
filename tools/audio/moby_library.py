#!/usr/bin/env python3
"""Makes the sounds of the Pequod's library: tools/audio/moby_library.py

The whales are synthesized from what is known of their voices: the sperm whale's click,
which is several pulses a few milliseconds apart as it echoes inside the head, and codas of
five; the humpback's long sliding notes, sung in phrases; the right whale's rising call.
"""
import numpy as np
from synth import RATE, band, decay, dice, mix, noise, ring, room, save, seamless, shape, silence, sine, slide, times, WOOD, GLASS


def sea(seconds, level=0.05):
    """The hull's own noise: water going by, and a ship's timbers."""
    x = band(noise(seconds), 40, 320) * 1.0 + band(noise(seconds), 300, 1200) * 0.12
    swell = 1 + 0.4 * np.sin(2 * np.pi * times(seconds) / 5.3)
    return x * swell / np.max(np.abs(x)) * level


def deep(x, seconds=2.6, wet=0.5):
    """The echo of a great deal of water."""
    return room(x, seconds, wet, 1800)


def click(size=1.0):
    out = silence(0.05)
    for i, loud in enumerate((1, 0.62, 0.34, 0.16)): # The head's length sets the time between pulses.
        pulse = decay(band(noise(0.006), 1800, 9000, 3), 0.0022, 0.0002)
        at = int(i * 0.0062 * size * RATE)
        out[at:at + len(pulse)] += pulse / np.max(np.abs(pulse)) * loud
    return out + decay(sine(420, 0.05), 0.012, 0.0005) * 0.25


def sperm():
    length = 24.0
    parts = [(0, sea(length), 1)]
    t = 0.3
    while t < 9.4: # Searching the dark, about twice a second
        parts.append((t, click(), 0.6 + 0.2 * np.sin(t)))
        t += 0.52 + dice.uniform(-0.02, 0.02)
    gaps = 0.3
    for step in range(26): # A creak: he has found something.
        parts.append((t, click(0.9), 0.4))
        t += gaps
        gaps = max(gaps * 0.82, 0.028)
    t += 1.6
    for coda, loud in (((0, 0.2, 0.4, 0.6, 0.8), 0.9), ((0, 0.19, 0.38, 0.57, 0.76), 0.35), ((0, 0.35, 0.7, 0.86, 1.02), 0.9), ((0, 0.34, 0.68, 0.85, 1.01), 0.35)):
        for beat in coda: # Two whales talk in codas, and the far one repeats.
            parts.append((t + beat, click(1.1 if loud > 0.5 else 0.8), loud))
        t += 1.75
    x = mix(length + 1.5, *parts)
    x = x + room(x, 1.8, 0.35, 5000, tail=False) * 0.5
    save("loop_moby_library_sperm", seamless(x, 1.5), 0.6)


def moan(start, end, seconds, bright=5, wobble=0.0, curve=1.0):
    pitch = slide(start, end, seconds, curve) * (1 + wobble * np.sin(2 * np.pi * 5.5 * times(seconds)))
    x = sum(sine(pitch * k, seconds, dice.uniform(0, 6)) / k ** (1.1 + 4 / bright) for k in range(1, bright + 1))
    return shape(x, 0.09, 0.22)


def humpback():
    length = 34.0
    phrase = [(0.0, 180, 420, 1.7, 0.7), (2.1, 430, 300, 1.2, 1.4), (3.7, 180, 440, 1.6, 0.7), (5.8, 450, 290, 1.3, 1.4)]
    answer = [(0.0, 760, 1050, 0.55, 1), (0.85, 760, 1080, 0.5, 1), (1.6, 700, 420, 1.4, 1.6), (3.6, 95, 78, 2.1, 1), (6.2, 620, 900, 0.7, 0.6)]
    parts = [(0, sea(length + 2), 1)]
    for at, notes in ((0.6, phrase), (8.4, phrase), (16.4, answer), (24.6, phrase)):
        for t, a, b, long, bend in notes:
            jitter = dice.uniform(0.98, 1.02)
            parts.append((at + t, moan(a * jitter, b * jitter, long, 7, 0.012, bend), 0.42))
    x = mix(length + 2, *parts)
    x = x + deep(x, 3.4, 1.0)[: len(x)] * 0.55
    save("loop_moby_library_humpback", seamless(x, 2.0), 0.6)


def right():
    length = 20.0
    parts = [(0, sea(length + 1.5), 1.2)]
    for at, low, high, loud in ((1.0, 82, 190, 0.8), (3.6, 78, 170, 0.35), (7.4, 85, 200, 0.8), (9.0, 80, 180, 0.3), (13.6, 90, 210, 0.8), (16.6, 76, 160, 0.3)):
        parts.append((at, moan(low, high, 1.15, 6, 0.004, 1.7), loud))
    # A gunshot, which is what whalemen would have called it too.
    parts.append((11.6, decay(band(noise(0.4), 60, 1400), 0.12, 0.001), 0.7))
    x = mix(length + 1.5, *parts)
    x = x + deep(x, 2.6, 1.0)[: len(x)] * 0.45
    save("loop_moby_library_right", seamless(x, 1.5), 0.6)


def ship():
    length = 18.0
    parts = [(0, sea(length + 2, 0.4), 1)]
    for at in (2.2, 7.1, 11.8, 15.4):
        groan = moan(dice.uniform(95, 130), dice.uniform(70, 90), dice.uniform(0.9, 1.6), 9, 0.05)
        rub = band(noise(len(groan) / RATE), 300, 1500)[: len(groan)] * np.abs(groan) * 0.4
        parts.append((at, groan * 0.5 + rub, 0.22))
    parts.append((9.6, decay(ring(700, WOOD, 0.2), 0.1), 0.25)) # Somebody drops something, on another deck.
    x = mix(length + 2, *parts)
    save("loop_moby_library_hull", seamless(room(x, 0.9, 0.2, 2000, tail=False), 2.0), 0.4)


def far():
    """Something very large and very far off. One note, and then it waits."""
    length = 26.0
    parts = [(0, sea(length + 2, 0.12), 1)]
    for at, a, b, long in ((3.0, 52, 50, 6.0), (15.0, 52, 47, 4.6)):
        x = moan(a, b, long, 9, 0.006)
        parts.append((at, shape(x, 1.6, 2.4), 0.8))
    x = mix(length + 2, *parts)
    x = x + deep(x, 4.0, 1.0)[: len(x)] * 0.7
    save("loop_moby_library_far", seamless(x, 2.0), 0.55)


def small():
    # A drawer full of cards, on wood
    slidey = band(noise(0.42), 250, 2600) * np.sin(np.linspace(0, np.pi, int(0.42 * RATE))) ** 0.7
    stop = decay(ring(190, WOOD, 0.25), 0.12)
    save("moby_library_drawer", mix(0.75, (0, slidey, 0.35), (0.4, stop, 0.9), (0.42, decay(band(noise(0.1), 900, 4000), 0.03), 0.2)), 0.55)
    # One card behind another
    save("moby_library_card", mix(0.2, (0, decay(band(noise(0.09), 1400, 7000), 0.035, 0.004), 1), (0.06, decay(band(noise(0.05), 600, 3000), 0.02), 0.5)), 0.4)
    # A volume goes home on its shelf
    push = band(noise(0.3), 180, 1500) * np.linspace(0.2, 1, int(0.3 * RATE))
    save("moby_library_shelve", mix(0.8, (0, push, 0.3), (0.28, decay(ring(120, WOOD, 0.4), 0.2), 1), (0.29, decay(band(noise(0.2), 100, 900), 0.06), 0.7)), 0.6)
    # And comes out again by itself
    pull = band(noise(0.5), 200, 1300) * np.linspace(0.6, 0.1, int(0.5 * RATE))
    save("moby_library_refuse", mix(0.9, (0, decay(ring(150, WOOD, 0.3), 0.12), 0.5), (0.05, pull, 0.6), (0.52, decay(ring(98, WOOD, 0.3), 0.16), 0.6)), 0.5)
    # A handkerchief over old leather
    wipe = lambda s: shape(band(noise(s), 700, 5200), s * 0.4, s * 0.5)
    save("moby_library_dust", mix(0.85, (0, wipe(0.26), 0.8), (0.27, wipe(0.24), 0.9), (0.52, wipe(0.3), 0.6)), 0.35)
    # The globe rolls in its ring
    t = times(2.6)
    roll = band(noise(2.6), 120, 900) * np.exp(-t * 1.1) * (1 + 0.5 * np.sin(2 * np.pi * np.cumsum(9 * np.exp(-t * 0.8)) / RATE))
    save("moby_library_globe", shape(roll, 0.04, 0.4), 0.4)
    # Ladder on its rail
    rolling = band(noise(1.1), 90, 700) * np.sin(np.linspace(0, np.pi, int(1.1 * RATE))) ** 0.5
    save("moby_library_ladder", mix(1.4, (0, rolling, 0.7), *[(0.1 * i + 0.05, decay(ring(330 + 20 * (i % 3), WOOD, 0.1), 0.05), 0.12) for i in range(10)], (1.08, decay(ring(210, WOOD, 0.3), 0.1), 0.5)), 0.45)
    # Clockwork: a crank with a ratchet, and a wooden jaw
    crank = mix(1.5, *[(0.085 * i, decay(ring(1500 + 90 * (i % 2), [(1, 1, 0.02), (2.3, 0.5, 0.01)], 0.05), 0.03), 0.6) for i in range(16)], (0, band(noise(1.4), 200, 800), 0.06))
    save("moby_library_crank", crank, 0.4)
    save("moby_library_jaw", mix(0.6, (0, decay(ring(160, WOOD, 0.4), 0.16), 1), (0.012, decay(ring(340, WOOD, 0.3), 0.07), 0.6), (0.11, decay(ring(150, WOOD, 0.3), 0.1), 0.3)), 0.6)
    # A thumb along the edge of a plate of baleen
    comb = mix(1.1, *[(0.012 * i ** 1.08, decay(ring(620 + i * 7, [(1, 1, 0.05), (2.8, 0.4, 0.02)], 0.09), 0.05), 0.4 + 0.3 * dice.random()) for i in range(52)])
    save("moby_library_baleen", room(comb, 0.3, 0.12), 0.45)
    # A knuckle on ivory
    save("moby_library_ivory", ring(1150, [(1, 1, 0.05), (2.4, 0.6, 0.03), (4.4, 0.3, 0.015)], 0.25), 0.5)
    # A clock that goes as long as it is wound
    save("moby_library_tick", mix(0.12, (0, decay(ring(2100, [(1, 1, 0.012), (1.7, 0.7, 0.01), (3.1, 0.4, 0.006)], 0.06), 0.03), 1), (0.012, decay(ring(900, WOOD, 0.06), 0.03), 0.5)), 0.3)
    save("moby_library_wind", mix(1.7, *[(0.07 * i + (0.35 if i > 9 else 0), decay(ring(1250 + 60 * (i % 2), [(1, 1, 0.02), (2.2, 0.5, 0.01)], 0.05), 0.03), 0.6) for i in range(19)]), 0.4)
    # Something poured, very small
    drops = [(0.035 * i + dice.uniform(0, 0.02), decay(sine(slide(500 + 14 * i + dice.uniform(0, 200), 900 + 16 * i, 0.05), 0.05), 0.025), 0.5) for i in range(34)]
    save("moby_library_pour", mix(1.7, *drops, (0, shape(band(noise(1.25), 800, 5000), 0.1, 0.3), 0.07), (1.4, decay(ring(2400, GLASS, 0.25), 0.2), 0.25)), 0.35)
    # The horn swings on its bracket
    save("moby_library_horn", mix(0.7, (0, moan(230, 180, 0.45, 9, 0.08), 0.3), (0, band(noise(0.45), 500, 2500), 0.12), (0.42, decay(ring(520, [(1, 1, 0.1), (2.3, 0.4, 0.06)], 0.25), 0.12), 0.4)), 0.35)


if __name__ == "__main__":
    for make in (sperm, humpback, right, ship, far, small):
        make()
