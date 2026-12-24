#!/usr/bin/env python3
"""Makes the sounds of the television station's dressing rooms and sound effects stage.

  tools/audio/tv_dressing.py            Make whatever is missing
  tools/audio/tv_dressing.py tv_foley_gong

Works like tools/audio/sounds.py: each function's name is its file's name.
"""
import sys

from synth import *


def _hits(length, count, make, spread=None):
    spread = spread or length * 0.7
    return mix(length, *[(dice.random() * spread, make(), 0.35 + 0.65 * dice.random()) for _ in range(count)])


def _crackle(seconds, density, low, high):
    grains = (dice.random(int(seconds * RATE)) < density / RATE) * dice.uniform(-1, 1, int(seconds * RATE))
    return band(grains, low, high)


# Makeup

def tv_makeup_spray():
    return shape(band(noise(0.55), 2600, 11000), 0.03, 0.18)


def tv_makeup_puff():
    return mix(0.5, *[(i * 0.13, shape(band(noise(0.12), 200, 1900), 0.02, 0.08), 0.9 - i * 0.2) for i in range(3)])


def tv_makeup_brush():
    return mix(0.7, *[(i * 0.17, shape(band(noise(0.13), 1800, 7000), 0.04, 0.07), 0.8) for i in range(4)])


def tv_makeup_wipe():
    squeak = sine(slide(900, 1500, 0.3, 0.7), 0.3) * 0.12
    return mix(0.9, (0, shape(band(noise(0.35), 900, 5000), 0.08, 0.15), 0.7), (0.05, shape(squeak, 0.05, 0.1), 1), (0.42, shape(band(noise(0.35), 900, 5000), 0.08, 0.15), 0.7))


def tv_makeup_hanger():
    return mix(0.55, (0, shape(band(noise(0.22), 1500, 7000), 0.03, 0.12), 0.35), (0.12, ring(2700, METAL, 0.3), 0.35), (0.2, ring(2350, METAL, 0.25), 0.2))


def tv_makeup_ratchet():
    return mix(0.6, *[(i * 0.055, decay(band(noise(0.04), 900, 5200), 0.012), 0.8) for i in range(8)])


def _motor(seconds, pitch, low, high, breath):
    t = times(seconds)
    hum = sum(np.sin(2 * np.pi * pitch * k * t) / k for k in (1, 2, 3, 4, 6))
    return hum * 0.16 + band(noise(seconds), low, high) * breath


def loop_tv_makeup_dryer():
    return seamless(_motor(3, 210, 500, 6500, 0.8), 0.5)


def loop_tv_makeup_hood():
    return seamless(_motor(4, 96, 120, 1500, 0.8), 0.6)


# The star's room

def tv_star_music_box():
    """A slow little waltz that stops before its last note."""
    tune = [(0, 76, 1), (1, 79, 1), (2, 84, 1), (3, 83, 2), (5, 79, 1), (6, 81, 1), (7, 77, 1), (8, 74, 1), (9, 76, 3),
            (12, 76, 1), (13, 79, 1), (14, 84, 1), (15, 88, 2), (17, 86, 1), (18, 84, 1), (19, 83, 1), (20, 81, 1), (21, 83, 2)]
    low = [(0, 60), (3, 55), (6, 53), (9, 60), (12, 60), (15, 57), (18, 53), (21, 55)]
    parts, at = [], 0.0
    beats = [0.0]
    for i in range(26):  # The spring runs down.
        at += 0.36 + 0.011 * i
        beats.append(at)
    for start, note, _ in tune:
        parts.append((beats[start], ring(hertz(note + 12), [(1, 1, 1.5), (2.01, 0.3, 0.7), (5.4, 0.2, 0.15)], 1.8), 0.6))
    for start, note in low:
        for k, up in enumerate((0, 7, 12)):
            parts.append((beats[start + k], ring(hertz(note + 12 + up), [(1, 1, 1.0), (3.9, 0.12, 0.2)], 1.3), 0.28))
    return room(mix(beats[-1] + 1.4, *parts), 0.7, 0.2)


def tv_star_beep():
    return shape(sine(1000, 0.45), 0.005, 0.02) * 0.6


def tv_star_key():
    return mix(0.25, (0, decay(band(noise(0.05), 500, 3600), 0.018), 1), (0.07, decay(band(noise(0.05), 300, 2000), 0.02), 0.6))


def tv_star_card():
    return mix(0.35, (0, shape(band(noise(0.16), 1200, 7500), 0.02, 0.1), 0.7), (0.15, decay(band(noise(0.06), 400, 3000), 0.02), 0.5))


def loop_tv_star_radio():
    """Late dance music from far away, for a small wooden radio."""
    chords = [(50, [65, 69, 72, 76]), (43, [65, 69, 71, 76]), (48, [64, 67, 71, 74]), (45, [61, 67, 70, 76])] * 2
    keys, low, lead = [], [], []
    for bar, (root, notes) in enumerate(chords):
        b = bar * 4
        low += [(b, root - 12 + 12, 1.8, .8), (b + 2, root + 7, 1.8, .6)]
        keys += [(b + s, n, 0.7, 0.24) for s in (1, 3) for n in notes]
    for s, n, l in [(0, 77, 2.5), (3, 76, 1), (4, 74, 1.5), (6, 71, 2), (8, 72, 3), (12, 73, 1.5), (14, 76, 2), (16, 81, 2.5), (19, 79, 1), (20, 77, 2), (22, 74, 2), (24, 76, 4), (29, 74, 1), (30, 73, 2)]:
        lead.append((s, n, l, 0.55))
    x = play(strings, [(s, n, 3.5, 0.2) for s, n, _, _ in keys[::8]], 84, 32) * 0.4 + play(piano, keys, 84, 32) * 0.7
    x += play(bass, low, 84, 32) * 0.7 + play(clarinet, lead, 84, 32)
    x = band(echo_loop(x, 1.4, 0.4, 2400), 260, 3300)
    x /= np.max(np.abs(x))
    return x * 0.8 + _crackle(len(x) / RATE + 0.01, 14, 800, 5000)[: len(x)] * 0.5 + band(noise(len(x) / RATE + 0.01), 500, 3500)[: len(x)] * 0.02


# The sound effects stage

def tv_foley_thunder():
    t = times(3.4)
    wobble = 1 + 0.5 * np.sin(2 * np.pi * (5.5 - t * 0.7) * t) + 0.25 * np.sin(2 * np.pi * 11.3 * t)
    rumble = band(noise(3.4), 35, 260, 3) * 2.2 + band(noise(3.4), 260, 1500) * 0.35 * np.exp(-t * 1.6)
    sheet = sum(np.sin(2 * np.pi * f * t + 3 * np.sin(2 * np.pi * 4.7 * t)) * a for f, a in ((71, .5), (113, .4), (167, .25))) * 0.35
    return room(shape((rumble + sheet) * wobble * np.exp(-t * 1.15), 0.02, 0.5), 1.2, 0.3, 1500)


def tv_foley_thunder_small():
    t = times(1.3)
    return shape((band(noise(1.3), 40, 420, 2) * 1.8) * (1 + 0.6 * np.sin(2 * np.pi * 9 * t)) * np.exp(-t * 3.4), 0.01, 0.2)


def loop_tv_foley_wind():
    x = band(noise(6), 280, 900, 2) + band(noise(6), 700, 1300, 3) * 0.6 + band(noise(6), 90, 300) * 0.4
    return seamless(x, 1.0)


def tv_foley_shoe():
    return mix(0.3, (0, decay(band(noise(0.09), 120, 1700), 0.035), 1), (0, ring(150, WOOD, 0.2), 0.7), (0.055, decay(band(noise(0.06), 500, 3500), 0.02), 0.4))


def tv_foley_coconut():
    return mix(0.35, (0, ring(620, [(1, 1, .07), (1.9, .5, .05), (3.1, .2, .03)], 0.25), 1), (0, decay(band(noise(0.03), 900, 4000), 0.01), 0.4))


def tv_foley_gravel():
    return _hits(0.42, 34, lambda: decay(band(noise(0.045), 1100, 7500), 0.014), 0.2)


def tv_foley_plank():
    return mix(0.4, (0, ring(128, WOOD, 0.35), 1), (0, decay(band(noise(0.08), 100, 900), 0.04), 0.8), (0.07, ring(210, WOOD, 0.2), 0.25))


def tv_foley_marble():
    return room(mix(0.25, (0, decay(band(noise(0.05), 1400, 8000), 0.014), 1), (0, ring(1150, WOOD, 0.12), 0.45)), 0.5, 0.22)


def tv_foley_leaves():
    return _hits(0.5, 26, lambda: shape(band(noise(0.06), 2500, 10000), 0.01, 0.03), 0.3)


def tv_foley_creak():
    n = 1.7
    pitch = 16 + 26 * np.abs(np.sin(np.linspace(0.3, 2.9, int(n * RATE)))) + 3 * band(noise(n), high=6) * 20
    ticks = np.maximum(sine(pitch, n), 0) ** 12
    body = sum(band(ticks, f * 0.93, f * 1.07) * a for f, a in ((430, 1), (870, .9), (1480, .7), (2300, .35)))
    return room(shape(body, 0.1, 0.3), 0.6, 0.2)


def tv_foley_door():
    return room(mix(0.7, (0, decay(band(noise(0.05), 900, 4500), 0.014), 0.45), (0.1, decay(band(noise(0.25), 60, 650), 0.09), 1), (0.1, ring(92, WOOD, 0.5), 0.9), (0.14, ring(1900, METAL, 0.15), 0.12)), 0.5, 0.2)


def tv_foley_lock():
    return mix(0.6, (0, ring(2300, METAL, 0.12), 0.3), (0.07, decay(band(noise(0.04), 1000, 5000), 0.012), 0.8), (0.26, ring(640, METAL, 0.15), 0.4), (0.26, decay(band(noise(0.07), 300, 3000), 0.03), 1))


def tv_foley_keys():
    return _hits(0.75, 13, lambda: ring(dice.uniform(3000, 6400), METAL, 0.22), 0.5)


def tv_foley_bolt():
    return mix(0.45, (0, shape(band(noise(0.16), 700, 4200), 0.02, 0.04), 0.5), (0.16, ring(410, METAL, 0.22), 0.6), (0.16, decay(band(noise(0.06), 200, 2500), 0.025), 1))


def tv_foley_bell():
    return room(ring(1480, BELL, 1.5), 0.6, 0.2)


def tv_foley_doorbell():
    one = [(1, 1, 1.1), (2.0, .35, .6), (3.0, .2, .3), (5.4, .1, .1)]
    return room(mix(1.9, (0, ring(660, one, 1.3), 0.8), (0.42, ring(523, one, 1.4), 0.8)), 0.6, 0.2)


def tv_foley_buzzer():
    return shape(band(np.sign(sine(118, 0.5)) * 0.6 + noise(0.5) * 0.15, 90, 2600), 0.01, 0.04)


def tv_foley_whistle():
    n = 1.1
    pitch = np.concatenate([slide(620, 1750, 0.55, 1.2), slide(1750, 520, 0.55, 0.8)])
    pitch = pitch * (1 + 0.012 * np.sin(2 * np.pi * 6 * times(n))[: len(pitch)])
    return room(shape(sine(pitch, n) + 0.12 * band(noise(n), 1200, 5000)[: len(pitch)], 0.04, 0.12), 0.5, 0.15)


def tv_foley_washboard():
    strokes = []
    for start, count in ((0, 9), (0.26, 9)):
        strokes += [(start + i * 0.017, ring(1500 + 40 * i, METAL, 0.05), 0.5) for i in range(count)]
        strokes += [(start + i * 0.017, decay(band(noise(0.02), 1800, 7000), 0.006), 0.6) for i in range(count)]
    return mix(0.6, *strokes)


def tv_foley_gong():
    parts = [(1, 1, 3.6), (1.31, .7, 3.1), (1.68, .6, 2.8), (2.13, .55, 2.4), (2.72, .4, 1.9), (3.4, .35, 1.5), (4.6, .25, 1.0), (6.2, .15, .7)]
    x = ring(98, parts, 4.6, 0.01)
    t = times(4.6)
    wash = band(noise(4.6), 400, 4200) * np.minimum(t / 0.35, 1) * np.exp(-t * 1.7) * 0.18
    return room(x * (1 + 0.15 * np.sin(2 * np.pi * 3.1 * t)) + wash, 1.0, 0.25)


def loop_tv_foley_fire():
    x = _crackle(4.5, 260, 1500, 9000) * 2.2 + _crackle(4.5, 24, 500, 4000) * 4 + band(noise(4.5), 2000, 8000) * 0.05
    return seamless(x, 0.5)


def tv_foley_car_door():
    return mix(0.7, (0, decay(band(noise(0.05), 800, 4000), 0.015), 0.35), (0.09, decay(band(noise(0.3), 45, 480), 0.12), 1.3), (0.09, ring(74, WOOD, 0.4), 1), (0.12, ring(520, METAL, 0.25), 0.18))


def tv_foley_bicycle():
    return mix(0.95, *[(i * 0.062, ring(2350, [(1, 1, .5), (1.52, .6, .35), (2.6, .35, .2)], 0.6), 0.5 - 0.02 * i) for i in range(6)])


def tv_foley_tick():
    return mix(0.12, (0, ring(1750, WOOD, 0.1), 1), (0, decay(band(noise(0.02), 1500, 6000), 0.005), 0.5))


def tv_foley_splash():
    drops = [(0.08 + 0.55 * dice.random(), decay(sine(slide(f := dice.uniform(500, 1500), f * 1.9, 0.07), 0.07), 0.04), 0.3) for _ in range(14)]
    return room(mix(1.0, (0, decay(band(noise(0.5), 350, 5200), 0.22, 0.01), 1), (0.03, decay(sine(slide(190, 420, 0.16), 0.16), 0.1), 0.6), *drops), 0.4, 0.12)


def tv_foley_drip():
    return room(decay(sine(slide(760, 1650, 0.09, 1.6), 0.09), 0.05), 0.5, 0.3)


def tv_foley_chains():
    return _hits(0.95, 24, lambda: ring(dice.uniform(1300, 3300), METAL, 0.18), 0.7)


def loop_tv_foley_rain():
    return seamless(_crackle(5, 900, 1800, 9000) * 1.6 + band(noise(5), 2500, 9000) * 0.12, 0.6)


def loop_tv_foley_reel():
    t = times(4)
    x = band(noise(4), 150, 1100) * (0.5 + 0.2 * np.sin(2 * np.pi * 1.5 * t))
    x += sum(mix(4, (i * 0.5, decay(band(noise(0.04), 900, 3500), 0.012), 0.35)) for i in range(8))
    return seamless(np.concatenate([x, x])[: int(5 * RATE)], 1.0)


def loop_tv_foley_projector():
    x = silence(3)
    for i in range(48):
        x += mix(3, (i / 16, decay(band(noise(0.05), 600, 4200), 0.014), 0.6 + 0.2 * (i % 2)))
    t = times(3)
    return x + np.sin(2 * np.pi * 120 * t) * 0.05 + band(noise(3), 200, 900) * 0.05


QUIET = {"loop_tv_star_radio": 0.6, "loop_tv_foley_reel": 0.4, "loop_tv_foley_projector": 0.45, "tv_foley_tick": 0.5, "tv_star_beep": 0.4}


def main():
    wanted = sys.argv[1:]
    here = [name for name, made in globals().items() if callable(made) and getattr(made, "__module__", "") == "__main__"
            and name.startswith(("tv_", "loop_tv_"))]
    for name in here:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), QUIET.get(name, 0.7), 1)
            print("made", name)


if __name__ == "__main__":
    main()
