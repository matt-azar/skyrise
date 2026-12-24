#!/usr/bin/env python3
"""Makes the sounds of the white room's capsule and space suit in art/sounds.

  tools/audio/white_room_capsule.py          Make whatever is missing
  tools/audio/white_room_capsule.py NAME     Make these again

The song is the second chorus of data/music/daisy_bell.json (Harry Dacre, 1892, public
domain) in four parts that play together, so that parts can drop out: a singer made of
formants who knows only vowels, a second voice, a small reed band and a ticking box.
"""
import json
import sys

from synth import *

BEGIN, LONG = 32.64, 35.2 # Of the song, in seconds.
VOWELS = {"a": (760, 1180, 2550), "o": (480, 860, 2450), "u": (340, 900, 2300), "e": (430, 1900, 2600), "i": (300, 2200, 3000)}
P = "white_room_capsule_"


def tune():
    notes = json.loads((OUT.parent.parent / "data/music/daisy_bell.json").read_text())["notes"]
    return [(start - BEGIN, length, note, loud) for start, length, note, loud in notes if start >= BEGIN - 0.001]


def melody():
    """The top line without its octave doubling."""
    return sorted(n for n in tune() if n[2] >= 67 and n[3] >= 0.55 and not (n[0] > 32 and n[2] < 72 or n[2] == 76 and n[0] > 32))


def sung(note, seconds, vowel, before=None, breath=0.03):
    """One note from a plain singing machine: buzz through three resonances."""
    n = int(seconds * RATE)
    f = np.full(n, hertz(note))
    if before is not None:
        glide = int(min(0.07, seconds / 3) * RATE)
        f[:glide] = np.linspace(hertz(before), hertz(note), glide)
    t = np.arange(n) / RATE
    f *= 1 + 0.007 * np.sin(2 * np.pi * 5.1 * t) * np.clip((t - 0.25) / 0.4, 0, 1)
    phase = np.cumsum(f) / RATE
    x = sum(np.sin(2 * np.pi * k * phase) / k for k in range(1, 26) if k * hertz(note) < 7000)
    x = x + noise(seconds + 0.001)[:n] * breath
    out = sum(band(x, c * 0.9, c * 1.1) * w for c, w in zip(VOWELS[vowel], (1.0, 0.7, 0.35))) + x * 0.05
    return shape(out, min(0.03, seconds / 4), min(0.06, seconds / 4))


def singer(shift, vowels, loud):
    out = silence(LONG)
    last = None
    for i, (start, length, note, _) in enumerate(melody()):
        out += mix(LONG, (start, sung(note + shift(start, note), length * 0.97, vowels[i % len(vowels)], last), loud))
        last = note + shift(start, note)
    return out


def white_room_capsule_song_voice():
    return room(singer(lambda _start, _note: -12, "auoaeuoaiu", 1.0), 0.5, 0.18, 4500, tail=False)


def white_room_capsule_song_second():
    """A third or so below, always on a note of C, F or G."""
    under = {67: 64, 69: 65, 71: 67, 72: 67, 74: 71, 76: 72, 77: 74, 79: 76}
    in_d = {69: 66, 71: 66, 72: 69, 74: 69, 76: 72} # Where the band plays D7.
    return room(singer(lambda start, note: (in_d if 12.2 < start < 14.2 else under).get(note, note - 5) - note - 12, "uoou", 1.0), 0.5, 0.18, 3500, tail=False)


def white_room_capsule_song_band():
    out = silence(LONG)
    for start, length, note, loud in tune():
        if note < 48:
            out += mix(LONG, (start, bass(note, length + 0.35, loud), 1.5))
        elif note <= 62:
            out += mix(LONG, (start, organ(note, length * 0.55, loud), 0.55))
    return room(out, 0.6, 0.15, tail=False)


def white_room_capsule_song_tick():
    out = silence(LONG)
    for start in sorted({n[0] for n in tune() if n[2] <= 55 and n[0] < 32}):
        strong = abs(start / 1.02 - round(start / 1.02)) < 0.03
        out += mix(LONG, (start, ring(1500 if strong else 2300, WOOD, 0.15), 1.0 if strong else 0.45), (start, brush(0.05), 0.4))
    return out


def breath_in(seconds):
    return band(noise(seconds), 700, 3400) * np.sin(np.linspace(0, np.pi, int(seconds * RATE))) ** 1.4


def loop_white_room_capsule_helmet():
    """Breathing in a small round space, 5 seconds each time, and a valve."""
    out = silence(15)
    for i in range(3):
        fall = band(noise(1.9), 250, 1500) * np.sin(np.linspace(0, np.pi, int(1.9 * RATE)) ** 0.85) ** 1.3
        out += mix(15, (0.1 + i * 5, breath_in(1.5) , 0.55), (1.9 + i * 5, fall, 0.9), (1.78 + i * 5, ring(900, WOOD, 0.1), 0.12), (3.95 + i * 5, ring(620, WOOD, 0.1), 0.08))
    hiss = band(noise(15), 2500, 6000) * 0.035
    return seamless(np.concatenate([room(out, 0.12, 0.5, tail=False) + hiss, silence(0.2)]), 0.2)


def loop_white_room_capsule_carrier():
    """A carrier wave that swells and sinks like somebody asleep."""
    t = times(14)
    swell = 0.5 - 0.5 * np.cos(2 * np.pi * t / 4.666667)
    tone = np.sin(2 * np.pi * 420 * t + 1.6 * np.sin(2 * np.pi * t / 4.666667)) * (0.1 + 0.25 * swell)
    hush = band(noise(14), 500, 2600) * swell ** 1.5 * 0.9
    return tone + hush + band(noise(14), 1500, 5000) * 0.05


def loop_white_room_capsule_table():
    """Dinner for one, over a poor line. Nobody speaks."""
    out = silence(24)
    for start, high in ((0.8, 3100), (1.5, 2900), (2.0, 3150), (6.4, 3000), (7.0, 2850), (11.2, 3100), (15.1, 2950), (15.6, 3050), (16.1, 3120), (20.6, 2900)):
        out += mix(24, (start, ring(high * 0.62, METAL, 0.35), 0.35), (start, ring(high, GLASS, 0.25), 0.25)) # A fork on china.
    for start in (3.2, 12.3, 17.4):
        scrape = band(noise(0.4), 2400, 5200) * np.abs(np.sin(np.linspace(0, 9, int(0.4 * RATE)))) * 0.22
        out += mix(24, (start, shape(scrape, 0.05, 0.1), 1.0))
    out += mix(24, (4.8, ring(1240, GLASS, 0.9), 0.5), (9.3, ring(1240, GLASS, 0.9), 0.4), (9.2, ring(180, WOOD, 0.2), 0.8))
    for i in range(9): # Water poured into a glass.
        out += mix(24, (18.6 + i * 0.13, shape(sine(slide(420 + 40 * i, 700 + 60 * i, 0.09), 0.09), 0.01, 0.04), 0.13))
    out += mix(24, (13.7, ring(95, WOOD, 0.4), 0.9), (22.2, band(noise(0.7), 300, 1500) * np.sin(np.linspace(0, np.pi, int(0.7 * RATE))), 0.25))
    return band(room(out, 1.6, 0.5, tail=False), 350, 3600) + band(noise(24), 1200, 3500) * 0.03


def loop_white_room_capsule_static():
    return seamless(band(noise(7), 900, 5200) * (0.6 + 0.4 * band(noise(7), None, 5) * 30).clip(0.2, 1.2) + (dice.random(7 * RATE) > 0.9998) * 2.0, 1.0)


def loop_white_room_capsule_hum():
    """A small fan and a transformer."""
    t = times(6)
    x = np.sin(2 * np.pi * 120 * t) + 0.5 * np.sin(2 * np.pi * 240 * t + 1) + 0.14 * np.sin(2 * np.pi * 710 * t)
    return seamless(x * 0.35 + band(noise(6), 180, 1100) * 0.9, 1.0)


def hiss(seconds, high, rising):
    n = int(seconds * RATE)
    env = np.minimum(np.arange(n) / (0.06 * RATE), 1) * np.linspace(1, 0, n) ** (0.6 if rising else 1.3)
    return band(noise(seconds + 0.001)[:n], 1200, high) * env


def white_room_capsule_air_in():
    return mix(1.5, (0, ring(300, METAL, 0.3), 0.25), (0.05, hiss(1.3, 7000, True), 1.0))


def white_room_capsule_air_out():
    return mix(2.0, (0, ring(240, METAL, 0.3), 0.3), (0.04, hiss(1.9, 9500, False), 1.0))


def white_room_capsule_hatch_open():
    return room(mix(1.5, (0, ring(210, METAL, 0.5), 0.8), (0.12, hiss(0.7, 5000, False), 0.6), (0.3, band(noise(0.9), 90, 420) * np.sin(np.linspace(0, np.pi, int(0.9 * RATE))), 1.4)), 0.7)


def white_room_capsule_hatch_shut():
    return room(mix(1.4, (0, band(noise(0.7), 90, 400) * np.linspace(0, 1, int(0.7 * RATE)), 0.9), (0.7, kick(), 1.0), (0.7, ring(170, METAL, 0.6), 0.9), (0.95, ring(420, METAL, 0.2), 0.5)), 0.7)


def white_room_capsule_ping():
    return room(shape(sine(1180, 0.22) + 0.3 * sine(2360, 0.22), 0.004, 0.18), 1.4, 0.5, 5000)


def white_room_capsule_wind():
    return mix(1.1, *[(i * 0.075, ring(1700 + 25 * i, WOOD, 0.08), 0.6 + 0.03 * i) for i in range(13)])


def white_room_capsule_lock():
    """The ring of a helmet turning until it catches."""
    return mix(0.9, (0, band(noise(0.35), 900, 3600) * 0.6, 0.7), (0.36, ring(700, METAL, 0.25), 0.7), (0.42, ring(460, WOOD, 0.2), 1.0), (0.45, hiss(0.4, 5000, False), 0.35))


def white_room_capsule_boot():
    return room(mix(0.5, (0, decay(band(noise(0.3), 60, 500), 0.16), 1.6), (0, ring(110, WOOD, 0.3), 1.0), (0.11, decay(band(noise(0.2), 100, 900), 0.08), 0.6)), 0.4)


def white_room_capsule_clap():
    return room(mix(0.4, (0, decay(band(noise(0.25), 90, 700), 0.12), 1.0), (0.01, ring(150, WOOD, 0.2), 0.4)), 0.3)


def white_room_capsule_cloth():
    return band(noise(0.6), 400, 3000) * np.sin(np.linspace(0, np.pi, int(0.6 * RATE))) ** 2 * (0.6 + 0.4 * np.sin(np.linspace(0, 40, int(0.6 * RATE))))


QUIET = {"loop_white_room_capsule_static": 0.4, "loop_white_room_capsule_hum": 0.4, P + "song_tick": 0.45, P + "song_band": 0.55, P + "song_second": 0.45}
MADE = [f for name, f in list(globals().items()) if name.startswith(("white_room_", "loop_white_room_"))]
if __name__ == "__main__":
    for make in MADE:
        name = make.__name__
        if name in sys.argv[1:] or (len(sys.argv) == 1 and not (OUT / f"{name}.ogg").exists()):
            save(name, make(), QUIET.get(name, 0.7))
            print(name)
