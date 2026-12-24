#!/usr/bin/env python3
"""Makes the sounds of the moon base's control room and observatory, and cuts NASA's recordings.

  tools/audio/moon_control.py [FOLDER]     FOLDER holds the two recordings below

The recordings are NASA's Public Affairs loop of July 20, 1969, from the Audio Control Room at the
Johnson Space Center, as kept by the Apollo Lunar Surface Journal (apollojournals.org/alsj/a11/).
"""
import subprocess
import sys

from synth import *

CUTS = { # sound: (file, first second, last second)
	"moon_control_landing": ("a11a1023114-4746.mp3", 826.5, 899.0),
	"moon_control_first_step": ("a11a1091545-1101226.mp3", 467.0, 582.0),
}
if len(sys.argv) > 1:
	for name, (file, start, end) in CUTS.items():
		subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-ss", str(start), "-t", str(end - start), "-i", f"{sys.argv[1]}/{file}",
			"-af", f"highpass=f=180,lowpass=f=4200,dynaudnorm=f=400:g=21:m=6,volume=0.8,afade=t=in:d=0.4,afade=t=out:st={end - start - 1}:d=1", "-ac", "1", "-ar", "22050",
			"-c:a", "libvorbis", "-q:a", "2", str(OUT / f"{name}.ogg")], check=True)

# A big toggle, a rotary switch, a guarded key.
save("moon_control_toggle", mix(0.25, (0, decay(band(noise(0.05), 900, 6000), 0.02), 1.0), (0.012, ring(1900, WOOD, 0.1), 0.5), (0.03, ring(620, METAL, 0.15), 0.18)), 0.5)
save("moon_control_detent", mix(0.2, (0, decay(band(noise(0.04), 500, 3500), 0.015), 1.0), (0.004, ring(480, WOOD, 0.12), 0.7)), 0.5)
save("moon_control_key", mix(0.4, (0, ring(300, WOOD, 0.2), 0.9), (0, decay(band(noise(0.05), 300, 2500), 0.03), 0.7), (0.02, ring(1200, METAL, 0.2), 0.1)), 0.55)
# The carrier going out: a hum that everybody can hear being nothing.
t = times(3.0)
save("loop_moon_control_carrier", seamless(np.sin(2 * np.pi * 120 * t) * 0.5 + np.sin(2 * np.pi * 240 * t) * 0.2 + band(noise(3.0), 200, 3000) * 0.05, 0.5), 0.25)
# Fans, relays and a transformer, very soft.
hum = band(noise(9.0), 60, 420) * 0.8 + 0.12 * sine(60, 9.0) + 0.06 * sine(180, 9.0)
clicks = mix(9.0, *[(dice.uniform(0, 8.8), decay(band(noise(0.03), 1200, 5000), 0.01), dice.uniform(0.05, 0.22)) for _ in range(26)])
save("loop_moon_control_room", seamless(hum + clicks, 1.0), 0.35)
# The dish and the array creeping round, as heard through a boot; and the telescope's turret.
grind = lambda f: sum(sine(f * k, 4.0, k) / k for k in (1, 2, 3, 5)) * (1 + 0.25 * sine(7, 4.0)) + band(noise(4.0), 200, 1600) * 0.5
save("loop_moon_control_servo", seamless(band(grind(74), 50, 1800), 0.6), 0.4)
save("loop_moon_control_turret", seamless(band(grind(41), 30, 900) + mix(4.0, *[(i * 0.25, ring(240, WOOD, 0.1), 0.6) for i in range(16)]), 0.6), 0.4)
# The time signal: a tick each second but the last, and a longer tone on the minute.
save("moon_control_time", mix(60.0, *[(i, shape(sine(1000, 0.8 if i == 0 else 0.012), 0.001, 0.004), 1.0) for i in range(59)]), 0.3)
# A tone, and the computer working.
save("moon_control_tone", mix(0.5, (0, shape(sine(1050, 0.22), 0.004, 0.01), 1.0)), 0.3)
save("moon_control_think", mix(2.6, *[(dice.uniform(0, 2.3), decay(band(noise(0.03), 900, 5000), 0.012), dice.uniform(0.3, 1)) for _ in range(70)], (0.2, shape(band(noise(1.9), 700, 2400), 0.3, 0.5), 0.12)), 0.45)
save("moon_control_card", mix(0.5, (0, shape(band(noise(0.22), 1200, 7000), 0.02, 0.1), 0.6), (0.2, ring(700, WOOD, 0.1), 0.6)), 0.45)
save("moon_control_shutter", mix(0.8, (0, decay(band(noise(0.05), 700, 5000), 0.02), 1), (0.5, decay(band(noise(0.05), 700, 4000), 0.02), 0.8), (0.0, ring(900, WOOD, 0.1), 0.4)), 0.5)
drip = lambda f: decay(sine(slide(f, f * 1.9, 0.09, 2), 0.09), 0.07)
save("moon_control_bath", mix(1.6, (0, shape(band(noise(1.2), 300, 2600), 0.25, 0.7) * (0.6 + 0.4 * sine(3.1, 1.2)), 0.6), *[(dice.uniform(0.2, 1.4), drip(dice.uniform(400, 1000)), 0.35) for _ in range(7)]), 0.4)
