#!/usr/bin/env python3
"""Makes the sounds of the restaurant's bar, and the three rolls of its violin machine.

  tools/audio/restaurant_bar.py                       Make whatever is missing
  tools/audio/restaurant_bar.py restaurant_bar_diva   Make these again

A roll is three bowed violins over a soft piano. Its notes are in restaurant_bar_notes.json
(see restaurant_bar_scores.py). What every lever and key does goes to
data/restaurant/bar_rolls.json, so the machine moves with the music.
"""
import json
import sys

from synth import *

ROLLS = Path(__file__).resolve().parents[2] / "data/restaurant/bar_rolls.json"
NOTES = Path(__file__).resolve().parent / "restaurant_bar_notes.json"
# How a violin's box answers each frequency: low air and wood notes, a dip, then the bright bridge.
BODY = ([0, 180, 275, 350, 450, 560, 700, 850, 1000, 1300, 1600, 2000, 2500, 3100, 4000, 5500, 8000, 12000],
        [0, 0.15, 1.0, 0.55, 1.0, 0.7, 0.55, 0.75, 0.6, 0.35, 0.3, 0.5, 0.75, 0.6, 0.28, 0.12, 0.04, 0.0])


def violin(notes, seconds, seed):
    """One bowed string for a whole piece: [(start, length, midi, loudness)], one after another.
    The pitch slides between tied notes, and the bow never quite leaves the string."""
    own = np.random.default_rng(seed)
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    pitch, loud, shake = np.full(n, 69.0), np.zeros(n), np.zeros(n)
    before = None
    for start, length, note, force in notes:
        a, z = int(start * RATE), min(int((start + length) * RATE), n)
        if z - a < 200:
            continue
        m = np.arange(z - a) / RATE
        joined = before is not None and start - before[0] < 0.05
        off = own.normal(0, 0.035) # No lever stops the string in quite the same place.
        line = np.full(z - a, note + off)
        line += ((before[1] - note) * 0.85 if joined and abs(before[1] - note) < 9 else -0.35) * np.exp(-m / (0.022 if joined else 0.03))
        pitch[a:z] = line
        rise = 0.035 if length < 0.25 else 0.07
        swell = 0.82 + 0.18 * np.sin(np.pi * np.clip(m / max(length, 0.01), 0, 1)) # The arm's weight.
        edge = np.minimum(1, (0.45 if joined else 0.0) + m / rise) * np.minimum(1, 0.25 + (length - m) / min(0.09, length * 0.4))
        loud[a:z] = force * swell * np.clip(edge, 0, 1)
        shake[a:z] = np.clip((m - 0.12) / 0.3, 0, 1) if length > 0.28 else 0
        tail = min(n - z, int(0.12 * RATE)) # The string rings on a little.
        if tail > 0:
            pitch[z:z + tail] = line[-1]
            loud[z:z + tail] = loud[z - 1] * np.exp(-np.arange(tail) / RATE / 0.03)
        before = (start + length, note)
    loud = band(loud, high=28, order=1)
    speed = 5.7 + 0.35 * band(own.uniform(-1, 1, n), high=0.8) * 60
    wobble = np.sin(2 * np.pi * np.cumsum(speed) / RATE + seed) * shake * 0.2 # Semitones.
    drift = band(own.uniform(-1, 1, n), high=6) * 0.9
    f = 440.0 * 2 ** ((pitch + wobble + drift * 0.05 - 69) / 12)
    phase = 2 * np.pi * np.cumsum(f) / RATE
    x = np.zeros(n)
    for k in range(1, 27):
        fk = f * k
        gain = np.interp(fk, *BODY) / k ** 0.82
        gain *= (0.35 + 0.65 * np.clip(loud * 1.5, 0, 1)) ** (k * 0.09) # A light bow is a dull one.
        x += np.sin(phase * k + k * k * 0.7) * gain
    wheel = 1 + 0.045 * np.sin(2 * np.pi * 0.82 * t + seed) # Where the round bow is a little out of true.
    hair = band(own.uniform(-1, 1, n), 1800, 7500) * 0.10 * (0.6 + 0.4 * np.sin(phase)) + band(own.uniform(-1, 1, n), 300, 1500) * 0.05
    return (x + hair) * loud * wheel


def arrange(name, bars, pace, up=12, skip=(), last_slow=3, solo=0):
    """Lays the chosen bars (counted from 1) end to end, and gives the tune to the violins."""
    data = json.loads(NOTES.read_text())[name]
    starts = data["bars"]
    beats = starts[1] - starts[0]
    tune, ground = [], []
    voice, right, left = data["staves"]
    for place, bar in enumerate(bars):
        a, shift = starts[bar - 1], place * beats
        for staff, into in ((voice, tune), (right, ground), (left, ground)):
            for s, l, m in staff:
                if a - 1e-6 <= s < a + beats - 1e-6:
                    room_left = len(bars) * beats - (s - a + shift)
                    into.append([round(s - a + shift, 4), min(l, room_left), m, bar])
    tune.sort(key=lambda q: (q[0], -q[2]))
    total = len(bars) * beats
    # Time: phrases of four bars breathe, and the end slows down.
    grid = np.arange(0, total + 0.01, 0.25)
    speed = np.array([1 + 0.045 * np.sin(np.pi * ((g / beats) % 4) / 4) - 0.05 * ((g / beats) % 4 > 3.6) for g in grid])
    speed *= np.where(grid > total - last_slow * beats, 1 - 0.38 * (grid - (total - last_slow * beats)) / (last_slow * beats), 1)
    clock = np.concatenate([[0], np.cumsum(0.25 / (pace * speed))])[:-1] + 0.35
    when = lambda beat: float(np.interp(beat, grid, clock))
    # One tune: the upper note where two are written, with no gaps to speak of.
    line = []
    for s, l, m, bar in tune:
        if line and abs(line[-1][0] - s) < 1e-3:
            continue
        line.append([s, l, m, bar])
    for one, following in zip(line, line[1:]):
        if following[0] - (one[0] + one[1]) < 0.02:
            one[1] = following[0] - one[0]
    parts = [[], [], []]
    for i, (s, l, m, bar) in enumerate(line):
        high = m + up
        a, z = when(s), when(min(s + l, total))
        gap = 0.0 if i + 1 < len(line) and line[i + 1][2] != m else 0.035
        force = 0.72 + 0.006 * (m - 66)
        parts[0].append((a, z - a - gap, high, force))
        if s < solo * beats:
            continue
        # The others take notes of the harmony below it.
        near = {g[2] % 12 for g in ground if g[0] < s + min(l, 1) - 1e-6 and g[0] + max(g[1], 1.0) > s + 1e-6}
        below = [p for p in range(high - 3, 54, -1) if p % 12 in near and p % 12 != m % 12]
        if below:
            parts[1].append((a, z - a - gap, below[0], 0.42))
        low = [p for p in below[1:] if p >= 55 and below[0] - p >= 3]
        if low:
            parts[2].append((a, z - a - gap, low[0], 0.36))
    for part in parts[1:]: # The same note twice is one long bow.
        i = 0
        while i + 1 < len(part):
            if part[i][2] == part[i + 1][2] and part[i + 1][0] - part[i][0] - part[i][1] < 0.06:
                part[i] = (part[i][0], part[i + 1][0] + part[i + 1][1] - part[i][0], part[i][2], part[i][3])
                del part[i + 1]
            else:
                i += 1
    sung = {(round(s, 2), m) for s, l, m, bar in line}
    keys = []
    for s, l, m, bar in ground:
        if (round(s, 2), m) in sung: # The violins have it.
            continue
        a, z = when(s), when(min(s + l, total))
        strong = abs(s % beats) < 0.01
        keys.append((a + float(dice.uniform(0, 0.012)), max(z - a, 0.12), m, (0.5 if m < 50 else 0.34) * (1.15 if strong else 0.9)))
    seconds = when(total) + 1.6
    return parts, sorted(set(keys)), seconds


ABOUT = {
    "je_te_veux": ("Je te veux", "Erik Satie", 1903), "diva": ("La diva de l'Empire", "Erik Satie", 1904), "reve": ("Après un rêve", "Gabriel Fauré", 1877),
}
FORM = {
    "je_te_veux": dict(bars=list(range(3, 42)), pace=2.35, solo=8),
    "diva": dict(bars=list(range(7, 61)), pace=1.62, solo=6),
    "reve": dict(bars=[*range(1, 17), *range(45, 49)], pace=0.95, solo=9, last_slow=2),
}


def roll(name):
    parts, keys, seconds = arrange(name, **FORM[name])
    n = int(seconds * RATE)
    strings_ = sum(violin(part, seconds, 11 + i * 7) * w for i, (part, w) in enumerate(zip(parts, (1.0, 0.8, 0.8))) if part)
    keyboard = np.zeros(n + RATE * 8)
    for a, length, note, loud in keys:
        x = piano(note, min(length * 1.1, 4.0), loud)
        i = int(a * RATE)
        keyboard[i:i + len(x)] += x[: len(keyboard) - i]
    keyboard = band(keyboard[:n], high=2600, order=1) # Felt, and a shut lid.
    strings_ = strings_ / (np.sqrt(np.mean(strings_ ** 2)) + 1e-9)
    keyboard = keyboard / (np.sqrt(np.mean(keyboard ** 2)) + 1e-9)
    works = band(noise(seconds), 90, 500) * 0.05 # Bellows.
    for part in parts:
        for a, *_ in part:
            i = int(a * RATE)
            tick = decay(band(noise(0.02), 1500, 5000), 0.006) * 0.35
            works[i:i + len(tick)] += tick[: n - i]
    x = strings_ * 0.8 + keyboard * 0.62 + works
    x = room(x, 1.1, 0.3, 4500, tail=False)
    x[-int(0.7 * RATE):] *= np.linspace(1, 0, int(0.7 * RATE)) ** 1.5
    all_ = json.loads(ROLLS.read_text()) if ROLLS.exists() else {}
    title, composer, year = ABOUT[name]
    all_[name] = {"title": title, "composer": composer, "year": year, "seconds": round(seconds, 2),
                  "violins": sorted([round(a, 2), round(l, 2), m, i] for i, part in enumerate(parts) for a, l, m, _ in part),
                  "keys": [[round(a, 2), round(l, 2), m] for a, l, m, _ in keys]}
    ROLLS.parent.mkdir(parents=True, exist_ok=True)
    ROLLS.write_text("{\n" + ",\n".join(f'  "{k}": {json.dumps(v, ensure_ascii=False, separators=(",", ":"))}' for k, v in sorted(all_.items())) + "\n}\n")
    return x


def restaurant_bar_je_te_veux():
    return roll("je_te_veux")


def restaurant_bar_diva():
    return roll("diva")


def restaurant_bar_reve():
    return roll("reve")


def restaurant_bar_drip():
    """A drop into a full glass."""
    f = dice.uniform(1500, 1700)
    return room(mix(0.3, (0, decay(sine(slide(f, f * 1.5, 0.07, 0.6), 0.07), 0.05), 1), (0, decay(band(noise(0.02), 3000, 9000), 0.004), 0.2)), 0.25, 0.15)


def loop_restaurant_bar_trickle():
    x = band(noise(4), 900, 6000) * 0.12
    for _ in range(150):
        f = dice.uniform(900, 2600)
        x += mix(4, (dice.uniform(0, 3.8), decay(sine(slide(f, f * 1.35, 0.05), 0.05), 0.03), dice.uniform(0.1, 0.5)))
    return seamless(x, 0.5)


def restaurant_bar_domino():
    """Bone on marble."""
    return room(mix(0.3, (0, ring(2100, WOOD, 0.2, 0.02), 1), (0, ring(3350, GLASS, 0.12), 0.25), (0.045, ring(2300, WOOD, 0.15), 0.35), (0, decay(band(noise(0.02), 1500, 8000), 0.006), 0.7)), 0.4, 0.15)


def restaurant_bar_shuffle():
    parts = [(dice.uniform(0, 1.1), ring(dice.uniform(1700, 2800), WOOD, 0.12), dice.uniform(0.2, 0.8)) for _ in range(34)]
    return room(mix(1.4, (0, shape(band(noise(1.2), 900, 5000), 0.1, 0.4), 0.18), *parts), 0.4, 0.15)


def restaurant_bar_lever():
    return room(mix(0.5, (0, ring(420, WOOD, 0.2), 0.8), (0.03, ring(1450, METAL, 0.25), 0.4), (0.12, ring(300, WOOD, 0.2), 0.7), (0, decay(band(noise(0.1), 300, 3000), 0.03), 0.6)), 0.4, 0.15)


def restaurant_bar_rewind():
    n = 1.9
    x = shape(band(noise(n), 700, 4500), 0.15, 0.3) * 0.4 * (0.7 + 0.3 * np.sin(2 * np.pi * np.cumsum(slide(9, 26, n)) / RATE))
    return room(mix(2.1, (0, x, 1), (0, shape(sine(slide(110, 190, n), n), 0.2, 0.3), 0.12), (1.85, ring(500, WOOD, 0.2), 0.9)), 0.4, 0.15)


def restaurant_bar_tube():
    """A breath down a speaking tube, and its whistle far below."""
    blow = shape(band(noise(0.6), 250, 1400), 0.08, 0.25) * 0.7
    call = shape(sine(1180 + 18 * np.sin(2 * np.pi * 21 * times(0.55)), 0.55) + band(noise(0.55), 1000, 1500) * 0.8, 0.06, 0.15) * 0.22
    return room(mix(1.7, (0, blow, 1), (0.75, call, 1)), 0.9, 0.5, 2200)


def restaurant_bar_cork():
    squeak = shape(sine(slide(700, 1150, 0.12), 0.12) * band(noise(0.12), 200, 3000), 0.02, 0.03) * 1.5
    pop = decay(sine(slide(330, 620, 0.06, 0.5), 0.06), 0.04)
    return room(mix(0.4, (0, squeak, 0.4), (0.12, pop, 1), (0.12, decay(band(noise(0.03), 500, 4000), 0.01), 0.4)), 0.3, 0.12)


def restaurant_bar_wings():
    parts = [(i * 0.045, decay(band(noise(0.05), 500, 3500), 0.018, 0.004), 0.5 + 0.5 * np.sin(np.pi * i / 13)) for i in range(14)]
    return room(mix(0.8, *parts), 0.6, 0.3)


if __name__ == "__main__":
    makers = {k: v for k, v in list(globals().items()) if callable(v) and k.startswith(("restaurant_bar_", "loop_restaurant_bar_"))}
    for name, make in makers.items():
        if name in sys.argv[1:] or (len(sys.argv) < 2 and not (OUT / f"{name}.ogg").exists()):
            save(name, make(), quality=4 if name.removeprefix("restaurant_bar_") in ABOUT else 2)
            print(name)
