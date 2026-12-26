#!/usr/bin/env python3
"""Makes the bank vault's and the fallout shelter's sounds.

  tools/audio/basement_vault.py             Makes the ones that are missing
  tools/audio/basement_vault.py vault_tick  Makes these again
"""
import csv
import sys

import numpy as np

from synth import *

STEEL = [(1, 1, 0.9), (1.52, 0.6, 0.7), (2.31, 0.55, 0.5), (3.47, 0.4, 0.3), (4.9, 0.25, 0.2), (6.8, 0.15, 0.1)]


def hit(seconds, low, high, fade):
    return decay(band(noise(seconds), low, high), fade)


def vault_tick():
    return mix(0.09, (0, ring(2600, METAL, 0.05), 0.35), (0, hit(0.03, 1800, 7000, 0.008), 0.8))


def vault_gate():
    """A wheel's gate passing the fence: a soft drop with weight in it."""
    return mix(0.5, (0, hit(0.05, 700, 3500, 0.012), 0.7), (0.035, ring(210, WOOD, 0.3), 0.9), (0.04, ring(620, STEEL, 0.4), 0.2))


def vault_false():
    return mix(0.3, (0, shape(band(noise(0.11), 1500, 5200), 0.02, 0.05), 0.5), (0.06, ring(1150, METAL, 0.12), 0.35))


def vault_fence():
    return room(mix(1.4, (0, hit(0.08, 200, 2500, 0.03), 0.8), (0.0, ring(96, STEEL, 1.2), 0.9), (0.11, ring(310, STEEL, 0.8), 0.45), (0.12, hit(0.05, 900, 5000, 0.015), 0.5)), 1.2, 0.25)


def vault_ratchet():
    return mix(0.25, (0, hit(0.05, 500, 3800, 0.014), 0.7), (0.01, ring(430, STEEL, 0.2), 0.35), (0.05, hit(0.04, 900, 5200, 0.01), 0.35))


def vault_bolts():
    out = mix(2.0, (0, shape(band(noise(0.7), 120, 1300) * np.linspace(0.4, 1, int(0.7 * RATE)), 0.1, 0.1), 0.35))
    for i in range(5):
        out += mix(2.0, (0.55 + i * 0.03 + dice.uniform(0, 0.01), ring(dice.uniform(80, 150), STEEL, 1.1), 0.5), (0.55 + i * 0.03, hit(0.1, 150, 2400, 0.04), 0.5))
    return room(out, 1.6, 0.3)


def loop_vault_hinge():
    t = times(7)
    groan = sum(np.sin(2 * np.pi * np.cumsum(f * (1 + 0.02 * np.sin(2 * np.pi * t * r))) / RATE) * a for f, a, r in [(41, 0.8, 0.31), (62, 0.45, 0.23), (83, 0.3, 0.41), (147, 0.1, 0.6)])
    creak = band(noise(7), 220, 700) * np.maximum(0, np.sin(2 * np.pi * t * 0.43)) ** 6 * 0.25
    return seamless(groan * (0.75 + 0.25 * np.sin(2 * np.pi * t * 0.57)) + creak + band(noise(7), 40, 220) * 0.5, 1.0)


def vault_thud():
    return room(mix(2.4, (0, decay(sine(slide(75, 34, 0.9), 0.9), 0.7), 1.0), (0, hit(0.4, 60, 900, 0.12), 0.9), (0.01, ring(130, STEEL, 2.0), 0.25)), 2.0, 0.4)


def vault_key():
    return mix(0.6, (0, hit(0.05, 2500, 9000, 0.012), 0.5), (0.09, ring(2900, METAL, 0.1), 0.3), (0.28, hit(0.05, 700, 4500, 0.014), 0.8), (0.29, ring(900, METAL, 0.2), 0.4))


def vault_box_open():
    return mix(0.9, (0, ring(720, METAL, 0.25), 0.4), (0.05, shape(band(noise(0.6), 900, 4200) * (0.6 + 0.4 * np.sin(2 * np.pi * 23 * times(0.6))), 0.08, 0.2), 0.32), (0.66, ring(260, METAL, 0.2), 0.5))


def vault_box_shut():
    return mix(0.6, (0, shape(band(noise(0.25), 900, 4200), 0.03, 0.05), 0.25), (0.25, ring(300, METAL, 0.3), 0.8), (0.25, hit(0.05, 300, 3500, 0.02), 0.7))


def vault_adding_key():
    return mix(0.14, (0, hit(0.03, 900, 5200, 0.01), 0.8), (0.045, ring(780, METAL, 0.08), 0.35))


def vault_adding_pull():
    out = mix(0.95, (0, shape(band(noise(0.35), 500, 2600), 0.03, 0.1), 0.3), (0.62, ring(330, METAL, 0.3), 0.7), (0.62, hit(0.08, 300, 3500, 0.03), 0.8))
    for i in range(9):
        out += mix(0.95, (0.08 + i * 0.05, hit(0.025, 1200, 6000, 0.007), 0.6))
    return out


def coins(seconds, rate):
    out = silence(seconds)
    for start in np.sort(dice.uniform(0, seconds - 0.25, int(seconds * rate))):
        x = ring(dice.uniform(3200, 5600), GLASS, 0.24) * dice.uniform(0.1, 0.5)
        i = int(start * RATE)
        out[i:i + len(x)] += x[: len(out) - i]
    return out


def vault_coins():
    return room(coins(1.5, 46) * np.linspace(1, 0.35, int(1.5 * RATE)), 0.4, 0.15)


def loop_vault_coins():
    t = times(3)
    return seamless(coins(3, 14) * 0.7 + band(noise(3), 180, 900) * 0.25 * (0.7 + 0.3 * np.sign(np.sin(2 * np.pi * 9 * t))), 0.3)


def vault_check():
    return mix(0.8, (0, shape(band(noise(0.2), 400, 2200), 0.05, 0.05), 0.35), (0.2, hit(0.16, 150, 3800, 0.05), 1.0), (0.21, ring(240, METAL, 0.3), 0.6), (0.48, ring(900, METAL, 0.2), 0.3))


def vault_tube_send():
    return mix(1.7, (0, ring(300, WOOD, 0.1), 0.7), (0.08, shape(band(noise(1.5), 300, 2600) * np.linspace(1, 0.1, int(1.5 * RATE)) ** 2, 0.05, 0.4), 0.7))


def vault_tube_arrive():
    return mix(1.5, (0, shape(band(noise(0.9), 300, 2600) * np.linspace(0.05, 1, int(0.9 * RATE)) ** 2, 0.2, 0.04), 0.6), (0.9, ring(210, WOOD, 0.3), 1.0), (0.9, hit(0.12, 200, 2500, 0.04), 0.8), (1.05, ring(1500, BELL, 0.45), 0.25))


def vault_shutter():
    out = silence(1.5)
    for i in range(22):
        out += mix(1.5, (0.02 + i * 0.045, hit(0.06, 400, 5000, 0.018), dice.uniform(0.4, 0.8)))
    return room(out + mix(1.5, (1.05, ring(160, STEEL, 0.4), 0.9), (1.05, hit(0.1, 100, 1500, 0.05), 1.0)), 0.8, 0.2)


def vault_chute():
    out = mix(3.0, (0, ring(380, METAL, 0.3), 0.6), (0, hit(0.06, 300, 3000, 0.02), 0.6))
    for i, at in enumerate([0.35, 0.62, 0.86, 1.08, 1.29]):
        out += mix(3.0, (at, ring(dice.uniform(150, 260), STEEL, 0.4), 0.45 * 0.8 ** i))
    return room(out + mix(3.0, (1.75, decay(sine(slide(110, 60, 0.3), 0.3), 0.15), 0.35)), 1.4, 0.35)


def loop_vault_alarm():
    out = silence(4)
    for i in range(32):
        x = ring(880, BELL, 0.9)
        k = int(i * 0.125 * RATE)
        n = min(len(x), len(out) - k)
        out[k:k + n] += x[:n]
        out[: len(x) - n] += x[n:]
    return out


def vault_snip():
    return mix(0.35, (0, shape(band(noise(0.13), 2500, 9000), 0.03, 0.03), 0.6), (0.14, ring(3300, METAL, 0.12), 0.5), (0.14, hit(0.02, 2000, 9000, 0.007), 0.8))


def loop_vault_shower():
    drops = silence(4)
    for start in dice.uniform(0, 3.9, 500):
        x = decay(sine(dice.uniform(700, 2600), 0.03), 0.012) * dice.uniform(0.05, 0.3)
        i = int(start * RATE)
        drops[i:i + len(x)] += x
    return seamless(band(noise(4), 900, 9000) * 0.45 + drops, 0.6)


def loop_vault_blower():
    t = times(3)
    return seamless(band(noise(3), 180, 1500) * 0.5 + np.sin(2 * np.pi * 118 * t) * 0.16 + np.sin(2 * np.pi * 236 * t) * 0.08 + band(noise(3), 1500, 5000) * 0.1 * (1 + np.sin(2 * np.pi * 8 * t)), 0.4)


def loop_vault_generator():
    out = silence(4)
    for i in range(52):
        k = int(i * 4 / 52 * RATE)
        x = decay(sine(slide(92, 48, 0.12), 0.12), 0.07) * dice.uniform(0.85, 1) + hit(0.12, 90, 700, 0.03) * 0.8
        n = min(len(x), len(out) - k)
        out[k:k + n] += x[:n]
        out[: len(x) - n] += x[n:]
    t = times(4)
    return out + band(noise(4), 700, 3200) * 0.06 + np.sin(2 * np.pi * 60 * t) * 0.1


def vault_starter():
    out = silence(1.3)
    for i in range(7):
        out += mix(1.3, (0.05 + i * 0.09, decay(sine(slide(80, 50, 0.1), 0.1), 0.05), 0.4 + i * 0.05), (0.05 + i * 0.09, hit(0.06, 200, 1800, 0.02), 0.6))
    return out


def vault_click():
    """One count in a Geiger counter's speaker."""
    return mix(0.03, (0, hit(0.012, 1200, 9000, 0.0025), 1.0))


def loop_vault_ring():
    t = times(4)
    x = (ring(1180, BELL, 4) * 0 + np.sin(2 * np.pi * 1180 * t) + 0.6 * np.sin(2 * np.pi * 1475 * t) + 0.3 * np.sin(2 * np.pi * 3100 * t)) * (0.55 + 0.45 * np.sign(np.sin(2 * np.pi * 21 * t)))
    return x * np.where(t < 1.6, 1, np.exp(-(t - 1.6) * 9))


def loop_vault_static():
    t = times(6)
    crackle = band(noise(6), 500, 4000) * (dice.uniform(0, 1, len(t)) > 0.9985).astype(float) * 14
    return seamless(band(noise(6), 300, 3400) * (0.32 + 0.1 * np.sin(2 * np.pi * 0.31 * t)) + band(crackle, 300, 5000) * 0.5 + np.sin(2 * np.pi * 9 * t + 3 * np.sin(t)) * band(noise(6), 700, 900) * 0.2, 1.0)


def radio(x):
    return band(x, 280, 3000) + band(noise(len(x) / RATE), 400, 3000)[: len(x)] * 0.02


def loop_vault_band():
    """A slow foxtrot by nobody in particular."""
    beat, out = 0.62, silence(0.62 * 32)
    chords = [(48, [60, 64, 67, 69]), (45, [60, 64, 67, 69]), (50, [60, 62, 65, 69]), (43, [59, 62, 65, 67])] * 2
    tune = [(0, 76, 1.5), (1.5, 74, .5), (2, 72, 2), (4, 69, 1.5), (5.5, 72, .5), (6, 76, 2), (8, 77, 1.5), (9.5, 76, .5), (10, 74, 2), (12, 71, 3), (15, 67, 1),
            (16, 76, 1), (17, 79, 1), (18, 76, 2), (20, 72, 1.5), (21.5, 69, .5), (22, 72, 2), (24, 74, 1), (25, 77, 1), (26, 74, 1), (27, 71, 1), (28, 72, 3.5)]

    def put(at, x, loud):
        k = int(at * beat * RATE)
        n = min(len(x), len(out) - k)
        out[k:k + n] += x[:n] * loud
        if n < len(x):
            out[: len(x) - n] += x[n:] * loud

    for bar, (low, notes) in enumerate(chords):
        for b in range(4):
            put(bar * 4 + b, decay(sine(hertz(low + (7 if b == 2 else 0) - (0 if b % 2 == 0 else 0)), 0.5), 0.35), 0.5 if b % 2 == 0 else 0.0)
            if b % 2:
                for note in notes:
                    put(bar * 4 + b, decay(sine(hertz(note), 0.3) + 0.3 * sine(hertz(note) * 2, 0.3), 0.16), 0.16)
            put(bar * 4 + b, hit(0.12, 3000, 9000, 0.04), 0.05)
    for at, note, long in tune:
        s = long * beat
        t = times(s + 0.1)
        f = hertz(note) * (1 + 0.006 * np.sin(2 * np.pi * 5.4 * t) * np.minimum(t * 2, 1))
        phase = 2 * np.pi * np.cumsum(f) / RATE
        put(at, shape(sum(np.sin(phase * k) / k ** 1.4 for k in range(1, 7)), 0.05, 0.12), 0.24)
    return radio(echo_loop(out, 1.0, 0.25))


def loop_vault_pips():
    """What a numbers station sends between numbers."""
    out = silence(6)
    for i, note in enumerate([79, 76, 72, 76, 79, 79]):
        out += mix(6, (i * 0.42, decay(sine(hertz(note), 0.4) + 0.4 * sine(hertz(note) * 3, 0.4), 0.3), 0.5))
    return radio(out + band(noise(6), 300, 3000) * 0.05)


def loop_vault_carrier():
    """An open line with somebody's room at the other end."""
    t = times(8)
    breath = band(noise(8), 250, 1100) * np.maximum(0, np.sin(2 * np.pi * t / 4)) ** 2 * 0.25
    return seamless(np.sin(2 * np.pi * 60 * t) * 0.05 + band(noise(8), 100, 500) * 0.12 + breath, 1.0)


def vault_beep():
    return shape(sine(880, 0.35), 0.01, 0.05)


def vault_flap():
    out = silence(0.8)
    for i in range(9):
        out += mix(0.8, (i * 0.07, hit(0.03, 900, 6000, 0.008), 0.7), (i * 0.07, ring(640, WOOD, 0.05), 0.4))
    return out


def vault_chime():
    return room(mix(2.6, (0, ring(523, BELL, 1.6), 0.6), (0.5, ring(659, BELL, 1.6), 0.6), (1.0, ring(392, BELL, 1.6), 0.7)), 1.0, 0.2)


def vault_dog():
    """The lever of a blast door going home."""
    return room(mix(1.2, (0, shape(band(noise(0.22), 300, 2400), 0.06, 0.04), 0.4), (0.24, ring(145, STEEL, 0.9), 1.0), (0.24, hit(0.09, 150, 2800, 0.03), 0.9)), 1.2, 0.3)


def vault_tin():
    return mix(0.9, (0, shape(band(noise(0.35), 1400, 7000), 0.03, 0.05), 0.5), (0.36, ring(610, METAL, 0.45), 0.8), (0.4, ring(870, METAL, 0.3), 0.4))


def vault_pong_bat():
    """A rubber bat against a celluloid ball."""
    return mix(0.16, (0, ring(820, [(1, 1, 0.035), (1.9, 0.5, 0.02), (3.3, 0.2, 0.01)], 0.12), 1.0), (0, hit(0.03, 500, 4200, 0.006), 0.6))


def vault_pong_table():
    """The ball on a painted table."""
    return mix(0.16, (0, ring(1180, [(1, 1, 0.03), (2.3, 0.4, 0.014)], 0.12), 1.0), (0, ring(240, WOOD, 0.1), 0.5), (0, hit(0.02, 1200, 7000, 0.004), 0.5))


def vault_marble_tap():
    """A glass marble on a strip of tin."""
    return mix(0.3, (0, ring(1720, METAL, 0.14) * 0.6, 0.8), (0, ring(4300, GLASS, 0.05), 0.4), (0, hit(0.02, 2500, 9000, 0.004), 0.5))


def vault_marble_jar():
    """A marble drops into a jam jar and settles."""
    x = silence(1.1)
    for at, loud in ((0, 1.0), (0.11, 0.55), (0.19, 0.32), (0.245, 0.2), (0.28, 0.12)):
        x += mix(1.1, (at, ring(2350, GLASS, 0.6), loud), (at, hit(0.015, 3000, 9000, 0.003), 0.4 * loud))
    return x


def vault_marble_floor():
    """A marble hops on linoleum and is caught."""
    x = silence(0.9)
    for at, loud in ((0, 1.0), (0.2, 0.6), (0.34, 0.36), (0.44, 0.2), (0.5, 0.12)):
        x += mix(0.9, (at, ring(980, WOOD, 0.1), loud), (at, ring(3900, GLASS, 0.04), 0.25 * loud))
    return x


def main():
    made = {name: made_by for name, made_by in globals().items() if name.startswith(("vault_", "loop_vault_"))}
    wanted = sys.argv[1:] or [name for name in made if not (OUT / f"{name}.ogg").exists()]
    for name in wanted:
        save(name, made[name](), peak=0.6, quality=1 if name.startswith("loop_") else 2)
        print(name)
    path = OUT.parent.parent / "docs/assets.csv"
    with path.open() as file:
        rows = {row["path"]: row for row in csv.DictReader(file)}
    for name in made:
        place = f"art/sounds/{name}.ogg"
        rows[place] = {"path": place, "description": (made[name].__doc__ or name.replace("_", " ")).strip().rstrip("."), "source": "tools/audio/basement_vault.py", "author": "Skyrise", "licence": "Own work"}
    with path.open("w", newline="") as file:
        writer = csv.DictWriter(file, ["path", "description", "source", "author", "licence"], lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows.values())


if __name__ == "__main__":
    main()
