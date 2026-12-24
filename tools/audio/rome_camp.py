#!/usr/bin/env python3
"""Makes the sounds of the Roman camp in art/sounds: a lute, horns, a drum, horses and small things.

  tools/audio/rome_camp.py          Make whatever is missing
  tools/audio/rome_camp.py NAME     Make these again
"""
import sys

from synth import *

# The lute's strings, low to high: four basses and eight for the tune. D minor.
LUTE = [50, 53, 55, 57, 62, 64, 65, 67, 69, 70, 72, 74]


def string(note, seconds, soft=0.5):
    """One plucked gut string. Twice as many samples as it needs keeps it in tune."""
    rate = RATE * 2
    period = rate / hertz(note)
    whole = int(period)
    burst = np.zeros(int(seconds * rate))
    pick = dice.uniform(-1, 1, whole)
    pick = np.convolve(np.concatenate([pick, pick, pick]), np.ones(9) / 9, "same")[whole:2 * whole]
    pick = pick - np.roll(pick, int(whole * 0.17)) * 0.8 # Plucked near the bridge.
    burst[:whole] = pick
    part = period - whole
    loss = 0.4988 - 0.0016 * (hertz(note) / 440)
    a = np.zeros(whole + 3)
    a[0] = 1
    for i, w in ((0, soft * (1 - part)), (1, soft * part + (1 - soft) * (1 - part)), (2, (1 - soft) * part)):
        a[whole + i] -= w * loss * 2
    x = lfilter([1], a, burst)
    return x[::2][: int(seconds * RATE)]


def lute(note):
    n = 2.9 if note < 60 else 2.3
    x = string(note, n) + 0.75 * np.concatenate([silence(0.012), string(note, n) if note > 60 else string(note + 12, n) * 0.5])[: int(n * RATE)]
    body = band(x, 180, 420) * 0.7 + band(x, 700, 1200) * 0.35 # The bowl answers.
    knock = mix(n + 0.01, (0, decay(ring(148, [(1, 1, 0.09), (2.3, 0.4, 0.05)], 0.2), 0.1), 1))[: len(x)]
    x = band(x, 70, 5200, 1) / np.abs(x).max() + body / np.abs(x).max() + knock * 0.12
    return shape(room(x, 0.5, 0.18, 3000, tail=False), 0.001, 0.6)


for i, note in enumerate(LUTE):
    globals()[f"rome_camp_lute_{i}"] = lambda note=note: lute(note)


def rome_camp_peg():
    """A tight wooden peg, turned."""
    x = silence(0.4)
    for i in range(7):
        x = mix(0.4, (0, x, 1), (0.02 + i * 0.045 * dice.uniform(0.8, 1.2), decay(ring(dice.uniform(700, 900), WOOD, 0.08), 0.03), dice.uniform(0.4, 1)))
    return x


# --- Horns

def cornu(note, seconds, rough=1.0):
    f, t = hertz(note), times(seconds)
    wobble = 1 + 0.004 * np.sin(2 * np.pi * 5.1 * t) + 0.004 * band(noise(seconds), None, 9) * 14
    phase = 2 * np.pi * np.cumsum(f * wobble) / RATE
    x = sum(np.sin(phase * k + k * 0.3) * w for k, w in zip(range(1, 13), (0.8, 1, 0.95, 0.8, 0.62, 0.5, 0.36, 0.26, 0.18, 0.12, 0.08, 0.05)))
    return np.tanh(x * 0.55 * rough) + band(noise(seconds), 500, 2400) * 0.05


HORN = [46, 53, 58, 62] # The notes one long brass tube has.
for i, note in enumerate(HORN):
    globals()[f"loop_rome_camp_horn_{i}"] = lambda note=note: seamless(cornu(note, 2.6), 0.6)


def answer(notes):
    out = silence(sum(n[1] for n in notes) + 0.3)
    at = 0.0
    for i, long in notes:
        x = shape(cornu(HORN[i], long * 1.05, 0.8), 0.09, 0.16)
        out = mix(len(out) / RATE, (0, out, 1), (at, x, 1))
        at += long
    return room(band(out, 120, 1300), 3.2, 1.6, 1100)


def rome_camp_answer_0():
    return answer([(1, 0.7), (2, 1.6)])


def rome_camp_answer_1():
    return answer([(2, 0.5), (1, 0.5), (0, 1.9)])


def rome_camp_answer_2():
    return answer([(0, 0.6), (1, 0.6), (2, 0.6), (3, 2.0)])


# --- Drill

def rome_camp_drum():
    x = decay(sine(slide(118, 66, 0.7, 0.35), 0.7), 0.4) + decay(band(noise(0.7), 90, 900), 0.09) * 0.7
    return room(x, 0.9, 0.3, 1200)


def rome_camp_drum_low():
    x = decay(sine(slide(82, 46, 0.9, 0.35), 0.9), 0.55) + decay(band(noise(0.9), 60, 500), 0.12) * 0.6
    return room(x, 0.9, 0.3, 900)


def rattle(seconds, hits, low, high):
    x = silence(seconds)
    for _ in range(hits):
        x = mix(seconds, (0, x, 1), (abs(dice.normal(0.05, 0.045)), ring(dice.uniform(low, high), METAL, 0.3, 0.04) * 0.4 + decay(ring(dice.uniform(170, 260), WOOD, 0.3), 0.08), dice.uniform(0.3, 1)))
    return x


def rome_camp_arms():
    """One hollow man moves his shield and spear."""
    return rattle(0.5, 5, 1100, 2300)


def rome_camp_shields():
    """A whole line strikes its shields."""
    return room(rattle(0.8, 16, 500, 1500) + mix(0.8, (0.04, decay(band(noise(0.5), 100, 700), 0.16), 2.4)), 0.8, 0.25)


def rome_camp_crest():
    """A helmet nods onto its post."""
    return mix(0.8, (0, ring(410, METAL, 0.6, 0.02), 0.8), (0.17, ring(430, METAL, 0.5, 0.02), 0.45), (0.27, ring(425, METAL, 0.4, 0.02), 0.25), (0.33, ring(425, METAL, 0.4, 0.02), 0.15))


def rome_camp_knock_shield():
    return room(mix(0.7, (0, ring(155, [(1, 1, 0.22), (1.7, 0.7, 0.14), (2.9, 0.4, 0.08), (6.1, 0.2, 0.05)], 0.6), 1), (0, decay(band(noise(0.2), 400, 2500), 0.03), 0.5)), 0.5, 0.2)


# --- Horses, behind the canvas

def rome_camp_snort():
    n = 1.1
    flutter = 0.55 + 0.45 * np.sin(2 * np.pi * np.cumsum(slide(32, 19, n)) / RATE)
    x = band(noise(n), 220, 1700) * flutter * np.interp(times(n), [0, 0.06, 0.4, n], [0, 1, 0.5, 0])
    return x + band(noise(n), 90, 260) * flutter * 0.8 * np.interp(times(n), [0, 0.1, n], [0, 1, 0])


def rome_camp_munch():
    x = silence(3.4)
    for i in range(6):
        for part in (0, 0.13):
            g = band(noise(0.22), 300, dice.uniform(1800, 3200)) * np.repeat(dice.uniform(0, 1, 22), int(0.01 * RATE))[: int(0.22 * RATE)]
            x = mix(3.4, (0, x, 1), (0.05 + i * 0.52 + part + dice.uniform(0, 0.03), shape(g, 0.03, 0.08), 1 - part * 3))
    return x


def rome_camp_stamp():
    thud = lambda: decay(sine(slide(95, 50, 0.3, 0.4), 0.3), 0.16) + decay(band(noise(0.3), 80, 700), 0.05)
    return mix(1.0, (0, thud(), 1), (0.34, thud(), 0.5)) + mix(1.0, (0.36, ring(2300, METAL, 0.3), 0.06))


def rome_camp_nicker():
    n = 1.2
    f = np.interp(times(n), [0, 0.15, 0.6, n], [170, 330, 260, 150]) * (1 + 0.11 * np.sin(2 * np.pi * 12.5 * times(n)))
    x = sum(np.sin(2 * np.pi * np.cumsum(f * k) / RATE) / k ** 0.8 for k in range(1, 9))
    pulse = 0.5 + 0.5 * np.sin(2 * np.pi * 12.5 * times(n) + 1)
    return band(x * pulse + band(noise(n), 300, 2000) * 0.6, 150, 2200) * np.interp(times(n), [0, 0.1, 0.7, n], [0, 1, 0.7, 0])


# --- Sleep

def breath(n, low, high, up):
    f = slide(low, high, n) if up else slide(high, low, n)
    return band(noise(n), 200, 1400) * np.sin(np.linspace(0, np.pi, int(n * RATE))) ** 1.4 * (0.75 + 0.25 * np.sin(2 * np.pi * np.cumsum(f)[: int(n * RATE)] / RATE))


def loop_rome_camp_breath():
    """A boy asleep."""
    x = mix(9.0, (0.2, breath(1.5, 3, 5, True), 0.7), (2.0, breath(1.9, 3, 5, False), 1), (4.7, breath(1.6, 3, 5, True), 0.65), (6.5, breath(1.9, 3, 5, False), 0.9))
    return band(x, 250, 1300)


def rome_camp_snore():
    n = 1.7
    pulse = np.maximum(np.sin(2 * np.pi * np.cumsum(slide(44, 30, n)) / RATE), 0) ** 3
    x = band(noise(n) * pulse, 110, 900) * np.interp(times(n), [0, 0.3, 1.2, n], [0, 0.7, 1, 0])
    return np.concatenate([x, silence(0.5), breath(1.4, 3, 5, False) * 0.35])


# --- Small things

def loop_rome_camp_pour():
    n, x = 2.4, silence(2.4)
    for _ in range(150):
        x = mix(n, (0, x, 1), (dice.uniform(0, n - 0.12), decay(sine(slide(dice.uniform(420, 900), dice.uniform(900, 1700), 0.09), 0.09), 0.05), dice.uniform(0.1, 0.5)))
    return seamless(x + band(noise(n), 500, 3000) * 0.12, 0.4)


def rome_camp_gulp():
    one = lambda f: decay(sine(slide(f, f * 0.55, 0.16, 0.5), 0.16), 0.1) + band(noise(0.16), 200, 900) * np.hanning(int(0.16 * RATE)) * 0.4
    return mix(1.1, (0.05, one(210), 1), (0.42, one(190), 1), (0.8, one(175), 0.8))


def rome_camp_goblet():
    return mix(0.5, (0, ring(980, METAL, 0.4, 0.02), 0.5), (0, decay(ring(210, WOOD, 0.2), 0.06), 1))


def rome_camp_coin():
    return mix(0.5, (0, ring(3900, METAL, 0.3, 0.05), 0.7), (0.05, ring(4300, METAL, 0.3, 0.05), 0.5), (0.02, decay(band(noise(0.1), 2000, 8000), 0.02), 0.4))


def rome_camp_stir():
    x = band(noise(1.0), 250, 1200) * np.hanning(RATE) * 0.5
    return mix(1.0, (0, x, 1), *[(dice.uniform(0.1, 0.8), decay(sine(slide(300, dice.uniform(500, 800), 0.07), 0.07), 0.05), 0.4) for _ in range(9)], (0.45, ring(620, METAL, 0.3), 0.12))


def loop_rome_camp_simmer():
    n, x = 6.0, silence(6.0)
    for _ in range(170):
        x = mix(n, (0, x, 1), (dice.uniform(0, n - 0.12), decay(sine(slide(dice.uniform(180, 340), dice.uniform(380, 640), 0.08), 0.08), 0.05), dice.uniform(0.1, 0.6)))
    return seamless(x, 0.6)


def rome_camp_drop():
    """Something goes into the pot."""
    return mix(0.6, (0, decay(sine(slide(260, 620, 0.12), 0.12), 0.08), 1), (0.02, decay(band(noise(0.4), 500, 3500), 0.12), 0.5), (0.16, decay(sine(slide(400, 700, 0.07), 0.07), 0.05), 0.5))


def rome_camp_slurp():
    n = 0.7
    return band(noise(n) * (0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(slide(28, 46, n)) / RATE)), 700, 3500) * np.interp(times(n), [0, 0.35, 0.6, n], [0, 1, 0.8, 0])


def stroke(up):
    n = 0.62
    x = noise(n) * np.interp(times(n), [0, 0.05, 0.5, n], [0, 1, 0.7, 0])
    grit = band(x, 2400, 7500) * 0.7 + band(x, 900, 1900) * 0.35
    ringing = sum(np.sin(2 * np.pi * np.cumsum(slide(f, f * (1.12 if up else 0.9), n)) / RATE) for f in (2210, 3470, 5120)) * 0.05
    return grit + ringing * np.interp(times(n), [0, 0.1, 0.5, n], [0, 1, 1, 0])


def rome_camp_stone_0():
    return stroke(True)


def rome_camp_stone_1():
    return stroke(False)


def rome_camp_slice():
    return mix(0.8, (0, shape(band(noise(0.25), 3000, 9000), 0.08, 0.12), 0.8), (0.12, ring(2650, [(1, 1, 0.7), (2.76, 0.4, 0.4)], 0.65), 0.25))


def loop_rome_camp_dice():
    x = silence(1.6)
    for _ in range(26):
        x = mix(1.6, (0, x, 1), (dice.uniform(0, 1.5), ring(dice.uniform(1300, 2100), WOOD, 0.1, 0.05) + ring(dice.uniform(300, 380), WOOD, 0.1) * 0.6, dice.uniform(0.3, 1)))
    return seamless(x, 0.2)


def rome_camp_dice():
    x = silence(1.1)
    at = 0.0
    while at < 0.8:
        x = mix(1.1, (0, x, 1), (at, ring(dice.uniform(1300, 2000), WOOD, 0.1, 0.05) + ring(170, [(1, 1, 0.12)], 0.1) * 0.6, 1 - at))
        at += dice.uniform(0.03, 0.12)
    return x


def rome_camp_scratch():
    """A stylus in wax."""
    x = silence(1.0)
    for i in range(7):
        x = mix(1.0, (0, x, 1), (i * 0.13 + dice.uniform(0, 0.03), shape(band(noise(0.1), 1200, 4200), 0.02, 0.04), dice.uniform(0.4, 1)))
    return x


def rome_camp_flap():
    x = band(noise(0.9), 120, 1500) * np.interp(times(0.9), [0, 0.07, 0.25, 0.4, 0.9], [0, 1, 0.3, 0.6, 0])
    return x + mix(0.9, (0.02, decay(sine(slide(90, 55, 0.2), 0.2), 0.12), 0.8))


def rome_camp_leather():
    return shape(band(noise(0.35), 300, 1800), 0.05, 0.2) * 0.7 + mix(0.35, (0.2, ring(1900, METAL, 0.12), 0.15))


def loop_rome_camp_night():
    """An army trying to sleep: wind in canvas and, far off, a hammer."""
    n = 18.0
    gust = np.interp(times(n), np.linspace(0, n, 13), np.append(dice.uniform(0.25, 1, 12), 0.5))
    x = band(noise(n), 90, 420) * gust * 0.8 + band(noise(n), 500, 1500) * gust ** 2 * 0.12
    for at in (4.0, 4.55, 5.1, 12.4, 12.95):
        x = mix(n, (0, x, 1), (at, room(band(ring(840, METAL, 0.4), 300, 1500), 1.4, 0.8, 1200), 0.02))
    return seamless(x, 1.5)


def rome_camp_step():
    """Hobnails in mud, somewhere behind you."""
    return decay(band(noise(0.35), 90, 1100), 0.1) + mix(0.35, (0.03, decay(band(noise(0.1), 1800, 4500), 0.03), 0.2))


MADE = {k: v for k, v in list(globals().items()) if k.startswith(("rome_camp", "loop_rome_camp"))}
for name in sys.argv[1:] or MADE:
    if sys.argv[1:] or not (OUT / f"{name}.ogg").exists():
        save(name, MADE[name](), peak=0.75, quality=1 if name.endswith("night") else 2)
        print(name, end=" ", flush=True)
