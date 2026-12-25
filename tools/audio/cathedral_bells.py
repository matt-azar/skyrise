#!/usr/bin/env python3
"""The cathedral's bells, clock, ropes and birds. Writes art/sounds/cathedral_bells_*.ogg.

  tools/audio/cathedral_bells.py [NAME...]    all, or the groups named: ring_of_eight carillon clock small air
  tools/audio/cathedral_bells.py --check      measures the partials of the saved bells

A bell is tuned the English way: hum an octave under the prime, a minor third, a fifth and
the nominal an octave above it. Its note is heard half way up to the nominal. Every partial
is a pair a little apart, because no casting is quite round, and that is the slow beating.
"""
import subprocess
import sys

from synth import *

JUST = [2, 15 / 8, 5 / 3, 3 / 2, 4 / 3, 5 / 4, 9 / 8, 1] # Treble to tenor, a major scale down
TENOR = 349.23 # F4
CARILLON = list(range(72, 97, 3)) # Every third of 25 bells, C5 to C7. The game bends them by a semitone.
# Ratio to the prime, loudness, seconds to fade by 60 dB on a tenor, how far apart its pair is, in hertz
PARTIALS = [(0.5, 0.42, 24, 0.22), (1.0, 0.55, 13, 0.45), (1.2, 0.62, 12, 0.62), (1.5, 0.16, 6, 0.8), (2.0, 1.0, 6.5, 0.9),
            (2.51, 0.2, 2.6, 1.3), (2.66, 0.2, 2.2, 1.5), (3.01, 0.52, 3.2, 1.6), (4.17, 0.36, 1.7, 2.2), (5.44, 0.22, 1.0, 2.8), (6.8, 0.13, 0.6, 3.4), (8.22, 0.08, 0.4, 4), (9.7, 0.05, 0.3, 5)]


def bell(prime, seconds, hard=1.0, seed=0):
    own = np.random.default_rng(900 + seed)
    t = times(seconds)
    out = np.zeros_like(t)
    fade = (TENOR / prime) ** 0.65 # Small bells die sooner.
    for i, (ratio, loud, long, apart) in enumerate(PARTIALS):
        if prime * ratio > 15000:
            continue
        loud *= hard ** max(0, i - 4)
        apart *= (0.75 + 0.5 * own.random()) * (prime / TENOR) ** 0.4
        weak = 0.35 + 0.35 * own.random()
        for side, part in ((-0.5, 1.0), (0.5, weak)): # Loudness is that of the pair together.
            out += loud * part / (1 + weak) * np.sin(2 * np.pi * (prime * ratio + side * apart) * t + own.random() * 6.28) * 10 ** (-3 * t / (long * fade))
    knock = band(own.uniform(-1, 1, len(t)), 900, 6500) * np.exp(-t * 260) * 0.8 * hard
    out = (out + knock) * np.minimum(t / 0.0012, 1)
    return shape(out, 0.0005, min(1.6, seconds / 3))


def ring_of_eight():
    for n, ratio in enumerate(JUST):
        prime = TENOR * ratio
        x = bell(prime, 8.0, seed=n)
        # Louder outside of the frame: a little of the belfry's boards.
        save(f"cathedral_bells_ring_{n + 1}", room(x, 0.7, 0.16, 3200, tail=False), 0.75, 3)
        low = band(band(x, None, 1150), 90, 1500) # Through a floor: the knock is gone and the hum comes first.
        save(f"cathedral_bells_low_{n + 1}", shape(room(low, 1.8, 0.45, 1100, tail=False), 0.02, 1.6), 0.6, 2)


def carillon():
    for note in CARILLON:
        save(f"cathedral_bells_small_{note}", room(bell(hertz(note), 5.0, 0.85, note), 0.7, 0.14, 3600, tail=False), 0.65, 3)


def clock():
    def clunk(pitch, seed, heavy):
        own = np.random.default_rng(seed)
        t = times(0.5)
        x = sum(l * np.sin(2 * np.pi * pitch * r * t) * np.exp(-t * d) for r, l, d in ((1, 1, 30), (2.3, 0.6, 42), (3.9, 0.45, 60), (7.1, 0.3, 90)))
        return x + band(own.uniform(-1, 1, len(t)), 700, 4200) * np.exp(-t * 170) * heavy
    save("cathedral_bells_tick", room(clunk(168, 1, 1.0), 0.6, 0.22, 3000), 0.5)
    save("cathedral_bells_tock", room(clunk(139, 2, 0.9), 0.6, 0.22, 2600), 0.5)
    click = band(noise(0.09), 900, 5200) * np.exp(-times(0.09) * 75)
    pawl = mix(0.24, (0, click, 1), (0.012, ring_metal(620, 0.16), 0.5))
    save("cathedral_bells_pawl", room(pawl, 0.4, 0.15), 0.5)
    lift = mix(1.0, (0, clunk(120, 4, 0.8), 0.8), (0.16, clunk(96, 5, 1.0), 0.9), (0.3, band(noise(0.5), 200, 1400) * np.exp(-times(0.5) * 7), 0.16))
    save("cathedral_bells_lift", room(lift, 0.6, 0.2), 0.55)
    t = times(2.2) # The train running between blows, with its fly beating the air
    teeth = sum(mix(2.2, *[(i / 31 + 0.004 * dice.random(), click, 0.25 + 0.2 * dice.random())]) for i in range(64))
    air = band(noise(2.2), 90, 700) * (0.5 + 0.5 * np.sin(2 * np.pi * 7.5 * t)) ** 2
    save("cathedral_bells_train", shape(teeth + air * 0.5, 0.12, 0.4), 0.4)
    ring_low = clunk(82, 9, 0.7) * 0.7
    save("cathedral_bells_hammer", room(ring_low, 0.5, 0.2), 0.4)


def ring_metal(pitch, seconds):
    t = times(seconds)
    return sum(l * np.sin(2 * np.pi * pitch * r * t) * np.exp(-t * d) for r, l, d in ((1, 1, 26), (2.76, 0.6, 40), (5.4, 0.3, 60)))


def small():
    t = times(1.1) # A sally through the hands, and the rope going up after it
    rush = band(noise(1.1), 500, 3800) * (np.exp(-((t - 0.16) / 0.09) ** 2) + 0.55 * np.exp(-((t - 0.62) / 0.2) ** 2))
    save("cathedral_bells_rope", rush, 0.32)
    t = times(1.5) # Gudgeons, wheel and frame under a swinging bell
    creak = band(np.sign(np.sin(2 * np.pi * np.cumsum(38 + 26 * np.sin(np.pi * t / 1.5)) / RATE)) * (0.6 + 0.4 * noise(1.5)), 160, 900)
    rumble = band(noise(1.5), 40, 190)
    save("cathedral_bells_swing", shape((creak * 0.35 + rumble * 1.6) * np.sin(np.pi * t / 1.5) ** 1.5, 0.05, 0.2), 0.42)
    baton = mix(0.3, (0, ring_wood(190), 1), (0.03, ring_wood(133), 0.6))
    save("cathedral_bells_baton", baton, 0.4)
    save("cathedral_bells_latch", mix(0.4, (0, ring_wood(260), 0.7), (0.09, ring_wood(210), 1)), 0.4)
    puff = band(noise(0.9), 300, 1900) * np.minimum(times(0.9) / 0.1, 1) * np.exp(-times(0.9) * 4)
    save("cathedral_bells_tube", puff + 0.25 * sine(410, 0.9) * np.exp(-times(0.9) * 5), 0.35)
    save("cathedral_bells_oil", mix(0.5, *[(0.05 + k * 0.13, ring_wood(900 - 90 * k), 0.8) for k in range(3)]), 0.25)


def ring_wood(pitch):
    t = times(0.24)
    return sum(l * np.sin(2 * np.pi * pitch * r * t) * np.exp(-t * d) for r, l, d in ((1, 1, 38), (2.7, 0.5, 60), (5.1, 0.25, 90))) + band(noise(0.24), 600, 5000) * np.exp(-t * 150) * 0.5


def air():
    flaps = silence(1.6)
    for k in range(15):
        flap = band(noise(0.075), 250, 2600) * np.sin(np.pi * times(0.075) / 0.075) ** 2
        flaps = flaps + mix(1.6, (0.03 + k * (0.075 + 0.0016 * k), flap, np.exp(-k * 0.13)))
    save("cathedral_bells_flap", room(flaps, 0.5, 0.15), 0.45)
    def coo(pitch, long):
        t = times(long)
        f = pitch * (1 + 0.09 * np.sin(np.pi * t / long)) + 5 * np.sin(2 * np.pi * 24 * t)
        return band(shape(sine(f, long) + 0.25 * sine(f * 2, long), 0.05, 0.09) * (0.72 + 0.28 * np.sin(2 * np.pi * 24 * t)), 200, 1500)
    save("cathedral_bells_coo", room(mix(2.4, (0, coo(305, 0.34), 0.6), (0.42, coo(345, 0.75), 1), (1.28, coo(312, 0.3), 0.6), (1.66, coo(296, 0.36), 0.5)), 0.8, 0.3, 1800), 0.4)
    t = times(0.17) # A jackdaw's "tchack"
    chack = band((np.sign(sine(slide(1250, 820, 0.17), 0.17)) * 0.5 + noise(0.17) * 0.7) * np.exp(-((t - 0.05) / 0.045) ** 2), 900, 4200)
    save("cathedral_bells_jackdaw", room(mix(0.8, (0, chack, 1), (0.3, chack, 0.7)), 0.7, 0.25), 0.4)
    x = band(noise(14), 110, 520) * (0.6 + 0.4 * np.sin(2 * np.pi * np.arange(14 * RATE) / RATE / 6.5)) + 0.18 * band(noise(14), 620, 760, 1) * (0.5 + 0.5 * np.sin(2 * np.pi * np.arange(14 * RATE) / RATE / 4.3 + 1))
    save("loop_cathedral_bells_wind", seamless(x, 2.0), 0.3)


def check():
    """Finds each partial in the saved files and gives its error in cents."""
    worst = 0.0
    for name, prime in [(f"cathedral_bells_ring_{n + 1}", TENOR * r) for n, r in enumerate(JUST)] + [(f"cathedral_bells_small_{n}", hertz(n)) for n in CARILLON]:
        raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(OUT / f"{name}.ogg"), "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-"], capture_output=True, check=True).stdout
        x = np.frombuffer(raw, "<f4")[int(0.05 * RATE):int(3.5 * RATE)]
        size = 1 << 20
        power = np.abs(np.fft.rfft(x * np.hanning(len(x)), size))
        line = []
        for label, ratio in (("hum", 0.5), ("prime", 1), ("tierce", 1.2), ("quint", 1.5), ("nominal", 2)):
            wanted = prime * ratio
            a, b = (int(wanted * k * size / RATE) for k in (0.985, 1.015))
            found = np.sum(np.arange(a, b) * power[a:b] ** 2) / np.sum(power[a:b] ** 2) * RATE / size
            cents = 1200 * np.log2(found / wanted)
            worst = max(worst, abs(cents))
            line.append(f"{label} {found:.1f} ({cents:+.1f})")
        print(f"{name}: " + ", ".join(line))
    print(f"worst error {worst:.1f} cents")


if __name__ == "__main__":
    if "--check" in sys.argv:
        check()
    else:
        for job in (ring_of_eight, carillon, clock, small, air):
            if len(sys.argv) < 2 or job.__name__ in sys.argv[1:]:
                job()
