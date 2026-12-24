#!/usr/bin/env python3
"""Fetches the whole of Moby-Dick from Project Gutenberg and writes data/moby_dick/book.json.

  tools/moby/book.py

{"title", "author", "year", "source", "chapters": [{"title", "paragraphs": ["..."]}]}
Emphasis is marked _like this_, and a line break inside verse or a sign is a newline.
"""
import json
import re
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCE = "https://www.gutenberg.org/ebooks/2701"
HEADING = re.compile(r"^ *(ETYMOLOGY\.|EXTRACTS\.? \(.*|CHAPTER \d+\. .*|Epilogue)$", re.M)

text = urllib.request.urlopen("https://www.gutenberg.org/cache/epub/2701/pg2701.txt", timeout=120).read().decode("utf-8-sig").replace("\r\n", "\n")
text = text[text.index("*** START"):text.index("*** END")]
found = list(HEADING.finditer(text))
first = [i for i, m in enumerate(found) if m.group(1).startswith("ETYMOLOGY")][1] # After the contents
found = found[first:]
chapters = []
for i, m in enumerate(found):
    body = text[m.end():found[i + 1].start() if i + 1 < len(found) else len(text)]
    paragraphs = []
    for block in re.split(r"\n\s*\n", body.strip("\n")):
        lines = [line.rstrip() for line in block.split("\n") if line.strip()]
        if not lines:
            continue
        margin = 2 if i < 2 else 0 # The front matter is set in as a whole.
        indented = all(line.startswith(" " * (margin + 1)) for line in lines) and len(lines) > 1
        paragraphs.append(("\n" if indented else " ").join(line.strip() for line in lines))
    chapters.append({"title": m.group(1), "paragraphs": paragraphs})
out = ROOT / "data/moby_dick/book.json"
out.parent.mkdir(parents=True, exist_ok=True)
book = {"title": "Moby-Dick; or, The Whale", "author": "Herman Melville", "year": 1851, "source": SOURCE, "chapters": chapters}
out.write_text(json.dumps(book, ensure_ascii=False, indent=1) + "\n")
print(len(chapters), "chapters,", sum(len(p.split()) for c in chapters for p in c["paragraphs"]), "words")
