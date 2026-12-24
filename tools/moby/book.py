#!/usr/bin/env python3
"""Fetches the whole of Moby-Dick from Project Gutenberg and writes data/moby_dick/book.json.

  tools/moby/book.py

{"title", "author", "year", "source", "chapters": [{"title", "paragraphs": ["..."]}]}
- Emphasis is marked _like this_.
- A newline inside a paragraph is a line of verse, or of a table, whose cells are parted by a tab.
- A paragraph that starts with "*" is a footnote to the one before it, which has a "*" at the word.

It reads the edition's web page, which keeps the lines of the verse, and checks every word
against the plain text edition. It also writes data/moby_dick/hyphens.json: where the book's long
words may be parted at the end of a line, by the TeX project's patterns for American English.
"""
import html
import json
import re
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCE = "https://www.gutenberg.org/ebooks/2701"
FILES = "https://www.gutenberg.org/cache/epub/2701/"
PATTERNS = "https://raw.githubusercontent.com/hyphenation/tex-hyphen/master/hyph-utf8/tex/generic/hyph-utf8/patterns/txt/"
HEADING = re.compile(r"^(ETYMOLOGY\.|EXTRACTS\. \(.*|CHAPTER \d+\. .*|Epilogue)$")
BLOCK = re.compile(r"<(h2|h3|p|pre|table)\b[^>]*>(.*?)</\1>", re.S)
SHORTEST = 6 # Shorter words are never parted.


def fetch(url):
    return urllib.request.urlopen(url, timeout=120).read().decode("utf-8-sig").replace("\r\n", "\n")


def plain(text):
    """Turns markup into the marks the game knows."""
    text = re.sub(r"<!--.*?-->", "", text, flags=re.S)
    # Emphasis may run over several lines. Each line gets its own marks.
    def emphasis(m):
        return "\n".join(re.sub(r"^(\s*)(.*?)(\s*)$", r"\1_\2_\3", line) if line.strip() else line for line in m.group(1).split("\n"))
    text = re.sub(r"<i>(.*?)</i>", lambda m: emphasis(m) if "“Sweet fields" in m.group(1) else "_" + " ".join(m.group(1).split()) + "_", text, flags=re.S)
    return html.unescape(re.sub(r"<[^>]+>", "", text)).replace("\u200f", "").replace("\u200e", "")


def flow(text):
    return re.sub(r"\s+", " ", text).strip()


def read(page):
    page = page[page.index("*** START"):page.index("*** END")]
    chapters, here = [], None
    for kind, body in BLOCK.findall(page):
        if kind == "h2":
            title = flow(plain(body))
            if HEADING.match(title):
                here = {"title": title, "paragraphs": []}
                chapters.append(here)
            continue
        if here is None:
            continue
        out = here["paragraphs"]
        if kind == "table":
            rows = [[flow(plain(cell)) for cell in re.findall(r"<td>(.*?)</td>", row, re.S)] for row in re.findall(r"<tr>(.*?)</tr>", body, re.S)]
            out.append("\n".join("\t".join(cell for cell in row if cell) for row in rows))
        elif kind == "pre" and not body.strip().startswith("*"):
            for verse in re.split(r"\n\s*\n", plain(body).strip("\n")):
                lines = [line.rstrip() for line in verse.split("\n") if line.strip()]
                edge = min(len(line) - len(line.lstrip()) for line in lines)
                # Some lines are set in from the rest. Two spaces are enough to say so.
                out.append("\n".join(("  " if len(line) - len(line.lstrip()) > edge + 1 else "") + line.strip() for line in lines))
        elif flow(plain(body)):
            out.append(flow(plain(body)))
    return chapters


def words(text):
    return re.findall(r"[^\W_]+", text)


def check(chapters, text):
    """Fails unless the plain text edition has the same words in the same order."""
    text = text[text.index("*** START"):text.index("*** END")]
    text = text[text.index("ETYMOLOGY.", text.index("Epilogue")):]
    wanted = words(text)
    found = [w for c in chapters for t in [c["title"], *c["paragraphs"]] for w in words(t)]
    for i, (a, b) in enumerate(zip(found, wanted)):
        assert a == b, f"word {i}: {found[i - 5:i + 5]} is not {wanted[i - 5:i + 5]}"
    assert len(found) == len(wanted), (len(found), len(wanted))
    return len(found)


def hyphenator():
    points = {}
    for line in fetch(PATTERNS + "hyph-en-us.pat.txt").split():
        points[re.sub(r"\d", "", line)] = [int(d or 0) for d in re.split(r"\D", line)]
    whole = {w.replace("-", ""): w for w in fetch(PATTERNS + "hyph-en-us.hyp.txt").split()}

    def part(word):
        if word in whole:
            return whole[word]
        dotted = f".{word}."
        marks = [0] * (len(dotted) + 1)
        for i in range(len(dotted)):
            for j in range(i + 1, len(dotted) + 1):
                for k, v in enumerate(points.get(dotted[i:j], ())):
                    marks[i + k] = max(marks[i + k], v)
        return "".join(("-" if 3 <= i <= len(word) - 3 and marks[i + 1] % 2 else "") + letter for i, letter in enumerate(word))
    return part


if __name__ == "__main__":
    chapters = read(fetch(FILES + "pg2701-images.html"))
    assert len(chapters) == 138, len(chapters)
    count = check(chapters, fetch(FILES + "pg2701.txt"))
    folder = ROOT / "data/moby_dick"
    folder.mkdir(parents=True, exist_ok=True)
    book = {"title": "Moby-Dick; or, The Whale", "author": "Herman Melville", "year": 1851, "source": SOURCE, "chapters": chapters}
    (folder / "book.json").write_text(json.dumps(book, ensure_ascii=False, indent=1) + "\n")
    part = hyphenator()
    long = sorted({w.lower() for c in chapters for p in c["paragraphs"] for w in re.findall(r"[A-Za-z]{%d,}" % SHORTEST, p)})
    parted = [p for p in map(part, long) if "-" in p]
    (folder / "hyphens.json").write_text(json.dumps(" ".join(parted)) + "\n")
    print(len(chapters), "chapters,", count, "words,", len(parted), "words that can be parted")
