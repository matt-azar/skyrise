#!/usr/bin/env python3
"""Fetches the King James Bible and writes it for the cathedral's lectern.

  python3 -I tools/cathedral/bible_text.py [FOLDER]     FOLDER keeps the downloads, and is used again

The text is the standard one of 1769 with the translators' italics and paragraph marks, which eBible.org
publishes as public domain. Project Gutenberg's #10, typed from another copy, is the second source: its
verses are counted too, and every word is compared. Writes, in the form LibPages reads:

  data/cathedral/bible.json.gz      {"front", "chapters": [{"title": "Genesis 1", "listed": "Genesis", "paragraphs"}]}
                                    A paragraph is a verse that starts with its number, a psalm's title, or a heading.
                                    Only the first chapter of a book is listed in the contents.
  data/cathedral/bible_books.json   each book's name, testament, first chapter, and how many verses its chapters have

Afterwards run tools/cathedral/bible_pages.gd, which counts the pages.
"""
import collections
import difflib
import gzip
import io
import json
import re
import sys
import tempfile
import urllib.request
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "data/cathedral"
SOURCE = "https://ebible.org/Scriptures/eng-kjv2006_usfm.zip"
SECOND = "https://www.gutenberg.org/cache/epub/10/pg10.txt"
BOOKS, CHAPTERS, VERSES = 66, 1189, 31102
FRONT = ["THE HOLY BIBLE", "Containing the Old and New Testaments", "Translated out of the original tongues", "The King James Version", "1611", "The text of 1769"]
OLD = ["Genesis", "Exodus", "Leviticus", "Numbers", "Deuteronomy", "Joshua", "Judges", "Ruth", "1 Samuel", "2 Samuel", "1 Kings", "2 Kings", "1 Chronicles", "2 Chronicles", "Ezra", "Nehemiah", "Esther", "Job", "Psalms",
       "Proverbs", "Ecclesiastes", "Song of Solomon", "Isaiah", "Jeremiah", "Lamentations", "Ezekiel", "Daniel", "Hosea", "Joel", "Amos", "Obadiah", "Jonah", "Micah", "Nahum", "Habakkuk", "Zephaniah", "Haggai", "Zechariah", "Malachi"]
NEW = ["Matthew", "Mark", "Luke", "John", "Acts", "Romans", "1 Corinthians", "2 Corinthians", "Galatians", "Ephesians", "Philippians", "Colossians", "1 Thessalonians", "2 Thessalonians", "1 Timothy", "2 Timothy", "Titus", "Philemon",
       "Hebrews", "James", "1 Peter", "2 Peter", "1 John", "2 John", "3 John", "Jude", "Revelation"]


def fetch(url, folder):
    file = folder / url.rsplit("/", 1)[1]
    if not file.exists():
        request = urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"})
        file.write_bytes(urllib.request.urlopen(request, timeout=300).read())
    return file.read_bytes()


def plain(text):
    """A line of USFM without its notes and word numbers. The words the translators added are in _italics_."""
    text = re.sub(r"\\f .*?\\f\*", "", text)
    text = re.sub(r"\\\+?w ([^|\\]*)\|[^\\]*\\\+?w\*", r"\1", text)
    text = re.sub(r"\\\+?add\*|\\\+?add ", "_", text)
    text = re.sub(r"\\\+?(nd|wj|tl)\*|\\\+?(nd|wj|tl) ", "", text)
    text = re.sub(r"_( ?)([^_]*?)( ?)_", r"\1_\2_\3", text) # Spaces belong outside.
    text = re.sub(r"\s+", " ", text).strip()
    text = re.sub(r"_ _|__", lambda q: " " if " " in q.group() else "", text)
    assert "\\" not in text and "|" not in text and text.count("_") % 2 == 0, text
    return text


def slanted(text):
    """A psalm's title or the note under a letter: all of it in italics, with what was italic upright, as printed."""
    return "_" + re.sub(r"^_|_$", "", text) + "_" if not (text.startswith("_") or text.endswith("_")) else "_" + text.replace("_", "") + "_"


def first_source(folder):
    """[(title of the book, [chapter: list of paragraphs])]"""
    books = []
    with zipfile.ZipFile(io.BytesIO(fetch(SOURCE, folder))) as packed:
        for file in sorted(q for q in packed.namelist() if q.endswith(".usfm")):
            named, chapters, into_verse = [], [], False
            for line in packed.read(file).decode("utf-8-sig").splitlines():
                mark, _, rest = line.strip().partition(" ")
                if mark in ("\\mt1", "\\mt2"):
                    named.append(plain(rest).upper())
                elif mark == "\\c":
                    assert int(rest) == len(chapters) + 1, line
                    chapters.append([])
                elif mark == "\\v":
                    number, _, words = rest.partition(" ")
                    chapters[-1].append(f"{int(number)} {plain(words)}")
                elif mark == "\\d":
                    chapters[-1].append(slanted(plain(rest)))
                elif mark == "\\s1": # A Hebrew letter in Psalm 119, or the note under a letter.
                    words = plain(rest)
                    chapters[-1].append(words if words == words.upper() else slanted(words))
                elif mark in ("\\p", "\\q1", "\\b"):
                    if rest.strip(): # A verse that goes on after a break
                        chapters[-1][-1] += " " + plain(rest)
                else:
                    assert mark in ("\\id", "\\h", "\\toc1", "\\toc2", "\\toc3", ""), line
            books.append((named, chapters))
    return books


def second_source(folder):
    """Every verse of the second source in order: (chapter, verse, words)."""
    text = fetch(SECOND, folder).decode("utf-8-sig").replace("\r", "")
    text = text.split("*** START OF", 1)[1].split("*** END OF", 1)[0]
    found = re.split(r"(?<!\S)(\d+):(\d+)\s", text)
    return [(int(a), int(b), re.sub(r"\n\n\n[\s\S]*", "", c)) for a, b, c in zip(found[1::3], found[2::3], found[3::3])]


def bare(text):
    return re.findall(r"[a-z]+", text.lower().replace("’", "").replace("'", "").replace("æ", "ae").replace("-", ""))


def main(folder):
    folder.mkdir(parents=True, exist_ok=True)
    names, source = OLD + NEW, first_source(folder)
    assert len(source) == len(names) == BOOKS
    chapters, index, verses = [], [], []
    for number, (name, (title, own)) in enumerate(zip(names, source)):
        counts = []
        for i, paragraphs in enumerate(own):
            numbered = [q for q in paragraphs if q[0].isdigit()]
            assert [int(q.split(" ", 1)[0]) for q in numbered] == list(range(1, len(numbered) + 1)), f"{name} {i + 1}"
            verses += [(i + 1, k + 1, name, q.split(" ", 1)[1]) for k, q in enumerate(numbered)]
            counts.append(len(numbered))
            if i == 0: # The book's whole title, in lines short enough to stand in the middle.
                lines = [q for line in title for q in re.split(r" (?=OTHERWISE CALLED|COMMONLY CALLED)|(?<=MOSES), ", line)]
                assert all(len(q) <= 70 for q in lines), lines
                paragraphs = lines + paragraphs
            chapters.append({"title": f"{name.replace('Psalms', 'Psalm')} {i + 1}", "listed": name if i == 0 else "", "paragraphs": paragraphs})
        index.append({"name": name, "new": name in NEW, "first": len(chapters) - len(own), "verses": counts})
    assert len(chapters) == CHAPTERS and len(verses) == VERSES, (len(chapters), len(verses))
    letters = collections.Counter("".join(q for c in chapters for q in c["paragraphs"]))
    assert not set(letters) & set("\t\n*{}<>\"\\|"), letters

    other = second_source(folder)
    assert [q[:2] for q in other] == [q[:2] for q in verses], (len(other), "verses in the second source")
    odd = []
    for (chapter, verse, name, ours), (_, _, theirs) in zip(verses, other):
        if "".join(bare(ours)) != "".join(bare(theirs)):
            a, b = bare(ours), bare(theirs)
            odd.append((f"{name} {chapter}:{verse}", [(" ".join(a[i:j]), " ".join(b[k:l])) for tag, i, j, k, l in difflib.SequenceMatcher(None, a, b, False).get_opcodes() if tag != "equal"]))
    for where, how in odd:
        print("  differs:", where, how)
    assert len(odd) < 200, "too many verses differ"
    print(f"{BOOKS} books, {len(chapters)} chapters, {len(verses)} verses. {len(odd)} verses differ from the second source by more than spelling marks.")

    OUT.mkdir(parents=True, exist_ok=True)
    words = json.dumps({"front": FRONT, "chapters": chapters}, ensure_ascii=False, separators=(",", ":")).encode()
    (OUT / "bible.json.gz").write_bytes(gzip.compress(words, 9, mtime=0))
    (OUT / "bible_books.json").write_text("[\n" + ",\n".join(json.dumps(q, separators=(", ", ": ")) for q in index) + "\n]\n")
    print(f"{len(words) >> 10} KB, {(OUT / 'bible.json.gz').stat().st_size >> 10} KB packed")


if __name__ == "__main__":
    if len(sys.argv) > 1:
        main(Path(sys.argv[1]))
    else:
        with tempfile.TemporaryDirectory() as new:
            main(Path(new))
