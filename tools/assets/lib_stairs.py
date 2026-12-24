#!/usr/bin/env python3
"""Fetches and trims the stair hall's posters, the portrait on the landing and the things found in books.

  tools/assets/lib_stairs.py [CACHE]     (originals are kept in CACHE, by default ~/.cache/skyrise-tools/lib_stairs)

Everything here is out of copyright in the United States: the posters were published before 1931 or made for the
federal government (Work Projects Administration), and the Library of Congress knows of no restrictions on them.
The rest is CC0. Sources and makers are in docs/assets.csv; the words beside the posters are in
data/grand_library/stairs_posters.json. Commons refuses hurried visitors, so this asks slowly.
"""
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

from PIL import Image

Image.MAX_IMAGE_PIXELS = None
ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/grand_library/stairs"
AGENT = {"User-Agent": "asset-fetch/1.0 (generic client)"}
COMMONS = "https://commons.wikimedia.org/wiki/Special:FilePath/"
CLEVELAND = "https://openaccess-cdn.clevelandart.org/"
SMITHSONIAN = "https://ids.si.edu/ids/deliveryService?max=4000&id="

# name: (source, asked-for width or 0, crop as fractions left, top, right, bottom, longest side)
POSTERS = {
    "books_wanted": ("\"Books_wanted_for_our_men_in_camp_and_over_there;_take_your_gifts_to_the_public_library\"_-_DPLA_-_21536b5042b9d61197815252ddea7c51.jpg", 1920, (.062, .048, .882, .942)),
    "camp_library": ("The_camp_library_is_yours_-_Read_to_win_the_war_LCCN2002709066.jpg", 1920, (.146, .184, .838, .846)),
    "lonely_hours": ("Banish_lonely_hours_in_camp!_Help_provide_libraries_filled_with_books_for_soldiers_LCCN2001700122.jpg", 1920, (.108, .086, .804, .898)),
    "war_service": ("1918_AmericanLibraryAssoc_LibraryWarService_LC.jpg", 1920, (.012, .01, .988, .99)),
    "january": ("January-A_year_of_good_reading_ahead_LCCN98510133.jpg", 1280, (.04, .025, .94, .963)),
    "march": ("In_March_read_the_books_you've_always_meant_to_read_LCCN98507722.jpg", 1920, (.066, .038, .948, .966)),
    "september": ("September._Back_to_work-back_to_school,_back_to_books_LCCN98509570.jpg", 1920, (.07, .024, .925, .968)),
    "october": ("October's_\"bright_blue_weather\"_LCCN98509532.jpg", 1280, (.13, .108, .85, .9)),
    "passports": ("Passports_to_adventure_LCCN98517816.jpg", 1920, (.035, .04, .96, .97)),
    "curb": ("ChicagoPublicLibraryCurbServicePoster.jpg", 1920, (.005, .004, .995, .994)),
    "thanksgiving": ("The_Chap_Book-Thanksgiving_no._-_Will_H_Bradley._LCCN97507377.jpg", 1280, (.018, .014, .982, .982)),
    "harper_may98": ("Harper's_(for)_May_LCCN2015646465.jpg", 1280, (.045, .017, .957, .98)),
    "harper_may99": ("Harper's_(for)_May_LCCN2015646469.jpg", 1280, (.04, .02, .98, .985)),
    "twins": ("The_Chap-book._No._1,_the_twins_LCCN2014647783.tif", 1280, (.03, .02, .965, .975)),
    "his_book": ("Bradley_his_book_-_Bradley._LCCN93500964.tif", 960, (.17, .075, .828, .945)),
    "hey_fellows": ("Hey_fellows!_Your_money_brings_the_book_we_need_when_we_want_it_-_American_Library_Association_-_DPLA_-_eb046fddba736b988fec534ff4f8b3ec.jpg", 500, (.003, .003, .997, .997)), # The largest Commons has is not much larger.
}
OTHERS = {
    "augusta": (CLEVELAND + "1980.267/1980.267_print.jpg", (0, 0, 1, 1), 1600),
    "found_ticket": (SMITHSONIAN + "NMAH-AHB2016q046387", (.2915, .2165, .7, .5485), 900),
    "found_five": (SMITHSONIAN + "NMAH-RWS2014-02142-000002", (.0715, .267, .9335, .7225), 1200),
    "found_violet": (SMITHSONIAN + "ark:/65665/m3d8d4d1eb5fed46968351b96200ac9eb0", (.39, .08, .88, .53), 800),
    "found_readers": (CLEVELAND + "2022.351/2022.351_print.jpg", (.02, .008, .982, .992), 1100),
    "found_sitter": (CLEVELAND + "2022.13/2022.13_print.jpg", (.118, .128, .874, .916), 1000),
    "found_children": (CLEVELAND + "2002.32/2002.32_print.jpg", (.004, .003, .996, .994), 1000),
}


def fetch(url, to):
    if to.exists():
        return
    for _ in range(8):
        try:
            to.write_bytes(urllib.request.urlopen(urllib.request.Request(url, headers=AGENT), timeout=120).read())
            time.sleep(10)
            return
        except urllib.error.HTTPError as wrong:
            if wrong.code != 429:
                raise
            time.sleep(int(wrong.headers.get("retry-after") or 60) + 5)
    sys.exit(f"{url} keeps refusing; try later")


def trim(source, crop, long, to):
    picture = Image.open(source).convert("RGB")
    wide, high = picture.size
    picture = picture.crop((round(wide * crop[0]), round(high * crop[1]), round(wide * crop[2]), round(high * crop[3])))
    picture.thumbnail((long, long), Image.LANCZOS)
    picture.save(to, quality=86, method=6)
    print(to.name, picture.size)


def main():
    cache = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.home() / ".cache/skyrise-tools/lib_stairs"
    cache.mkdir(parents=True, exist_ok=True)
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (file, width, crop) in POSTERS.items():
        fetch(COMMONS + urllib.parse.quote(file) + (f"?width={width}" if width else ""), cache / f"p_{name}.jpg")
        trim(cache / f"p_{name}.jpg", crop, 1600, OUT / f"poster_{name}.webp")
    for name, (url, crop, long) in OTHERS.items():
        fetch(url, cache / f"{name}.jpg")
        trim(cache / f"{name}.jpg", crop, long, OUT / f"{name}.webp")


if __name__ == "__main__":
    main()
