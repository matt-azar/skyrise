#!/usr/bin/env python3
"""Makes the sounds of the secret lab's posters, clocks, signs and calendars. All our own.

  tools/audio/lab_prints.py                    Make whatever is missing
  tools/audio/lab_prints.py lab_prints_tear    Make these again
"""
import sys

from synth import *


def _tick(low=1200, high=6000, fade=0.012):
	return decay(band(noise(0.06), low, high), fade, 0.0005)


def lab_prints_tick():
	return mix(0.12, (0, _tick(900, 5200, 0.006), 1), (0.004, ring(1900, METAL, 0.05), 0.14))


def lab_prints_paper():
	"""A stiff sheet, handled."""
	out = silence(0.55)
	for _ in range(46):
		i = int(0.42 * dice.random() * RATE)
		crackle = _tick(1500, 8500, 0.004 + 0.01 * dice.random()) * dice.uniform(0.1, 0.8)
		out[i:i + len(crackle)] += crackle
	return out + shape(band(noise(0.55), 900, 5000), 0.12, 0.35) * 0.18


def lab_prints_tear():
	t = np.linspace(0, 1, int(0.42 * RATE))
	rip = band(noise(0.42), 1400, 9000) * (0.35 + 0.65 * (np.sin(2 * np.pi * (60 * t + 45 * t ** 2)) > 0)) * np.sin(np.pi * t ** 0.7) ** 0.6
	return room(mix(0.75, (0, _tick(700, 5000, 0.02), 0.6), (0.02, rip, 1), (0.42, _tick(900, 6000, 0.03), 0.5)), 0.3, 0.12)


def lab_prints_straighten():
	"""A frame's wire slides on its nail, and wood touches the wall."""
	slip = shape(band(noise(0.24), 500, 2600), 0.03, 0.14) * 0.35
	return room(mix(0.6, (0, slip, 1), (0.22, decay(band(noise(0.1), 100, 900), 0.05), 1), (0.22, ring(520, WOOD, 0.12), 0.3), (0.34, decay(band(noise(0.08), 120, 1200), 0.03), 0.35)), 0.3, 0.12)


def lab_prints_enamel():
	"""A knuckle on enameled steel, screwed flat."""
	return room(mix(0.8, (0, decay(band(noise(0.06), 200, 2500), 0.03), 0.9), (0, ring(640, [(1, 1, 0.22), (1.72, 0.7, 0.16), (2.9, 0.5, 0.1), (4.4, 0.25, 0.07)], 0.5), 0.8)), 0.4, 0.15)


def lab_prints_pin():
	return mix(0.2, (0, decay(band(noise(0.12), 120, 1300), 0.045), 1), (0, _tick(2000, 7000, 0.005), 0.3))


def lab_prints_unpin():
	return mix(0.45, (0, decay(band(noise(0.08), 500, 3000), 0.02), 0.8), (0.05, lab_prints_paper()[:int(0.35 * RATE)], 0.5))


def lab_prints_clank():
	return room(mix(1.0, (0, ring(410, [(1, 1, 0.5), (2.32, 0.6, 0.3), (4.25, 0.35, 0.16)], 0.8), 0.7), (0, _tick(500, 3500, 0.03), 0.8), (0.11, ring(395, METAL, 0.4), 0.4)), 0.4, 0.15)


def lab_prints_spray():
	hiss = band(noise(1.5), 1300, 11000) * np.minimum(times(1.5) / 0.05, 1)
	return room(mix(1.9, (0, _tick(500, 4000, 0.02), 0.7), (0.02, shape(hiss, 0.02, 0.6), 0.8), (0.02, shape(band(noise(1.5), 100, 500), 0.05, 0.7), 0.5)), 0.4, 0.15)


if __name__ == "__main__":
	made = {name: make for name, make in list(globals().items()) if name.startswith("lab_prints_")}
	for name in sys.argv[1:] or [name for name in made if not (OUT / f"{name}.ogg").exists()]:
		save(name, made[name]())
		print(name)
