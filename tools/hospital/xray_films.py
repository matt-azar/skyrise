#!/usr/bin/env python3
"""Takes the hospital's X-rays: models what is inside each thing and projects it on film.

  tools/hospital/xray_films.py             All of them, a few minutes
  tools/hospital/xray_films.py hand quill  Only these
  tools/hospital/xray_films.py --look DIR  Also writes them as they look on a light box

Needs numpy, scipy and Pillow. Writes art/textures/hospital_xray/<id>.webp. The words
that go with each film are in data/hospital/xray_films.json.
"""
import sys
import time

from xray_body import *
from xray_objects import *
from xray_ray import *

OUT = ROOT / "art/textures/hospital_xray"


def main():
    args = sys.argv[1:]
    look = None
    if "--look" in args:
        i = args.index("--look")
        look = Path(args[i + 1])
        look.mkdir(parents=True, exist_ok=True)
        del args[i:i + 2]
    OUT.mkdir(parents=True, exist_ok=True)
    every = {**BODY, **OBJECTS}
    for name, make in every.items():
        if args and name not in args:
            continue
        start = time.time()
        tau = make()
        pack(tau).save(OUT / f"{name}.webp", quality=92, method=6)
        if look:
            show(tau).save(look / f"{name}.png")
        print(f"{name}: {time.time() - start:.1f} s, {(OUT / f'{name}.webp').stat().st_size // 1024} KB", flush=True)
    for name, most in TURNING.items():
        if args and f"stereo_{name}" not in args:
            continue
        frames = [every[name](turn=rot(y=-most + 2 * most * i / 11), w=256, h=320) for i in range(12)]
        rows = [np.concatenate(frames[i:i + 4], 1) for i in (0, 4, 8)]
        pack(np.concatenate(rows)).save(OUT / f"stereo_{name}.webp", quality=92, method=6)
        if look:
            show(np.concatenate(rows)).save(look / f"stereo_{name}.png")
        print(f"stereo_{name}", flush=True)


if __name__ == "__main__":
    main()
