#!/usr/bin/env python3
"""Makes the sounds of the secret lab's signals room.

  tools/audio/lab_signals.py                      Make whatever is missing
  tools/audio/lab_signals.py lab_signals_tone     Make these again

The messages are played from their pictures in data/secret_lab/signals.json, so make
loop_lab_signals_count and the others again after changing those.
"""
import json
import sys

from synth import *

ROOT = OUT.parent.parent
PULSES = 24 # A second, as in signals_net.gd


def click(low=600, high=5000, fade=0.012, seconds=0.06): return decay(band(noise(seconds), low, high), fade)


def loop_lab_signals_sky():
    t = times(9.0)
    x = band(noise(9.0), 200, 7000) * (0.8 + 0.12 * np.sin(2 * np.pi * t / 4.5) + 0.08 * np.sin(2 * np.pi * t / 1.8))
    for _ in range(14):
        i = int(dice.uniform(0, 8.8) * RATE)
        pop = click(300, 3000, 0.02) * dice.uniform(0.6, 1.6)
        x[i:i + len(pop)] += pop
    return seamless(x, 1.0)


def message(id, pitch, wave):
    source = next(s for s in json.loads((ROOT / "data/secret_lab/signals.json").read_text())["sources"] if s["id"] == id)
    bits = "".join(source["picture"])
    step = RATE / PULSES
    x = np.zeros(int(len(bits) * step))
    on = np.repeat([1.0 if bit == "#" else 0.0 for bit in bits], int(step) + 1)[: len(x)]
    on = np.array([1.0 if bits[min(int(i / step), len(bits) - 1)] == "#" else 0.0 for i in range(0, len(x), 32)]).repeat(32)[: len(x)]
    on = np.pad(on, (0, len(x) - len(on)))
    gap = (np.arange(len(x)) % step) / step # Each pulse is a separate blip.
    on = band(on * (gap < 0.72), high=220, order=1)
    t = np.arange(len(x)) / RATE
    return wave(t, pitch) * on


def soft(t, f): return np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * f * 1.5 * t) + 0.12 * np.sin(2 * np.pi * f * 3.01 * t)
def loop_lab_signals_count(): return message("count", 660, soft)
def loop_lab_signals_lamp(): return message("lamp", 784, lambda t, f: soft(t, f) * (0.8 + 0.2 * np.sin(2 * np.pi * 3 * t)))
def loop_lab_signals_seat(): return message("seat", 523, lambda t, f: soft(t, f) + 0.3 * np.sin(2 * np.pi * f / 2 * t))
def loop_lab_signals_tower(): return message("tower", 880, lambda t, f: soft(t, f + 6 * np.sin(2 * np.pi * 0.4 * t) / 50))


def loop_lab_signals_tick():
    x = silence(13.0)
    for i in range(10):
        at = int(i * 1.3 * RATE)
        beat = decay(sine(slide(420, 180, 0.07), 0.07), 0.04) + click(400, 2500, 0.02, 0.07)
        x[at:at + len(beat)] += beat
    return x


def lab_signals_step(): # A footfall that has been a long way
    thud = decay(sine(slide(150, 70, 0.16), 0.16), 0.09) + click(200, 1600, 0.03, 0.16) * 0.8
    x = room(mix(0.4, (0, thud, 1)), 1.2, 0.6, 1800)
    return band(x, 180, 1700) + band(noise(len(x) / RATE), 800, 2400)[: len(x)] * 0.015


def lab_signals_tone():
    t = times(0.9)
    return shape((np.sin(2 * np.pi * 330 * t) + 0.3 * np.sin(2 * np.pi * 660 * t) + 0.12 * np.sin(2 * np.pi * 990 * t)) * np.exp(-t * 3.2), 0.006, 0.2)


def loop_lab_signals_motor():
    t = times(4.0)
    x = sum(np.sin(2 * np.pi * 58 * h * t + h) / h for h in range(1, 9)) * 0.5 + band(noise(4.0), 300, 1500) * 0.25 * (1 + 0.5 * np.sin(2 * np.pi * 14.5 * t))
    return seamless(band(x, 60, 2200), 0.8)


def loop_lab_signals_tape():
    t = times(3.0)
    return seamless(band(noise(3.0), 500, 3500) * 0.35 * (1 + 0.3 * np.sin(2 * np.pi * 3 * t)) + 0.3 * np.sin(2 * np.pi * 120 * t) + 0.15 * np.sin(2 * np.pi * 240 * t), 0.6)


def loop_lab_signals_drive():
    x = band(noise(4.0), 120, 900) * 0.35
    for i in range(9): # The brakes and the vacuum
        at = 0.2 + i * 0.4 + dice.uniform(-0.08, 0.08)
        part = mix(0.3, (0, click(200, 2500, 0.03), 1.4), (0.02, band(noise(0.22), 700, 3800) * np.hanning(int(0.22 * RATE)), 0.6))
        k = int(at * RATE)
        x[k:k + len(part)] += part[: len(x) - k]
    return seamless(x, 0.4)


def loop_lab_signals_printer():
    x = band(noise(3.0), 100, 700) * 0.12
    for i in range(27): # Nine lines a second, each a burst of hammers
        k = int(i / 9 * RATE)
        burst = band(noise(0.07), 700, 7000) * np.linspace(1, 0.25, int(0.07 * RATE)) * (1 + 0.6 * np.sign(np.sin(2 * np.pi * 140 * times(0.07))))
        x[k:k + len(burst)] += burst * dice.uniform(0.7, 1.0)
        feed = click(200, 1500, 0.02, 0.03) * 0.6
        x[k + int(0.08 * RATE):][: len(feed)] += feed[: max(0, len(x) - k - int(0.08 * RATE))]
    return x


def loop_lab_signals_belt(): return seamless(band(noise(3.0), 200, 2500) * 0.4 + 0.2 * np.sin(2 * np.pi * 120 * times(3.0)), 0.5)
def lab_signals_button(): return mix(0.16, (0, click(300, 3000, 0.02), 1), (0.05, click(500, 6000, 0.01), 0.7), (0, ring(320, WOOD, 0.1), 0.5))
def lab_signals_switch(): return mix(0.12, (0, click(900, 8000, 0.007), 1), (0.004, ring(1450, METAL, 0.09), 0.35))
def lab_signals_detent(): return mix(0.08, (0, click(500, 4200, 0.008), 1), (0, ring(700, WOOD, 0.06), 0.5))
def lab_signals_phones(): return mix(0.4, (0, click(200, 1800, 0.04, 0.12), 0.8), (0.09, ring(900, METAL, 0.2), 0.25), (0.2, click(150, 1200, 0.05, 0.15), 0.6))
def lab_signals_reel_off(): return mix(0.6, (0, click(400, 4000, 0.02), 1), (0.03, ring(620, METAL, 0.4), 0.4), (0.18, band(noise(0.3), 900, 5000) * np.hanning(int(0.3 * RATE)), 0.25))
def lab_signals_reel_on(): return mix(0.9, (0, band(noise(0.25), 900, 5000) * np.hanning(int(0.25 * RATE)), 0.25), (0.25, ring(540, METAL, 0.4), 0.5), (0.25, click(200, 2500, 0.03), 1), (0.48, click(400, 5000, 0.015), 1), (0.55, band(noise(0.3), 150, 900) * np.hanning(int(0.3 * RATE)), 0.5))
def lab_signals_bell(): return ring(1250, BELL, 1.4)
def lab_signals_card(): return mix(0.22, (0, band(noise(0.14), 1200, 8000) * np.hanning(int(0.14 * RATE)), 0.6), (0.12, click(900, 7000, 0.012), 1))
def lab_signals_punch(): return mix(0.14, (0, click(250, 3500, 0.018), 1), (0.012, ring(260, WOOD, 0.1), 0.7), (0.05, click(1200, 8000, 0.008), 0.5))
def lab_signals_key(): return mix(0.12, (0, click(500, 5500, 0.012), 1), (0.004, ring(420, WOOD, 0.08), 0.5), (0.035, click(900, 7000, 0.006), 0.4))
def lab_signals_feed(): return mix(1.3, *[(i * 0.011, click(600, 6000, 0.005, 0.02), 0.5) for i in range(70)], (0, band(noise(1.0), 150, 1200) * np.hanning(RATE), 0.5), (0.95, click(400, 4000, 0.03), 1))
def lab_signals_tear(): return mix(0.6, (0, band(noise(0.42), 1500, 9000) * np.linspace(0.4, 1, int(0.42 * RATE)) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 70 * times(0.42)))), 0.8), (0.42, click(800, 7000, 0.03), 0.7))
def lab_signals_door(): return room(mix(0.7, (0, click(300, 3000, 0.02), 1), (0.05, ring(180, METAL, 0.5), 0.5), (0.1, band(sine(slide(520, 640, 0.35), 0.35) * noise(0.35), 300, 1800), 0.25)), 0.5, 0.2)
def lab_signals_foil(): return mix(0.8, *[(dice.uniform(0, 0.65), click(2500, 11000, 0.02, 0.06), dice.uniform(0.3, 1)) for _ in range(34)])
def lab_signals_sip(): return mix(0.9, (0, band(noise(0.3), 1200, 5000) * np.hanning(int(0.3 * RATE)), 0.6), (0.42, decay(sine(slide(220, 130, 0.12), 0.12), 0.07), 0.7), (0.7, ring(2100, GLASS, 0.2), 0.35))
def lab_signals_globe(): return mix(1.2, (0, band(noise(1.1), 200, 1500) * np.hanning(int(1.1 * RATE)), 0.5), (0, ring(300, WOOD, 0.1), 0.4))


def old_set(x):
    """Through the loudspeaker of a table radio."""
    return band(np.tanh(band(x, 170, 3600) / (np.max(np.abs(x)) + 1e-9) * 1.6), 150, 4200) + band(noise(len(x) / RATE), 1500, 4000) * 0.006


def loop_lab_signals_radio_piano():
    """Satie's first Gymnopedie, from the building's own piano roll."""
    roll = json.loads((ROOT / "data/music/gymnopedie_1.json").read_text())
    notes = roll["notes"]
    end = max(n[0] + n[1] for n in notes)
    top = min(end, 96.0)
    x = silence(top + 2)
    for start, long, pitch, loud in [n[:4] for n in notes]:
        if start < top:
            tone = piano(pitch, min(long, top - start) + 0.2, loud if loud <= 1 else loud / 127)
            k = int(start * RATE)
            x[k:k + len(tone)] += tone[: len(x) - k]
    return old_set(x)


def loop_lab_signals_radio_waltz():
    """A small waltz of our own for clarinet, strings and bass."""
    chords = [(50, 57, 62, 65), (45, 57, 61, 64), (45, 55, 61, 64), (50, 57, 62, 65), (46, 58, 62, 65), (43, 58, 62, 67), (45, 57, 61, 67), (50, 57, 62, 65)] * 2
    tune = [(74, 2), (77, 1), (76, 2), (73, 1), (69, 2), (76, 1), (74, 3), (77, 2), (81, 1), (79, 2), (74, 1), (73, 1), (74, 1), (76, 1), (74, 3),
            (81, 2), (82, 1), (81, 2), (76, 1), (79, 2), (76, 1), (77, 3), (74, 1), (77, 1), (82, 1), (81, 1), (79, 1), (70, 1), (76, 2), (73, 1), (74, 3)]
    notes, at = [], 0
    for pitch, long in tune:
        notes.append((at, pitch, long * 0.95, 0.8))
        at += long
    lead = play(clarinet, notes, 132, 48)
    low = play(bass, [(i * 3, c[0] - 12, 0.9, 0.7) for i, c in enumerate(chords)], 132, 48)
    pah = play(strings, [(i * 3 + b, p, 0.4, 0.28) for i, c in enumerate(chords) for b in (1, 2) for p in c[1:]], 132, 48)
    return old_set(room(lead * 0.8 + low + pah, 1.0, 0.25, tail=False))


def loop_lab_signals_radio_late():
    """Vibraphone, bass and a brush, with nobody left to dance."""
    chords = [(45, 60, 64, 67, 71), (50, 60, 65, 69, 72), (43, 59, 65, 69, 71), (48, 59, 64, 67, 71), (53, 60, 64, 69, 72), (47, 57, 62, 65, 69), (40, 56, 62, 65, 71), (45, 60, 64, 67, 71)]
    tune = [(0.5, 76, 1.5), (2, 79, 1), (3, 76, 1), (4, 74, 2.5), (7, 72, 1), (8, 71, 1.5), (9.5, 74, 1), (11, 77, 1), (12, 76, 3), (16.5, 72, 1.5), (18, 76, 1), (19, 72, 1), (20, 71, 2), (22.5, 69, 1.5), (24, 68, 1.5), (26, 71, 1), (27, 74, 1), (28, 72, 3)]
    lead = play(vibes, [(a, p, l, 0.7) for a, p, l in tune], 72, 32, 0.12)
    soft_keys = play(electric_piano, [(i * 4 + b, p, 1.6, 0.25) for i, c in enumerate(chords) for b in (0, 2.5) for p in c[1:]], 72, 32)
    low = play(bass, [(i * 4 + b, c[0] - (0 if b == 0 else -7 if b == 2 else 12) - 12 + (12 if b == 3 else 0), 0.9, 0.6) for i, c in enumerate(chords) for b in range(4)], 72, 32)
    swish = play(lambda n, s, l: brush(0.14, l), [(b + o, 60, 0.2, 0.16) for b in range(32) for o in ((0, 0.5) if b % 2 else (0,))], 72, 32, 0.12)
    return old_set(room(lead + soft_keys * 0.6 + low * 0.8 + swish, 1.4, 0.35, tail=False))


if __name__ == "__main__":
    wanted = sys.argv[1:] or [name for name in list(globals()) if name.startswith(("lab_signals_", "loop_lab_signals_")) and not (OUT / f"{name}.ogg").exists()]
    for name in wanted:
        save(name, globals()[name](), 0.6, 1 if name.startswith("loop") else 2)
        print(name)
