#!/usr/bin/env python3
"""Packs the Reading Room's dictionary from Webster's Unabridged Dictionary of 1913, which
is out of copyright, as Project Gutenberg published it.

  python3 tools/assets/lib_hall_dictionary.py pg29765.txt [other texts...]

Get the text from https://www.gutenberg.org/ebooks/29765. The other texts are any plain books,
which say what words people really use. It writes data/grand_library/hall_dictionary.json.gz:

  {"words": {"library": [["Li′bra·ry, n.", "Origin, or empty", ["1. A considerable ...", ...]], ...]},
   "days": ["noctuary", ...]}      A word for each day
"""
import collections, gzip, json, re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
WANTED = 18000
# Slurs, and words whose entries of 1913 are written with contempt.
LEAVE_OUT = re.compile(r"negro|nigg|mulatto|quadroon|octoroon|squaw|savages?\b|savagery|heathen|barbar|\bjews?\b|jewess|hottentot|kaffir|\bcaf+[ei]r|coolie|chinaman|chinam|\bjap\b|gyps|half-?breed|half-?caste|papist|popish|idiot|imbecil|lunatic|cripple|harlot|whore|prostitut|strumpet|lewd|coition|copulat|sexual|venereal|\brape|ravish|bastard|excrement|\bdung|\banus|\bpenis|vagina|testicl|genital|slaves?\b|slavery|enslave|indians?\b|bushm[ae]n|darky|darkey|pickaninny|mongol|ethiop|eunuch|concubin|catamite|sodom|pederast|bugger|aborig|\braces?\b|\btribes?\b|african|cannibal|suicid", re.I)
DAYS = """noctuary lucubration crepuscule quire palimpsest marginalia colophon vellum incunabula folio lantern lucifugous noctivagant
bibliopegy bibliomania bibliotaph codex catchword deckle duodecimo errata librarian foxed gloaming inkhorn susurration whist
taciturn eavesdrop vesper hush perusal philology scriptorium sizar rubric scrivener vellicate umbrage penumbra moonstruck serendipity
tenebrous owl owlet somniloquist somnambulist ubiquity vigil wick wonder quill quondam quiddity rigmarole sexton solace stillness
ephemera cartouche almanac ampersand anagram anonym antiquary apocrypha archive asterisk candor catalogue chiaroscuro chronicle
cryptography dog-ear dogs-eared elucidate enigma epigraph epilogue fable gazette ghost gloss glossary hieroglyph illuminate index
interleave isinglass labyrinth lamplighter lore lullaby manuscript mnemonic nocturne obelus odyssey orrery ossuary parchment pen
postscript preface quarto recto verso riddle rune scribe scroll secret serif sepia shelf silence spectacles stanza story synonym
tome twilight typography undertone unread vade-mecum watchword whisper word yesterday zephyr zenith""".split()


def spoken(head: str) -> str:
    """Li"bra*ry becomes Li′bra·ry."""
    return re.sub(r"·+", "·", head.replace('"', "′").replace("`", "″").replace("*", "·").replace("′·", "′")).strip()


def paragraphs(lines: list[str]) -> list[list[str]]:
    out, now = [], []
    for line in lines + [""]:
        if line.strip():
            now.append(line.strip())
        elif now:
            out.append(now)
            now = []
    return out


def split_quote(lines: list[str]) -> tuple[str, str]:
    """The text is filled to 69 columns, so a line cut short is where a quotation starts."""
    for i in range(1, len(lines)):
        if len(lines[i - 1]) + 1 + len(lines[i].split(" ")[0]) < 67 and re.match(r'["A-Z(]', lines[i]) and re.search(r"[.?!\])]$|[a-z]$", lines[i - 1]):
            rest = lines[i:]
            for j in range(1, len(rest)): # Only the first of several quotations.
                if len(rest[j - 1]) + 1 + len(rest[j].split(" ")[0]) < 67 and re.search(r"\.$", rest[j - 1]):
                    rest = rest[:j]
                    break
            return " ".join(lines[:i]), " ".join(rest)
    return " ".join(lines), ""


def read(text: str) -> dict[str, list]:
    text = text[text.index("*** START"):text.index("*** END")].replace("\r", "")
    blocks = re.split(r"\n\n(?=[A-Z][A-Z' ;-]*\n[A-Z])", text)
    found: dict[str, list] = {}
    for block in blocks:
        lines = block.strip("\n").split("\n")
        if len(lines) < 3 or not re.fullmatch(r"[A-Z][A-Z' ;-]*", lines[0]):
            continue
        paras = paragraphs(lines[1:])
        head = " ".join(paras[0])
        origin = ""
        match = re.search(r"Etym: \[(.*?)\](?:\s|$)", head)
        if match:
            origin = match.group(1)
        kind = re.sub(r"Etym:.*", "", head)
        kind = re.sub(r"\[.*?\]|\(.*?\)", "", kind).strip(" ;,")
        # A definition can start on the same line as the word.
        same = re.match(r"^(\S+?, (?:n|v|a|adv|prep|conj|interj|pron|p|imp|vb)\.(?: ?(?:t|i|n|a|p|pl)\.)*(?:; ?pl\. [^.]+\.)?)", kind)
        kind = re.sub(r"\s+([,;.])", r"\1", re.sub(r"\(,?", "", same.group(1) if same else kind[:60])).strip()
        senses, number = [], ""
        for para in paras[1:]:
            if para[0].startswith("Note:") or para[0].startswith("Syn."):
                continue
            plain, quote = split_quote(para)
            plain = re.sub(r"Etym: \[.*?\]\s*", "", plain)
            at = re.match(r"^(\d+)\.\s*(.*)$", plain)
            if at:
                number, plain = at.group(1), at.group(2)
            plain = re.sub(r"^\(\w\)\s*(?=Defn)", "", plain)
            plain = plain.replace("Defn: ", "").strip()
            if len(plain) < 4 or re.fullmatch(r"\([A-Z][\w. ]*\)", plain):
                continue
            if len(plain) > 280: # Up to the end of a sentence.
                cut = max(plain.rfind(". ", 100, 280), plain.rfind("; ", 100, 280))
                plain = plain[:cut].rstrip(" ;.") + "." if cut > 0 else ""
            if not plain or re.search(r"[~|\\_=<>{}#]", plain):
                number = "" if not plain else number
                continue
            if number:
                plain = f"{number}. {plain}"
                number = ""
            if quote and 24 < len(quote) < 110 and re.search(r"\. [A-Z][\w. ]{2,18}\.$", quote) and not re.search(r"[~|\\_=<>{}#\[]", quote) and not LEAVE_OUT.search(quote):
                plain += "\n" + quote
            senses.append(plain)
        if not senses:
            continue
        entry = [spoken(kind), origin if len(origin) < 100 and not re.search(r"[~|\\_=<>{}#]|root", origin) else "", senses[:5]]
        for word in re.split(r"; ", lines[0].lower()):
            word = word.strip()
            if word and not word.endswith("-") and not word.startswith("-"):
                found.setdefault(word, []).append(entry)
    return found


def main() -> None:
    source = Path(sys.argv[1]).read_text(encoding="utf-8-sig")
    found = read(source)
    print(len(found), "words with a meaning")
    used = collections.Counter(re.findall(r"[a-z]+", source.lower()))
    for path in sys.argv[2:]:
        for word, many in collections.Counter(re.findall(r"[a-z]+", Path(path).read_text(encoding="utf-8", errors="replace").lower())).items():
            used[word] += many * 6
    good = {}
    for word, entries in found.items():
        entries = [e for e in entries if not LEAVE_OUT.search(word + " " + " ".join(e[2]))]
        # The fuller entries come first, so that a bare cross-reference comes last.
        entries.sort(key=lambda e: -min(len(e[2]) // 2 + (len(" ".join(e[2])) > 60), 2))
        if entries and " " not in word and len(word) > 1 or word in ("a", "i", "o") and entries:
            good[word] = entries[:3]
    days = [w for w in dict.fromkeys(DAYS) if w in good and len(" ".join(good[w][0][2])) > 30]
    print("no entry for", [w for w in DAYS if w not in days])

    def worth(word: str) -> float:
        body = " ".join(" ".join(e[2]) for e in good[word])
        points = used[word] ** 0.5
        points += min(len(body), 400) / 200
        points += 2 if "\n" in body else 0
        points -= 3 if len(body) < 40 else 0
        points -= 1.5 if re.search(r"\((Bot|Zo[oö]l|Chem|Min|Anat|Med|Paleon)", body) else 0
        points -= 2 if "[Obs.]" in body else 0
        return points
    kept = set(sorted(good, key=worth, reverse=True)[:WANTED - 900]) | set(days)
    # Where the entries send the reader has to be there.
    for word in sorted(kept):
        for entry in good[word]:
            for other in re.findall(r"(?:[Ss]ee|Cf\.|Same as|Syn\. of) ([A-Z][a-z'-]+)", " ".join(entry[2])):
                if other.lower() in good and len(kept) < WANTED:
                    kept.add(other.lower())
    out = {"words": {w: good[w] for w in sorted(kept)}, "days": days}
    packed = gzip.compress(json.dumps(out, ensure_ascii=False, separators=(",", ":")).encode(), 9, mtime=0)
    (ROOT / "data/grand_library/hall_dictionary.json.gz").write_bytes(packed)
    print(len(kept), "words,", len(packed) // 1024, "KB,", len(days), "days")


main()
