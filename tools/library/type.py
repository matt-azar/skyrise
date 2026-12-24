#!/usr/bin/env python3
"""Gets the type that LibReader sets the library's books in, besides Old Standard:

  pip install fonttools && tools/library/type.py

- art/fonts/garamond.ttf and garamond_italic.ttf: EB Garamond in one weight, with real small capitals,
  Greek and Cyrillic, for old books, plays and poems, and for letters that Old Standard lacks.
- art/fonts/symbols.ttf: signs that neither has, such as those of the planets, and Hebrew.
- data/grand_library/hyphens.txt: where American English words may be parted, the TeX project's
  patterns by Gerard Kuiken, and after a blank line the words that break the rules.
"""
import io
import urllib.request
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

ROOT = Path(__file__).resolve().parents[2]
GOOGLE = "https://raw.githubusercontent.com/google/fonts/main/ofl/"
PATTERNS = "https://raw.githubusercontent.com/hyphenation/tex-hyphen/master/hyph-utf8/tex/generic/hyph-utf8/patterns/txt/"
FEATURES = ["liga", "ccmp", "locl", "kern", "mark", "mkmk", "smcp", "c2sc", "onum", "lnum", "calt"]
LETTERS = [*range(0x20, 0x250), *range(0x2B0, 0x530), *range(0x1E00, 0x2000), *range(0x2010, 0x2070), *range(0x2070, 0x2220), 0x2260, 0x2264, 0x2265, 0x261C, 0x261E, 0x2767, *range(0xFB00, 0xFB05)]
SIGNS = [*range(0x2190, 0x2200), *range(0x2200, 0x2300), *range(0x2600, 0x2670), 0x2720, 0x2767, 0x2766, 0x25CB, 0x25CF, 0x25A1, 0x25B3, 0x260A, 0x260B]
HEBREW = [*range(0x5D0, 0x5EB), *range(0x5B0, 0x5C3)]


def fetch(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"}), timeout=120).read()


def cut(font, letters, weight=400):
    if "fvar" in font:
        axes = {a.axisTag: a.defaultValue for a in font["fvar"].axes}
        axes["wght"] = weight
        font = instancer.instantiateVariableFont(font, axes)
    options = subset.Options(layout_features=FEATURES, name_IDs=[0, 1, 2, 3, 4, 5, 6, 13, 14], notdef_outline=True, hinting=False)
    cutter = subset.Subsetter(options)
    cutter.populate(unicodes=letters)
    cutter.subset(font)
    return font


if __name__ == "__main__":
    fonts = ROOT / "art/fonts"
    for name, file in (("garamond", "EBGaramond%5Bwght%5D.ttf"), ("garamond_italic", "EBGaramond-Italic%5Bwght%5D.ttf")):
        cut(TTFont(io.BytesIO(fetch(GOOGLE + "ebgaramond/" + file))), LETTERS, 430).save(fonts / f"{name}.ttf")
    (fonts / "licenses/ebgaramond.txt").write_bytes(fetch(GOOGLE + "ebgaramond/OFL.txt"))
    cut(TTFont(io.BytesIO(fetch(GOOGLE + "notosanssymbols/NotoSansSymbols%5Bwght%5D.ttf"))), SIGNS).save(fonts / "symbols.ttf")
    cut(TTFont(io.BytesIO(fetch(GOOGLE + "notosansmath/NotoSansMath-Regular.ttf"))), SIGNS).save(fonts / "symbols_math.ttf")
    cut(TTFont(io.BytesIO(fetch(GOOGLE + "frankruhllibre/FrankRuhlLibre%5Bwght%5D.ttf"))), HEBREW).save(fonts / "hebrew.ttf")
    (fonts / "licenses/notosymbols.txt").write_bytes(fetch(GOOGLE + "notosanssymbols/OFL.txt"))
    words = "\n".join(fetch(PATTERNS + f"hyph-en-us.{part}.txt").decode().strip() + "\n" for part in ("pat", "hyp"))
    (ROOT / "data/grand_library/hyphens.txt").write_text(words)
