#!/usr/bin/env python3
"""Makes art/textures/moon/earth.jpg, the Earth in the Moon's sky: NASA's Blue Marble with clouds painted on."""
import io
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

URL = "https://assets.science.nasa.gov/content/dam/science/esd/eo/images/bmng/bmng-topography-bathymetry/july/world.topo.bathy.200407.3x5400x2700.jpg"
W, H = 1536, 768
ask = urllib.request.Request(URL, headers={"User-Agent": "Mozilla/5.0"})
land = np.asarray(Image.open(io.BytesIO(urllib.request.urlopen(ask).read())).convert("RGB").resize((W, H), Image.LANCZOS), np.float32) / 255
dice = np.random.default_rng(20)
noise = lambda s: (lambda q: q / q.std())(ndimage.gaussian_filter(dice.standard_normal((H, W)), (s * 0.55, s), mode=("nearest", "wrap")))
lat = np.linspace(90, -90, H)[:, None]
u, v = noise(38) * 26, noise(38) * 17 # Weather bends the clouds into hooks.
I, J = np.meshgrid(np.arange(H), np.arange(W), indexing="ij")
rough = noise(26) * 0.9 + noise(11) * 0.6 + noise(5) * 0.4 + noise(2) * 0.25
belts = 0.55 * np.exp(-((lat - 4) / 8) ** 2) + 0.8 * np.exp(-((np.abs(lat) - 55) / 17) ** 2) - 0.55 * np.exp(-((np.abs(lat) - 24) / 9) ** 2)
cloud = ndimage.map_coordinates(rough, [I + v, J + u], order=1, mode="grid-wrap") + belts * 1.3
cloud = np.clip((cloud - 0.35) / 1.7, 0, 1)[..., None] ** 0.8
out = land * 1.25 * (1 - cloud * 0.94) + np.array([0.93, 0.95, 0.97]) * cloud * 0.94
path = Path(__file__).resolve().parents[2] / "art/textures/moon/earth.jpg"
Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).save(path, quality=88)
