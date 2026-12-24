#!/usr/bin/env python3
"""Makes the sounds of the Moby Dick floor's wharf, chowder house and counting house. Name some to make only those again.

  tools/audio/moby_town.py [moby_town_pot ...]
"""
import sys

from synth import *

IRONY = [(1, 1, 0.5), (1.71, 0.7, 0.36), (2.63, 0.5, 0.26), (3.9, 0.35, 0.16), (5.6, 0.2, 0.09)]
HOLLOW = [(1, 1, 0.16), (2.1, 0.45, 0.08), (3.4, 0.2, 0.05)]


def thud(pitch, seconds=0.25, grit=0.4):
    return decay(sine(slide(pitch * 1.6, pitch, seconds, 0.3), seconds), seconds * 0.8) + decay(band(noise(seconds), 80, pitch * 9), seconds * 0.4) * grit


def crunch(seconds, low, high, grains, loud=1.0):
    out = silence(seconds)
    for _ in range(grains):
        at, s = dice.uniform(0, seconds * 0.8), dice.uniform(0.006, 0.03)
        out = mix(seconds, (0, out, 1), (at, decay(band(noise(s + 0.01), low, high), s), dice.uniform(0.2, 1) * loud))
    return out


def squeak(low, high, seconds, rough=26):
    """Wood or iron that sticks and slips."""
    t = times(seconds)
    f = low + (high - low) * np.sin(np.pi * t / seconds) ** 1.4 + 9 * np.sin(2 * np.pi * 7 * t)
    x = sum(sine(f * k, seconds, k) / k ** 1.1 for k in range(1, 7))
    return shape(x * (0.55 + 0.45 * np.sign(np.sin(2 * np.pi * np.cumsum(rough + rough * t / seconds) / RATE))) * np.sin(np.pi * t / seconds) ** 0.6, 0.02, 0.06)


def moby_town_ice_knock(): return mix(0.7, *[(i * 0.17, thud(210, 0.12, 0.3) + ring(1300, GLASS, 0.12)[: int(0.12 * RATE)] * 0.18, 1 - i * 0.15) for i in range(3)])
def moby_town_sip(): return mix(0.7, (0, shape(band(noise(0.3), 900, 4200) * slide(0.2, 1, 0.3), 0.03, 0.04), 0.5), (0.4, decay(sine(slide(330, 150, 0.12), 0.12), 0.09), 0.5))
def moby_town_beads(): return mix(0.8, *[(i * 0.05 + dice.uniform(0, 0.03), ring(dice.uniform(1900, 3100), WOOD, 0.1), dice.uniform(0.3, 1)) for i in range(11)])
def moby_town_board(): return room(thud(120, 0.3, 0.9) + mix(0.3, (0, ring(330, HOLLOW, 0.3), 0.8)), 0.4, 0.15)
def moby_town_pot(): return room(mix(1.1, (0, ring(98, [(1, 1, 0.7), (1.52, 0.6, 0.45), (2.3, 0.4, 0.25), (3.6, 0.2, 0.1)], 1.1), 1), (0, thud(75, 0.3, 0.7), 0.7)), 0.7, 0.2, 2500)
def moby_town_rattle(): return mix(0.8, *[(i * 0.07, ring(1500 * dice.uniform(0.9, 1.2), METAL, 0.25), 0.9 ** i * 0.6) for i in range(8)])
def moby_town_sign_0(): return mix(1.0, (0, squeak(410, 640, 0.42), 1), (0.52, squeak(360, 470, 0.34), 0.55))
def moby_town_sign_1(): return mix(1.1, (0, squeak(340, 520, 0.6, 19), 1))
def moby_town_throw(): return shape(band(noise(0.26), 500, 2600) * np.sin(np.pi * times(0.26) / 0.26) ** 2, 0.02, 0.05)
def moby_town_splat(): return mix(0.4, (0, thud(150, 0.12, 0.8), 0.8), (0.0, decay(band(noise(0.3), 900, 6500), 0.12), 0.8), (0.02, crunch(0.3, 1200, 5000, 14), 0.4))
def moby_town_pack(): return mix(0.95, *[(i * 0.24, shape(band(noise(0.18), 700, 3600) * (0.5 + 0.5 * np.sin(2 * np.pi * 95 * times(0.18))), 0.04, 0.08), 0.8) for i in range(3)], (0, crunch(0.9, 1500, 5200, 30), 0.35))
def moby_town_snap(): return mix(0.5, (0, decay(band(noise(0.05), 1500, 9000), 0.02), 1), (0.004, ring(2300, GLASS, 0.4), 0.5), (0.12, ring(3100, GLASS, 0.3), 0.18))
def moby_town_knock(): return room(mix(0.75, *[(t, thud(135, 0.16, 0.7) + ring(290, HOLLOW, 0.16), 1) for t in (0, 0.19, 0.4)]), 0.4, 0.15)
def moby_town_nib(): return shape(band(noise(0.07), 2500, 7500) * slide(1, 0.3, 0.07), 0.004, 0.03)
def moby_town_flourish(): return mix(1.3, *[(t, shape(band(noise(s), 2200, 7000) * (0.6 + 0.4 * np.sin(2 * np.pi * 24 * times(s))), 0.02, 0.05), l) for t, s, l in ((0, 0.22, 0.7), (0.26, 0.16, 0.8), (0.45, 0.3, 0.9), (0.82, 0.38, 1))])
def moby_town_chalk(): return mix(1.1, *[(i * 0.17 + dice.uniform(0, 0.03), shape(band(noise(0.11), 1700, 5200) * (0.5 + 0.5 * np.sin(2 * np.pi * 210 * times(0.11))), 0.004, 0.04), dice.uniform(0.6, 1)) for i in range(6)])
def moby_town_letter(): return mix(0.6, (0, shape(band(noise(0.28), 1200, 6500) * slide(0.3, 1, 0.28), 0.05, 0.05), 0.5), (0.4, thud(170, 0.12, 0.9), 0.4))
def moby_town_heave(): return mix(1.1, (0, squeak(150, 210, 0.5, 15), 0.5), (0.45, thud(95, 0.3, 0.9), 0.9), (0.6, ring(420, HOLLOW, 0.2), 0.3))
def moby_town_thump(): return room(mix(0.5, (0, thud(72, 0.36, 0.7), 1), (0.03, ring(180, HOLLOW, 0.3), 0.5)), 0.4, 0.15)
def moby_town_plunge(): return room(mix(1.6, (0, thud(62, 0.5, 0.6), 0.9), (0.03, shape(band(noise(0.9), 300, 4800) * np.exp(-times(0.9) * 4), 0.02, 0.1), 0.7), *[(0.3 + i * 0.09, decay(sine(slide(280, 620 + i * 40, 0.08), 0.08), 0.06), 0.3 * 0.9 ** i) for i in range(9)]), 0.6, 0.2)
def moby_town_rub(): return mix(1.3, *[(i * 0.2, shape(band(noise(0.17), 600, 3000), 0.06, 0.07), 0.7) for i in range(6)])
def moby_town_paper(): return crunch(0.55, 1600, 7500, 42)
def moby_town_nut(): return mix(0.6, (0, decay(band(noise(0.05), 900, 6000), 0.025), 1), (0.12, crunch(0.4, 500, 2400, 12), 0.5))
def moby_town_pump(): return room(mix(1.0, (0, squeak(260, 390, 0.36, 21), 0.6), (0.34, ring(210, IRONY, 0.5), 0.5), (0.36, thud(100, 0.25, 0.8), 0.7), (0.4, shape(band(noise(0.4), 200, 1500) * slide(1, 0.1, 0.4), 0.05, 0.1), 0.35)), 0.4, 0.12)
def moby_town_stir(): return mix(1.4, (0, shape(band(noise(1.3), 180, 900) * (0.6 + 0.4 * np.sin(2 * np.pi * 1.5 * times(1.3))), 0.2, 0.3), 0.7), *[(0.2 + i * 0.4, ring(640, IRONY, 0.3), 0.2) for i in range(3)])
def moby_town_ladle(): return mix(1.1, (0, shape(band(noise(0.3), 250, 1600), 0.05, 0.1), 0.5), (0.42, shape(band(noise(0.45), 300, 2400) * (0.6 + 0.4 * noise(0.45)), 0.04, 0.12), 0.7), *[(0.5 + i * 0.06, decay(sine(slide(420, 250, 0.05), 0.05), 0.04), 0.35) for i in range(5)], (0.95, ring(720, IRONY, 0.15), 0.25))
def moby_town_hiss(): return shape(band(noise(1.3), 1800, 9000) * np.exp(-times(1.3) * 2.6), 0.02, 0.2)
def moby_town_spoon(): return mix(0.75, (0, ring(1750, [(1, 1, 0.09), (2.4, 0.5, 0.05), (4.1, 0.2, 0.03)], 0.2), 0.4), (0.2, shape(band(noise(0.22), 700, 3200) * slide(0.3, 1, 0.22), 0.03, 0.03), 0.45), (0.52, decay(sine(slide(240, 130, 0.1), 0.1), 0.08), 0.4))
def moby_town_bowl(): return mix(0.4, (0, ring(980, [(1, 1, 0.13), (2.3, 0.6, 0.08), (3.8, 0.3, 0.04)], 0.35), 1), (0.05, ring(1040, [(1, 1, 0.1), (2.3, 0.5, 0.06)], 0.25), 0.5))
def moby_town_pestle(): return mix(0.4, (0, thud(180, 0.14, 0.8), 0.9), (0, ring(820, [(1, 1, 0.12), (2.2, 0.4, 0.06)], 0.3), 0.35), (0.01, crunch(0.25, 900, 5000, 12), 0.6))
def moby_town_chop(): return mix(0.25, (0, thud(210, 0.12, 0.8), 1), (0, decay(band(noise(0.03), 2500, 8000), 0.015), 0.5))
def moby_town_shake(): return mix(0.8, *[(i * 0.16, shape(band(noise(0.08), 3500, 9500), 0.01, 0.05), 0.8) for i in range(4)])
def moby_town_tip(): return mix(0.8, (0, crunch(0.7, 700, 4200, 34), 0.8), *[(0.1 + i * 0.07, thud(dice.uniform(190, 300), 0.08, 0.5), 0.4) for i in range(6)])
def moby_town_iron(): return mix(0.9, (0, ring(560, IRONY, 0.8), 0.7), (0.06, thud(140, 0.2, 0.8), 0.6), (0.2, ring(690, IRONY, 0.5), 0.3))
def moby_town_screw(): return mix(2.1, (0, squeak(190, 260, 0.95, 17), 0.6), (0.98, thud(85, 0.3, 0.8), 1), (1.35, squeak(210, 250, 0.6, 22), 0.4))
def moby_town_safe_open(): return room(mix(1.3, (0, ring(330, IRONY, 0.5), 0.5), (0.08, thud(110, 0.2, 0.7), 0.7), (0.3, squeak(110, 160, 0.7, 12), 0.5)), 0.5, 0.15)
def moby_town_safe_shut(): return room(mix(1.2, (0, squeak(120, 150, 0.45, 12), 0.4), (0.55, thud(58, 0.45, 0.7), 1), (0.56, ring(260, IRONY, 0.6), 0.5)), 0.6, 0.18)
def moby_town_coins(): return mix(1.1, *[(i * 0.085 + dice.uniform(0, 0.03), ring(dice.uniform(2600, 3900), METAL, 0.22), dice.uniform(0.3, 0.8)) for i in range(11)])


def loop_moby_town_scratch():
    out = silence(4.2)
    at = 0.0
    while at < 4.0: # Short strokes in words, with a lift between
        for _ in range(dice.integers(4, 9)):
            s = dice.uniform(0.04, 0.1)
            out = mix(4.2, (0, out, 1), (at, shape(band(noise(s), 2300, 7200), 0.008, 0.02), dice.uniform(0.4, 1)))
            at += s + 0.012
        at += dice.uniform(0.1, 0.22)
    return seamless(out, 0.2)


def loop_moby_town_wheel():
    out = band(noise(3.4), 60, 420) * 0.35
    for i in range(4):
        out = mix(3.4, (0, out, 1), (0.2 + i * 0.8, squeak(520, 760, 0.26, 33), 0.4), *[(0.1 + i * 0.8 + dice.uniform(0, 0.7), thud(110, 0.1, 0.8), 0.35) for _ in range(3)])
    return seamless(out, 0.2)


def loop_moby_town_fire():
    out = band(noise(7), 60, 500) * 0.25 * (1 + 0.4 * np.sin(2 * np.pi * 0.4 * times(7)))
    out = mix(7, (0, out, 1), *[(dice.uniform(0, 6.8), decay(band(noise(0.04), 900, 7000), dice.uniform(0.004, 0.02)), dice.uniform(0.2, 1)) for _ in range(75)])
    return seamless(out, 1.0)


def loop_moby_town_boil():
    out = band(noise(5), 120, 600) * 0.12
    return seamless(mix(5, (0, out, 1), *[(dice.uniform(0, 4.8), decay(sine(slide(f := dice.uniform(120, 330), f * 1.7, 0.09), 0.09), 0.07), dice.uniform(0.2, 0.8)) for _ in range(85)]), 0.6)


def loop_moby_town_water():
    x = band(noise(3), 500, 5200) * 0.5
    return seamless(mix(3, (0, x, 1), *[(dice.uniform(0, 2.9), decay(sine(slide(f := dice.uniform(380, 900), f * 1.5, 0.05), 0.05), 0.04), 0.5) for _ in range(70)]), 0.5)


def loop_moby_town_ratchet():
    return seamless(mix(1.7, *[(i * 0.1, decay(band(noise(0.04), 900, 5000), 0.015), 0.8) for i in range(16)], *[(i * 0.1, ring(640 + 30 * (i % 2), METAL, 0.12), 0.35) for i in range(16)], (0, squeak(120, 150, 1.6, 10), 0.18)), 0.1)


def loop_moby_town_globe():
    return seamless(band(noise(2.4), 200, 1400) * 0.4 * (0.75 + 0.25 * np.sin(2 * np.pi * 2.5 * times(2.4))), 0.4)


def loop_moby_town_jolly():
    """A crowd that is having a better time, through a shut door: voices, tinkling glasses, a fiddle."""
    long = 6.0
    out = silence(long)
    for _ in range(60): # Voices, as vowels without words
        s, f = dice.uniform(0.15, 0.4), dice.uniform(105, 260)
        x = sum(sine(f * k * slide(1, dice.uniform(0.85, 1.15), s), s) / k for k in range(1, 9))
        out = mix(long, (0, out, 1), (dice.uniform(0, long - 0.4), shape(band(x, 350, dice.uniform(700, 1500)), 0.04, 0.08), 0.3))
    for _ in range(4): # Laughter
        at, f = dice.uniform(0, long - 1.3), dice.uniform(180, 300)
        out = mix(long, (0, out, 1), *[(at + i * 0.15, shape(band(sum(sine(f * (1 - i * 0.03) * k, 0.1) / k for k in range(1, 8)), 400, 1800), 0.02, 0.04), 0.6 * 0.9 ** i) for i in range(7)])
    out = mix(long, (0, out, 1), *[(dice.uniform(0, long - 0.4), ring(dice.uniform(2200, 3400), GLASS, 0.4), 0.5) for _ in range(12)])
    return seamless(band(room(out, 0.9, 0.5, 2500, tail=False), 120, 1500), 0.8)


# The College Hornpipe (Sailor’s Hornpipe), traditional, in print by 1797.


def hornpipe():
    """Two strains of eight bars in 2/4, written out in B flat."""
    a = "Bb5 A5 | Bb5 . Bb4 . Bb4 . Bb5 A5 | G5 F5 G5 A5 F5 . Eb5 D5 | C5 D5 Eb5 D5 C5 Bb4 A4 G4 | F4 . D5 . D5 . Bb5 A5 | Bb5 . Bb4 . Bb4 . Bb5 A5 | G5 F5 G5 A5 F5 . Eb5 D5 | C5 D5 Eb5 C5 A4 Bb4 C5 A4 | Bb4 . Bb4 . Bb4 ."
    b = "A4 Bb4 | C5 A4 F4 A4 C5 A4 C5 . | D5 Bb4 F4 Bb4 D5 Bb4 D5 . | Eb5 C5 A4 C5 Eb5 C5 Eb5 . | F5 E5 F5 G5 F5 Eb5 D5 C5 | Bb4 . D5 F5 Bb5 . A5 . | G5 F5 G5 A5 F5 . Eb5 D5 | C5 D5 Eb5 C5 A4 Bb4 C5 A4 | Bb4 . Bb4 . Bb4 ."
    names = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
    notes, at = [], 0
    for strain in (a, a, b, b):
        for word in strain.replace("|", " ").split():
            if word == ".":
                notes[-1][2] += 1
            else:
                notes.append([at, names[word[0]] + (-1 if "b" in word[1:] else 0) + 12 * (int(word[-1]) + 1), 1])
            at += 1
    return notes, at


def loop_moby_town_organ():
    notes, long = hornpipe()
    step = 0.128
    pipe = lambda note, s: shape(sum(np.sin(2 * np.pi * hertz(note) * k * times(s) * (1 + 0.0012 * np.sin(2 * np.pi * 5.5 * times(s)))) * w for k, w in ((1, 1), (2, 0.42), (3, 0.3), (4, 0.12), (5, 0.1))) + band(noise(s), 1500, 5000) * 0.03, 0.012, 0.03)
    total = long * step
    out = silence(total + 0.5)
    for at, note, n in notes:
        for up, loud in ((0, 0.6), (12, 0.2)):
            x = pipe(note + up, max(0.09, n * step * 0.9))
            i = int(at * step * RATE); out[i:i + len(x)] += x * loud
    bass = {0: 46, 1: 46, 2: 41, 3: 41, 4: 46, 5: 46, 6: 41, 7: 46}
    for i in range(long // 4): # Oom and pah
        root = bass[(i // 2) % 8]
        for note, loud in (((root, 0.5),) if i % 2 == 0 else ((root + 16, 0.2), (root + 19, 0.2), (root + 24, 0.17))):
            x = pipe(note, step * 1.6)
            k = int(i * 4 * step * RATE); out[k:k + len(x)] += x * loud
            k = int((i * 4 + 2) * step * RATE); y = pipe(note, step * 1.2) * 0.55; out[k:k + len(y)] += y * loud
    out = out[: int(total * RATE)]
    return band(out * (1 + 0.05 * np.sin(2 * np.pi * 1.3 * times(total)[: len(out)])), 130, 6500)


def main():
    makers = {k: f for k, f in globals().items() if k.startswith(("moby_town_", "loop_moby_town_")) and callable(f)}
    for name in sys.argv[1:] or makers:
        x = makers[name]()
        long = name.startswith("loop_")
        save(name, x, 0.6 if long else 0.75, 2 if name.endswith("organ") else 1)


main()
