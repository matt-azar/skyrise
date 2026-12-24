#!/usr/bin/env python3
"""Copies the nave's hymns and lessons, word for word, out of old books in the public domain.

  python3 -I tools/cathedral/nave_words.py FOLDER

FOLDER holds these, downloaded beforehand:
  otterbein.txt  gutenberg.org/ebooks/16455, The Otterbein Hymnal, 1890
  kjv.txt        gutenberg.org/ebooks/10, the King James Bible
  bcp.txt        gutenberg.org/ebooks/29622, The Book of Common Prayer
  ef.txt         en.wikisource.org, Eternal Father, Strong to Save (Hymns Ancient and Modern, 1861), as wikitext
  over.txt       en.wikisource.org, Now the Day Is Over (The Lutheran Hymnal), as wikitext
  day.html       en.wikisource.org, The Canadian Soldiers' Song Book/The Day Thou Gavest
  bleak.html     en.wikisource.org, Our American Holidays - Christmas/A Christmas Carol (Rossetti)
It writes data/cathedral/nave_hymns.json and nave_lessons.json. The numbers are our own hymnal's.
"""
import html
import json
import re
import sys
from pathlib import Path

SOURCE, OUT = Path(sys.argv[1]), Path(__file__).resolve().parents[2] / "data/cathedral"
read = lambda name: (SOURCE / name).read_text(encoding="utf-8-sig", errors="replace").replace("\r", "")
curly = lambda text: re.sub(r"(?<=\w)'|'(?=(?:Twixt|neath|tis))", "’", re.sub(r'"([^"]*)"', "“\\1”", text))
otterbein, bible = read("otterbein.txt"), read("kjv.txt")


def from_otterbein(first):
    start = otterbein.index("\n" + first) + 1
    text = otterbein[start:otterbein.index("\n     ", otterbein.index("\n\n", start))] # The author's name stands far in.
    end = re.search(r"\n     [A-Z][a-z]", otterbein[start:]).start()
    return [[curly(re.sub(r"^\d ", "", line.strip())) for line in verse.splitlines()] for verse in otterbein[start:start + end].strip().split("\n\n")]


def from_poem(name):
    text = read(name)
    text = text[text.index("<poem>") + 6:text.index("</poem>")]
    return [[curly(line.strip()) for line in verse.splitlines()] for verse in text.strip().split("\n\n")]


def from_page(name, first, stop):
    text = re.sub(r"<style.*?</style>", "", read(name), flags=re.S)
    text = html.unescape(re.sub(r"<[^>]+>", "", re.sub(r"<br[^>]*>\n?", "\n", text)))
    text = text[text.index(first, text.index("prp-pages") if "prp-pages" in text else 0):]
    text = re.sub("[\u200b\xa0]", " ", text[:text.index(stop) + (len(stop) if stop[-1] == "." else 0)])
    lines = [curly(q.strip()) for q in text.splitlines() if q.strip()]
    return lines


bleak = from_page("bleak.html", "In the bleak mid-winter", "Give my heart.")
day = from_page("day.html", "The day Thou gavest, Lord, is ended;", "Amen.")[:20]
day[-1] = day[-1].removesuffix("Amen.")
HYMNS = [
    (18, "Holy, Holy, Holy", "Reginald Heber, 1826", from_otterbein("Holy, holy, holy! Lord God Almighty!")),
    (24, "Sun of My Soul", "John Keble, 1827", from_otterbein("Sun of my soul, thou Savior dear,")),
    (27, "Abide with Me", "Henry Francis Lyte, 1847", from_otterbein("Abide with me: fast falls the eventide;")),
    (31, "Now the Day Is Over", "Sabine Baring-Gould, 1865", from_poem("over.txt")),
    (67, "In the Bleak Mid-winter", "Christina Rossetti, 1872", [bleak[i:i + 8] for i in range(0, len(bleak), 8)]),
    (112, "O God, Our Help", "Isaac Watts, 1719", from_otterbein("O God! our help in ages past,")),
    (165, "God Moves in a Mysterious Way", "William Cowper, 1774", from_otterbein("God moves in a mysterious way,")),
    (222, "Eternal Father, Strong to Save", "William Whiting, 1861", from_poem("ef.txt")),
    (277, "The Day Thou Gavest", "John Ellerton, 1870", [day[i:i + 4] for i in range(0, 20, 4)]),
    (302, "Guide Me", "William Williams, 1745", from_otterbein("Guide me, oh thou great Jehovah,")),
    (341, "Jesus, Savior, Pilot Me", "Edward Hopper, 1871", from_otterbein("Jesus, Savior, pilot me,")),
    (381, "Lead, Kindly Light", "John Henry Newman, 1833", from_otterbein("Lead, kindly Light, amid th' encircling gloom,")),
]


def verses(first, count):
    """Whole verses, starting at one like "107:23"."""
    chapter, verse = map(int, first[1].split(":"))
    start = bible.index(first[2]) - len(first[1]) - 1
    found = []
    for n in range(verse, verse + count):
        at = bible.index(f"{chapter}:{n} ", start)
        text = bible[at:bible.index("\n\n", at)]
        found.append([n, " ".join(text.split(" ", 1)[1].split())])
    return {"book": first[0], "chapter": chapter, "verses": found}


LESSONS = [
    verses(("Psalm", "107:23", "They that go down to the sea in ships"), 8),
    verses(("Isaiah", "60:1", "Arise, shine; for thy light is come"), 3),
    verses(("Song of Solomon", "8:6", "Set me as a seal upon thine heart"), 2),
    verses(("Matthew", "5:14", "Ye are the light of the world"), 3),
    verses(("Psalm", "42:7", "Deep calleth unto deep"), 2),
]
prayers = read("bcp.txt")
collect = prayers[prayers.index("Lighten our darkness, we beseech"):]
collect = " ".join(collect[:collect.index("_Amen_")].split())
(OUT / "nave_hymns.json").write_text(json.dumps({"hymns": [{"number": n, "title": t, "by": b, "verses": v} for n, t, b, v in HYMNS]}, indent=1, ensure_ascii=False) + "\n")
(OUT / "nave_lessons.json").write_text(json.dumps({"lessons": LESSONS, "collect": collect}, indent=1, ensure_ascii=False) + "\n")
for n, t, _, v in HYMNS:
    print(n, t, [len(q) for q in v], v[0][0], "|", v[-1][-1])
for q in LESSONS:
    print(q["book"], q["chapter"], q["verses"][0], len(q["verses"]))
print(collect)
