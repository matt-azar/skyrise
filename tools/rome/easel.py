"""The half-finished tree on the painter's easel in the tiring house: The Oak Tree, by Théodore Rousseau.

    python3 tools/rome/easel.py            # fetches the picture and paints art/textures/rome_easel/tree.webp
    python3 tools/rome/easel.py --model    # writes art/models/rome_easel, with Blender

The Cleveland Museum of Art gives its picture to the public domain (CC0). It is cut to the canvas, and the
edges go back to charcoal lines on primed canvas, as the scene painter left them.
"""
import io
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ITEM = 95283
PATH = "art/textures/rome_easel/tree.webp"
SIZE = (720, 900)


def get(url):
    return subprocess.run(["curl", "-sSfL", "--retry", "3", "-A", "art-fetch/1.0", url], check=True, capture_output=True).stdout


def paint():
    import numpy as np
    from PIL import Image, ImageFilter
    from scipy.ndimage import gaussian_filter, zoom
    Image.MAX_IMAGE_PIXELS = None
    facts = json.loads(get(f"https://openaccess-api.clevelandart.org/api/artworks/{ITEM}"))["data"]
    assert facts["share_license_status"] == "CC0"
    whole = Image.open(io.BytesIO(get(facts["images"]["print"]["url"]))).convert("RGB")
    w, h = whole.size
    tall = h * .9
    left = w * .52 - tall * .4
    art = whole.crop((round(left), round(h * .05), round(left + tall * .8), round(h * .05 + tall))).resize(SIZE, Image.Resampling.LANCZOS)
    a = np.asarray(art, float) / 255
    a = np.clip(a * 1.05, 0, 1) ** .62  # Old varnish off
    a = np.clip(a + (a - a.mean(2, keepdims=True)) * .25, 0, 1)
    dice = np.random.default_rng(4)

    def grain(cells, stretch=1.0):
        small = dice.standard_normal((round(SIZE[1] / cells), round(SIZE[0] / cells / stretch)))
        big = zoom(small, (SIZE[1] / small.shape[0], SIZE[0] / small.shape[1]), order=3)
        return big[:SIZE[1], :SIZE[0]]
    y, x = np.mgrid[0:SIZE[1], 0:SIZE[0]]
    u, v = x / SIZE[0], y / SIZE[1]
    # The middle is painted, the left and the bottom hardly.
    reach = 1 - np.sqrt(((u - .56) / .5) ** 2 + ((v - .42) / .52) ** 2)
    edge = reach + .07 * grain(46, 2.6) + .05 * grain(9, 4)
    done = np.clip(edge / .035 + .5, 0, 1)
    thin = np.clip(edge / .3, 0, 1) ** .6
    canvas = np.array([.86, .8, .68]) * (1 + .018 * np.sin(x * 2.1)[..., None] + .018 * np.sin(y * 2.1)[..., None] + .02 * grain(60)[..., None])
    light = np.asarray(art.convert("L").filter(ImageFilter.GaussianBlur(2.5)), float) / 255
    lines = np.hypot(*np.gradient(gaussian_filter(light, 1.2)))
    lines = np.clip((lines / np.percentile(lines, 97)) ** 1.6, 0, 1) * np.clip(.75 + .3 * grain(5), 0, 1)
    sketch = canvas * (1 - .34 * np.clip(lines, 0, 1))[..., None]
    wash = sketch * (.55 + .45 * a)
    under = wash * (1 - thin[..., None]) + a * thin[..., None]
    out = sketch * (1 - done[..., None]) + under * done[..., None]
    (ROOT / PATH).parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray((np.clip(out, 0, 1) * 255).astype("uint8")).save(ROOT / PATH, quality=88)
    table = ROOT / "docs/assets.csv"
    if PATH not in table.read_text():
        with table.open("a") as file:
            file.write(f'{PATH},"The Oak Tree, by Théodore Rousseau, cut and faded at the edges by tools/rome/easel.py",{facts["url"]},Cleveland Museum of Art,CC0\n')


def model():
    sys.path.insert(0, str(ROOT / "tools/blender"))
    import bpy
    import kit
    kit.start()
    mesh = bpy.data.meshes.new("tree")
    mesh.from_pydata([tuple(kit.game(x, y, 0)) for x, y in ((-.69, .01), (.69, .01), (.69, 1.74), (-.69, 1.74))], [], [(0, 1, 2, 3)])
    layer = mesh.uv_layers.new(name="UVMap")
    for loop, uv in zip(layer.data, ((0, 0), (1, 0), (1, 1), (0, 1))):
        loop.uv = uv
    kit.export("art/models/rome_easel/rome_easel.glb", {"tree": [kit._add("tree", mesh, "rome_easel_tree", smooth=False)]})


if __name__ == "__main__":
    model() if "--model" in sys.argv else paint()
