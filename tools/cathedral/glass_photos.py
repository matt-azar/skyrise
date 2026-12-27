"""Real old stained glass for the cathedral's windows: photographs that are CC0 or in the public domain, cut out along
their stone or iron, made upright and evened out, so that glass from many churches sits in one frame.

glass_sources.json says where each picture is from and who took it, and which part is used where. The photographs
themselves stay outside the repository, in ~/.cache/skyrise/glass.
"""
import hashlib
import json
import os
import time
import urllib.error
import urllib.parse
import urllib.request

from glass_engine import *

CACHE = Path(os.environ.get("SKYRISE_GLASS", Path.home() / ".cache/skyrise/glass"))
SOURCES = json.loads((Path(__file__).with_name("glass_sources.json")).read_text())
WIDE = 1280 # Crops are given in pixels of a copy this wide.


def _get(url):
    for i in range(40):
        try:
            return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"}), timeout=60).read()
        except urllib.error.HTTPError as e:
            if e.code in (400, 403, 404):
                raise
            time.sleep(min(90, max(6, int(e.headers.get("Retry-After") or 0) + 1)))
    raise RuntimeError("no answer for " + url)


def fetch(name):
    """The photograph, from the cache or from Wikimedia Commons or a museum."""
    title = SOURCES[name]["file"]
    path = CACHE / (hashlib.md5(title.encode()).hexdigest()[:10] + ".jpg")
    if not path.exists():
        CACHE.mkdir(parents=True, exist_ok=True)
        if title.startswith("https://"):
            path.write_bytes(_get(title))
        else:
            t = title.replace(" ", "_")
            h, q = hashlib.md5(t.encode()).hexdigest(), urllib.parse.quote(t)
            base = "https://upload.wikimedia.org/wikipedia/commons/"
            try:
                path.write_bytes(_get(f"{base}thumb/{h[0]}/{h[:2]}/{q}/{WIDE}px-{q}"))
            except urllib.error.HTTPError:
                path.write_bytes(_get(f"{base}{h[0]}/{h[:2]}/{q}"))
    return Image.open(path).convert("RGB")


def upright(im, quad, size):
    """The part of a picture between four corners (upper left, upper right, lower right, lower left), made square."""
    w, h = size
    rows, side = [], []
    for (x, y), (u, v) in zip(((0, 0), (w, 0), (w, h), (0, h)), quad):
        rows += [[x, y, 1, 0, 0, 0, -u * x, -u * y], [0, 0, 0, x, y, 1, -v * x, -v * y]]
        side += [u, v]
    return im.transform((w, h), Image.PERSPECTIVE, np.linalg.solve(np.array(rows, float), np.array(side, float)).tolist(), Image.BICUBIC)


def even(im, light=0.24, color=1.18, holes=True):
    """Glass photographed in other churches, brought to one brightness, with deep leads and strong colors."""
    a = np.asarray(im, np.float32) / 255
    gray = a.max(-1)
    low = np.percentile(gray, 2)
    a = np.clip((a - low * 0.85) / (1 - low * 0.85), 0, 1) ** 2.2
    white = np.percentile(a.max(-1), 99.2)
    a = a / max(white, 0.05)
    if holes: # Daylight that burned out in the photograph becomes white glass.
        burned = np.clip((a.min(-1) - 0.75) / 0.25, 0, 1)[..., None]
        a = a * (1 - burned) + np.array([0.80, 0.82, 0.76], np.float32) * burned
    a = np.clip(a, 0, 1)
    for _ in range(4): # A curve that keeps black black and moves the middle.
        m = float(np.clip(a.max(-1), 0, 1).mean())
        a = a ** float(np.clip(math.log(light) / math.log(max(m, 1e-3)), 0.55, 1.7)) if abs(m - light) > 0.01 else a
    y = (a @ np.array([0.3, 0.55, 0.15], np.float32))[..., None]
    a = np.clip(y + (a - y) * color, 0, 1)
    return Image.fromarray((a ** (1 / 2.2) * 255 + 0.5).astype(np.uint8))


def glass_of(name, part, size, **k):
    """One part of a source, ready to set in: `size` in pixels."""
    q = SOURCES[name]
    p = q["parts"][part] if isinstance(part, str) else part
    im = fetch(name)
    if im.width != WIDE:
        im = im.resize((WIDE, round(im.height * WIDE / im.width)), Image.LANCZOS)
    quad = p if len(p) == 4 and isinstance(p[0], (list, tuple)) else [(p[0], p[1]), (p[2], p[1]), (p[2], p[3]), (p[0], p[3])]
    if k.pop("flip", False):
        quad = [quad[1], quad[0], quad[3], quad[2]]
    out = upright(im, quad, size)
    return even(out, **{**{n: q[n] for n in ("light", "color") if n in q}, **k})
