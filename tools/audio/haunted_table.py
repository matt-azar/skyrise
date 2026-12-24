#!/usr/bin/env python3
"""Makes the sounds of the Merrow House's dining room, kitchen, pantry and conservatory.

  tools/audio/haunted_table.py                      Make whatever is missing
  tools/audio/haunted_table.py haunted_table_chair  Make these again

The murmur at table is mixed from the guests' own lines in art/voices/haunted_table.
"""
import subprocess
import sys

from synth import *

VOICES = OUT.parent / "voices" / "haunted_table"


def haunted_table_chair():
    """Four feet dragged over old boards."""
    n = 1.0
    grain = band(noise(n), 180, 1500) * (0.55 + 0.45 * np.sign(sine(slide(24, 41, n), n)))
    groan = sine(slide(170, 215, n), n) * 0.25 + sine(slide(342, 428, n), n) * 0.14
    return room(mix(1.3, (0, shape(grain + groan * (0.5 + 0.5 * sine(33, n)), 0.12, 0.25), 0.8), (0.95, ring(150, WOOD, 0.2), 0.9)), 0.4, 0.2)


def haunted_table_blow():
    return shape(band(noise(0.9), 500, 4200) * np.linspace(0.3, 1, int(0.9 * RATE)), 0.15, 0.3)


def haunted_table_giggle():
    """A child, two rooms away. Short voiced puffs, each lower than the last."""
    out = silence(1.7)
    for i in range(7):
        n, pitch = 0.11, 620 - 32 * i + 25 * (i % 2)
        f = slide(pitch * 1.12, pitch * 0.88, n)
        voiced = sum(sine(f * k, n) * w for k, w in ((1, 1), (2, .5), (3, .32), (4, .12)))
        puff = shape(voiced + band(noise(n), 1500, 6000) * 0.25, 0.018, 0.05)
        i0 = int((0.05 + i * 0.165 + 0.02 * (i % 3)) * RATE)
        out[i0:i0 + len(puff)] += puff * (1 - i * 0.09)
    return room(band(out, 350, 3600), 1.3, 0.5, 3000)


def haunted_table_burp():
    n = 0.9
    f = slide(95, 62, n) * (1 + 0.05 * sine(9, n))
    buzz = np.sign(sine(f, n)) * 0.4 + band(noise(n), 80, 500) * 0.7
    return shape(band(buzz, 90, 900) * (0.7 + 0.3 * sine(23, n)), 0.05, 0.3)


def haunted_table_snap():
    return mix(0.4, (0, ring(1750, METAL, 0.18), 0.6), (0, decay(band(noise(0.05), 800, 7000), 0.015), 1), (0.004, ring(420, WOOD, 0.12), 1))


def haunted_table_scurry():
    parts = [(0.05 + i * 0.047 + (0.75 if i > 14 else 0), decay(band(noise(0.02), 1800, 7000), 0.008), dice.uniform(0.3, 0.8)) for i in range(34)]
    squeak = shape(sine(slide(3100, 4300, 0.09), 0.09), 0.01, 0.03) * 0.22
    return mix(2.7, *parts, (0.82, squeak, 1), (0.95, squeak, 0.7))


def haunted_table_sigh():
    return room(shape(band(noise(2.2), 350, 1700) * (0.8 + 0.2 * sine(0.6, 2.2)), 0.7, 1.3), 1.2, 0.5)


def haunted_table_bird():
    """A music box's tune, whistled by clockwork. The melody is our own."""
    out, t = silence(10.5), 0.1
    for note, beats in ((79, 1), (83, 1), (86, 2), (84, 1), (81, 1), (78, 2), (79, 1), (81, 1), (83, 1), (79, 1), (74, 3), (76, 1), (79, 1), (83, 1), (86, 1), (88, 2), (86, 1), (83, .5), (84, .5), (83, 1), (81, 1), (79, 3)):
        n = beats * 0.3
        f = hertz(note + 12) * (1 + 0.012 * sine(27 if beats >= 2 else 9, n + 0.02))
        whistle = shape(sine(f, n) + 0.12 * sine(f * 2, n), 0.012, 0.05) * (0.7 if beats < 2 else 0.6 + 0.4 * np.abs(sine(13, n)))
        i = int(t * RATE)
        out[i:i + len(whistle)] += whistle * 0.5
        out[i:i + int(0.02 * RATE)] += band(noise(0.02), 2500, 8000)[: int(0.02 * RATE)] * 0.06
        t += n
    whir = band(noise(10.5), 900, 2600) * (0.5 + 0.5 * np.sign(sine(31, 10.5))) * 0.03
    return room(out + shape(whir, 0.1, 0.6), 0.6, 0.18)


def loop_haunted_table_breath():
    """In and out, twice, over eight seconds."""
    out = silence(8)
    for k in range(2):
        for start, n, low, high, loud in ((0.0, 1.5, 500, 2300, 0.5), (1.9, 1.9, 220, 1300, 0.8)):
            i = int((k * 4 + start) * RATE)
            breath = shape(band(noise(n), low, high), n * 0.4, n * 0.5) * loud
            out[i:i + len(breath)] += breath
    return out


def loop_haunted_table_murmur():
    """Everybody at once, not quite to be made out."""
    out = silence(19)
    lines = sorted(VOICES.glob("talk_*.ogg")) + sorted(VOICES.glob("tansy_[els]*.ogg"))
    for k in range(34):
        raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(lines[k % len(lines)]), "-f", "f32le", "-ac", "1", "-ar", str(int(RATE * (0.92 + 0.05 * (k * 5 % 4)))), "-"], check=True, capture_output=True).stdout
        x = band(np.frombuffer(raw, np.float32).astype(float), 140, 1100 + 250 * (k % 3))
        if k % 3 == 2:
            x = x[::-1]
        i = int((k * 0.53 % 14.5) * RATE)
        x = x[: len(out) - i] * (0.3 + 0.12 * (k % 4))
        out[i:i + len(x)] += x
    for k in range(26): # Spoons on china.
        i = int(dice.uniform(0, 18) * RATE)
        tick = ring(dice.uniform(2100, 3300), GLASS, 0.3) * dice.uniform(0.02, 0.07)
        out[i:i + len(tick)] += tick[: len(out) - i]
    return seamless(room(out, 1.4, 0.55, 2500, tail=False), 2.0)


def main():
    wanted = sys.argv[1:]
    for name, made in list(globals().items()):
        if callable(made) and getattr(made, "__module__", "") == "__main__" and "haunted_table_" in name:
            if name in wanted or (not wanted and not (OUT / f"{name}.ogg").exists()):
                save(name, made(), 0.7)
                print("made", name)


if __name__ == "__main__":
    main()
