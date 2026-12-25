"""How tools/library/books.py cuts each book into chapters. Read `Book.split` there for the words used.

at: which headings begin a chapter ("h2" unless it says otherwise). only: and only those that match.
as_head: paragraphs that are headings, with a level. letters: headings may be single letters.
part: headings that name a part, which goes before the titles of its chapters. part_text: a part has words of its own.
skip: chapters to leave out, besides contents, indexes and the like. drop: paragraphs and headings to leave out.
begin, stop: words to begin and stop at. open: the title of a chapter that begins before any heading.
heads: replacements in headings. names: better titles. number: the word before a bare numeral. volumes: more than one Gutenberg book.
pictures: keep the pictures. alts: and their descriptions. not_pictures: names of files to leave out.
whole: headings that belong to no part. join: False where a short first line isn't the rest of a title.
lead: pictures over a heading belong to its chapter. layout: classes of tables that only hold things in place. notes: False where links with asterisks aren't footnotes.
gone, keep: classes to leave out or in. fix: replacements. before, after: functions that change blocks or chapters.
front: lines of the title page after the author's name.
"""

import re

# The title page and the reprint's copyright lines.
POTTER = r"^BY$|^BEATRIX POTTER$|^_Author|^THE (TALE|TAILOR) OF|^GLOUCESTER$|^NEW YORK$|WARNE|Frederick Warne & Co|COPYRIGHT|All rights reserved|^PRINTED IN|^Printed and bound|^First published|^ISBN|^12 13 14"

RECIPES = {}


def leaves_titles(blocks):
    """The contents of Leaves of Grass tell the titles of its poems from lines that stand alone."""
    start = max(i for i, b in enumerate(blocks) if b[0] == "h" and b[2].startswith("BOOK I. "))
    titles = {b[-1].strip() for b in blocks[:start] if b[0] == "p"}
    out = []
    for block in blocks[start:]:
        if block[0] == "p" and block[1].strip() in titles:
            block = ("h", 4, re.sub(r"[.!?,;:]+$", "", block[1].strip()))
        elif block[0] == "p" and out and out[-1][0] == "h" and out[-1][2].startswith("BOOK ") and "\n" not in block[1]:
            block = ("h", 4, block[1])
        out.append(block)
    return out



def dickinson_series(chapters):
    """Her poems came out in three series, each with the same parts."""
    series = 0
    for chapter in chapters:
        if chapter["title"] == "Preface":
            series += 1
        chapter["title"] = f"{['', 'First', 'Second', 'Third'][series]} Series: {re.sub(r'^[IV]+[.] ', '', chapter['title'])}"


def salome_play(blocks):
    """The speaker's name stands on a line of its own."""
    out = []
    for block in blocks:
        text = block[-1]
        if block[0] == "p" and out and out[-1][0] == "name" and text[0] not in "[*":
            block = ("p", f"{out.pop()[1]}. {text}")
        elif block[0] == "p" and re.fullmatch(r"[A-ZÉ][A-ZÉ’', ]+\.?", text) and len(text) < 40 and text != "CURTAIN.":
            block = ("name", text.strip(" ."))
        if block[0] == "p" and block[1].startswith("SCENE.—"):
            out.append(("h", 3, "SALOMÉ"))
        out.append(block)
    return [("p", b[1]) if b[0] == "name" else b for b in out]


def houdini_contents(blocks):
    """The contents have each chapter's matter in small letters, and the chapters have it in capitals."""
    matter = [re.sub(r"^[IVX]+\. ", "", b[1]) for b in blocks if b[0] == "p" and re.match(r"[IVX]+\. ", b[1])]
    out, many = [], 0
    for block in blocks:
        if block[0] == "p" and out and out[-1][0] == "h" and many and re.match(r"CHAPTER \w+", out[-1][2]):
            block = ("p", f"_{matter[many - 1]}_")
        if block[0] == "h" and re.match(r"CHAPTER \w+", block[2]):
            many += 1
        out.append(block)
    return out


def numbered_twins(chapters):
    """Chapters of the same name tell themselves apart."""
    names = [c["title"] for c in chapters]
    seen = {}
    for chapter in chapters:
        name = chapter["title"]
        if names.count(name) > 1:
            seen[name] = seen.get(name, 0) + 1
            chapter["title"] = f"{name}, {['', 'I', 'II', 'III', 'IV', 'V', 'VI'][seen[name]]}"


def bracket_notes(blocks):
    """Footnotes that stand at the end of the book as "[Footnote 4: Page 27. ...]" go under their paragraphs."""
    notes, rest = {}, []
    for block in blocks:
        m = re.match(r"\[Footnote (\d+): (?:Page \d+\. )?(.*)\]$", block[-1], re.S) if block[0] == "p" else None
        if m:
            notes[m.group(1)] = m.group(2)
        else:
            rest.append(block)
    out = []
    for block in rest:
        found = re.findall(r"\[(\d+)\]", block[-1]) if block[0] == "p" else []
        out.append(("p", re.sub(r"\[\d+\]", "*", block[1])) if found else block)
        out += [("note", "*" + notes[n]) for n in found if n in notes]
    return out


def synopses(blocks):
    """What a chapter holds, in a line of dashes under its heading, leans."""
    out = []
    for block in blocks:
        if block[0] == "p" and out and out[-1][0] == "h" and block[1].count("—") > 2 and len(block[1]) < 900:
            block = ("p", f"_{block[1].replace('_', '')}_")
        out.append(block)
    return out


def dance_words(blocks):
    """The verses are in French and Latin. The list of the cuts says in English what each one shows."""
    found = {}
    for block in blocks:
        if block[0] == "p" and "_Die Schöpfung" in block[1] or block[0] == "p" and re.search(r"\tXL", block[1]):
            for part in re.split(r"\n(?=[^\n]*\t)", block[1]):
                m = re.match(r"[^\t]*\t([IVXL]+)\n(.*)", part, re.S)
                if m:
                    found[m.group(1)] = re.sub(r"\s*\n\s*", " ", re.sub(r"[\"“]?_[^_]*_[\"”]?\s*|\[\]", "", m.group(2))).strip()
    out, number = [], None
    for block in blocks:
        if block[0] == "h" and re.fullmatch(r"[IVXL]+\.?", block[2].strip()):
            number = block[2].strip(" .")
        if number in found and block[0] == "p" and re.search("[a-z]{3}", block[1]):
            out.append(("p", found.pop(number)))
        out.append(block)
    return out


def side_heads(blocks):
    """The names of places in the margin become headings, and a tablet's lines one inscription."""
    out = []
    for i, block in enumerate(blocks):
        after = next((b for b in blocks[i + 1:] if b[0] != "img"), None)
        if block[0] == "p" and len(block[1]) < 60 and "\n" not in block[1] and after and after[0] == "p" and len(after[1]) > 80 and not re.search(r"[,:;?!]$", block[1]):
            block = ("h", 5, block[1])
        elif block[0] == "h" and block[1] == 4:
            if out and out[-1][0] == "p" and out[-1][-1] is TABLET:
                out[-1] = ("p", out[-1][1] + "\n" + block[2], TABLET)
            else:
                out.append(("p", block[2], TABLET))
            continue
        out.append(block)
    return [b[:2] if b[-1] is TABLET else b for b in out]


TABLET = object()


def patience_games(blocks):
    """Each game's name, which stands under its picture, becomes a heading over both."""
    names = {n.strip() for b in blocks if b[0] == "p" and "THE FISH-BONE\n" in b[1] for n in re.split(r"[\t\n]", b[1])}
    out = []
    for block in blocks:
        text = block[-1].strip(" .")
        if block[0] == "cap" and text in names:
            continue
        out.append(("h", 2, text) if block[0] == "p" and text in names else block)
    return out


def oz_chapters(blocks):
    """The names of the chapters are in pictures. They come from the list at the front."""
    names = {}
    for block in blocks:
        for number, name in re.findall(r"CHAPTER ([IVXL]+)\.—(.*?)\.?(?=\n|$)", block[-1]) if block[0] == "p" else []:
            names[number] = name
    out = []
    for block in blocks:
        m = re.fullmatch(r"Chapter ([IVXL]+)", block[-1]) if block[0] == "img" else None
        if m:
            out.append(("h", 2, f"Chapter {m.group(1)}\n{names[m.group(1)]}"))
        out.append(block)
    return out


def grimm_stories(blocks):
    """Each story's name is in a picture over its first words, below its headpiece."""
    out = []
    for block in blocks:
        if block[0] == "img" and "-title" in block[1]:
            held = [out.pop()] if out and out[-1][0] == "img" else []
            out += [("h", 2, block[3].upper()), *held]
        else:
            out.append(block)
    return out


def window_pages(blocks):
    """Kate Greenaway's pages have the verse in the picture. Each one comes with its words below."""
    out, held = [], []
    for block in blocks:
        if block[0] == "p" and re.fullmatch(r"\d+", block[1].strip()):
            if int(block[1]) > 12:
                out.append(("img", f"images/col{int(block[1]) + 1:02}-f.jpg", None, ""))
                out += held
            held = []
        elif block[0] == "p" and "[" not in block[1]:
            held.append(("p", block[1].replace("\t", "\n")))
    return out


def small_heads(blocks):
    """Short lines with capitals and no full stop, over a paragraph, are headings."""
    out = []
    for block in blocks:
        if block[0] == "p" and 3 < len(block[1]) < 66 and not re.search(r"[.,:;!\"”—-]$|[\t\n]|^[\"“(]", block[1]) and block[1].istitle():
            block = ("h", 5, block[1])
        out.append(block)
    return out


def herbs(blocks):
    """The herbs run on for hundreds of pages, so each letter is a chapter."""
    start = next(i for i, b in enumerate(blocks) if b[0] == "h" and re.match(r"THE\s+ENGLISH PHYSICIAN\s+ENLARGED", b[2]))
    stop = next(i for i, b in enumerate(blocks) if b[0] == "h" and b[2].startswith("DIRECTIONS FOR MAKING"))
    names = [b[2] for b in blocks[start + 1:stop] if b[0] == "h"]
    out, letter, many = blocks[:start], "", 0
    for block in blocks[start + 1:stop]:
        if block[0] == "h":
            many += 1
            first = block[2].removeprefix("THE ")[0]
            if first > letter and sum(name.removeprefix("THE ")[0] == first for name in names[many:many + 6]) > 1:
                letter = first
                out.append(("h", 2, f"HERBS: {letter}"))
        out.append(block)
    return out + blocks[stop:]


def flash_words(blocks):
    """The letters inside the gamblers' list aren't chapters."""
    start = next(i for i, b in enumerate(blocks) if b[0] == "h" and b[2] == "APPENDIX.")
    return blocks[:start] + [("h", 4, b[2]) if b[0] == "h" and len(b[2]) == 1 else b for b in blocks[start + 1:]]


def nonsense_rhymes(blocks):
    """A rhyme's first word has a line of stars before it, for the way back to the list."""
    out = []
    for block in blocks:
        if block[0] == "p":
            text = re.sub(r"^\*+\s*", "", block[1])
            if not text.strip():
                continue
            block = ("p", text)
        out.append(block)
    return out


RECIPES.update({
    # A. Novels
    "pride_and_prejudice": {"heads": [(r"^.*(?=CHAPTER [IVXL]+)", ""), (r"^Chapter I\.\]", "CHAPTER I.")], "begin": r"Chapter I\.", "stop": r"^CHISWICK PRESS"},
    "my_antonia": {"part": r"^BOOK [IV]+", "number": "Chapter"},
    "maggie": {"at": "h3"},
    "tale_of_two_cities": {"part": r"^Book the"},
    "white_nights": {"drop": r"^AND OTHER STORIES|Prohartchin\t|^CONTENTS|^FROM THE RUSSIAN BY|Printed in Great Britain|HEINEMANN|THE MACMILLAN COMPANY", "stop": r"^The list of novels|^Printed in Great Britain by|^NOVELS BY", "as_head": [(r"^(WHITE NIGHTS|NOTES FROM UNDERGROUND\*?|A FAINT HEART|A CHRISTMAS TREE AND A WEDDING|POLZUNKOV|A LITTLE HERO|MR\. PROHARTCHIN)$", 2)], "front": ["Translated by Constance Garnett"]},
    "great_gatsby": {"number": "Chapter"},
    "room_with_a_view": {"part": r"^PART "},
    "voyage_of_the_beagle": {"heads": [(r"^(CHAPTER \w+) — ", r"\1\n")]},
    "frederick_douglass": {"skip": r"FREDERICK DOUGLASS"},
    "bartleby": {"open": "Bartleby, the Scrivener", "front": ["A Story of Wall Street"]},
    "mrs_dalloway": {"open": "Mrs. Dalloway"},
    "age_of_innocence": {"skip": "A Note on the Text", "at": "h3", "part": r"^Book I", "number": "Chapter"},
    "ethan_frome": {"number": "Chapter", "begin": r"^I had the story", "open": "Ethan Frome"},
    "scarlet_letter": {"drop": r"Printed by Welch"},
    # B. Poems, plays and essays
    "meditations": {"at": "h2 h3", "number": "Book", "begin": "^BIOGRAPHICAL SKETCH", "stop": "^INDEX", "heads": [(r"^BIOGRAPHICAL SKETCH$", "BIOGRAPHICAL SKETCH OF MARCUS AURELIUS"), (r"^THE PHILOSOPHY$", "THE PHILOSOPHY OF ANTONINUS"), (r"^(OF|MARCUS AURELIUS ANTONINUS\.|ANTONINUS\.|THE THOUGHTS)$", "")], "front": ["Translated by George Long"]},
    "dracula": {"stop": r"^THE END|^There’s More to Follow", "names": {"Dr. Seward’s Phonograph Diary, Spoken by van Helsing": "Chapter XXIV. Dr. Seward’s Phonograph Diary, Spoken by Van Helsing"}},
    "songs_of_innocence": {"part": r"^SONGS OF"},
    "rur": {"stop": r"PROPERTY LIST", "at": "h2", "names": {"R. U. R. Story of the Play": "The Story of the Play", "R. U. R. (Rossum’s Universal Robots)": "The Cast", "Description of Characters": "The Characters"}, "fix": [(r"^([A-Z][A-Za-z. ]{2,18}): ", lambda m: m.group(1).upper() + ": ")], "front": ["Translated by Paul Selver", "Adapted by Nigel Playfair"]},
    "dickinson": {"plain": True, "letters": True, "after": dickinson_series, "drop": r"^Edited by|^MABEL LOOMIS TODD|^([Ff][Ii][Rr][Ss][Tt]|SECOND|THIRD|Second|Third) S[Ee][Rr][Ii][Ee][Ss]$|^by EMILY DICKINSON", "at": "h2", "as_head": [(r"^(PREFACE\.?|[IV]+\. (LIFE|LOVE|NATURE|TIME AND ETERNITY)\.?)$", 2), (r"^Poems$|^by Emily Dickinson$", 1), (r"^[IVXLC]+\.$|^[^a-z]{3,60}$", 4)]},
    "mountain_interval": {"lines": r"\bcg\b", "stop": r"HENRY HOLT|COMPANY\s+PUBLISHERS"},
    "the_elevator": {"number": "Part"},
    "weary_blues": {"at": "h2 h3", "part_text": True, "begin": r"^INTRODUCING LANG", "names": {"I": "Introducing Langston Hughes to the Reader, I", "II": "Introducing Langston Hughes to the Reader, II", "Poème D’automne": "Poème d’Automne"}, "part": r"^(DREAM VARIATIONS|THE NEGRO SPEAKS OF RIVERS|BLACK PIERROT|WATER-FRONT STREETS|SHADOWS IN THE SUN|OUR LAND)$"},
    "raven": {"pictures": True, "at": "h2", "skip": r"THE POEM", "front": ["With pictures by Gustave Doré"]},
    "sonnets": {"number": "Sonnet"},
    "hamlet": {"play": 72, "at": "h3", "part": r"^ACT "},
    "midsummer": {"play": 72, "at": "h3", "part": r"^ACT "},
    "walden": {},
    "leaves_of_grass": {"only": r"^BOOK ", "before": leaves_titles, "heads": [(r"^BOOKXXXV", "BOOK XXXV")]},
    "importance_of_being_earnest": {"play": 1, "heads": [(r"^SCENE$", "")]},
    "salome": {"at": "h3", "pictures": True, "before": salome_play, "begin": r"NOTE ON", "drop": r"^(NEW STAGE CLUB|\"SALOMÉ,\"|BY OSCAR WILDE|May 10th)|^Cast of the Performance|MR\. HERBERT ALEXANDER|^1\. THE WOMAN IN THE MOON", "front": ["Translated by Alfred Douglas", "Pictured by Aubrey Beardsley"]},
    # C. Ghosts, marvels and detection
    "flatland": {"at": "h3", "pictures": True, "alts": True, "part": r"^PART I", "begin": r"^Preface to the Second", "heads": [(r"^Preface to the Second.*", "Preface to the Second Edition"), (r"^By the Editor|^CONTENTS:$", "")], "drop": r"^Section\n1\.|^13\.\t"},
    "king_in_yellow": {"names": {"The Demoiselle D’ys": "The Demoiselle D’Ys"}},
    "christmas_carol": {"at": "h2 h3", "pictures": True, "alts": True, "begin": "^PREFACE", "drop": r"^(Marley’s Ghost|Mr\. Fezziwig’s Ball|Scrooge’s third Visitor|The Last of the Spirits)$", "front": ["In Prose", "Being a Ghost Story of Christmas", "With pictures by John Leech"]},
    "sherlock_holmes": {"pictures": True, "heads": [(r"^ADVENTURES OF SHERLOCK HOLMES\s+", "")], "begin": r"^Adventure I\n", "front": ["With pictures from the first edition"]},
    "machine_stops": {"at": "h3"},
    "yellow_wallpaper": {"open": "The Yellow Wallpaper"},
    "roger_ackroyd": {"pictures": True, "stop": r"GROSSET|The Books You Like to Read"},
    "waste_land": {"drop": r"— Editor$", "names": {}},
    "sleepy_hollow": {"open": "The Legend of Sleepy Hollow"},
    "turn_of_the_screw": {"number": "Chapter"},
    "runaway_skyscraper": {"at": "h3", "number": "Chapter"},
    "poe_tales": {},
    # D. History, travel and lives
    "hull_house": {"at": "h1 h2", "begin": r"^Every preface is", "open": "Preface", "drop": r"Mary Mark Ockerbloom|Celebration of Women Writers|^.{0,90} by Jane Addams \(1860|^TWENTY YEARS AT HULL|pp\. \d+-\d+\.?$", "fix": [(r"\s*\[Page \w+\]\s*", " ")]},
    "loss_of_the_titanic": {"at": "h3"},
    "pierre_curie": {"at": "h4", "pictures": True, "begin": r"^TRANSLATORS' NOTE", "part": r"^(AUTOBIOGRAPHICAL NOTES|THE LIFE STORY OF PIERRE CURIE)", "heads": [(r"^AUTOBIOGRAPHICAL NOTES.*", "AUTOBIOGRAPHICAL NOTES"), (r"^THE LIFE STORY OF PIERRE CURIE", "PIERRE CURIE")], "front": ["Translated by Charlotte and Vernon Kellogg", "With an introduction by Mrs. William Brown Meloney", "and autobiographical notes by Marie Curie"]},
    "plague_year": {"open": "A Journal of the Plague Year"},
    "opium_eater": {},
    "benjamin_franklin": {"at": "h3 h4", "pictures": True, "begin": r"^INTRODUCTION$", "stop": r"^BIBLIOGRAPHY", "drop": r"^(AUTOBIOGRAPHY|OF|BENJAMIN FRANKLIN|THE END)$", "not_pictures": r"block-", "fix": [(r"^([B-HJ-Z]) (?=[A-Z])", r"\1"), (r"^([IA]) (?=[A-Z]+ [a-z])", r"\1")]},
    "houdini": {"at": "h2 h3", "only": r"^(PREFACE|CONTENTS|CHAPTER \w+)$", "before": houdini_contents},
    "helen_keller": {"at": "h2 h3", "begin": r"^This book is in three parts", "open": "Editor’s Preface", "drop": r"^THE END$", "heads": [(r"^(I+)[.:] (THE STORY|LETTERS|A SUPP)", r"PART \1. \2"), (r"LETTERS\(", "LETTERS (")], "part": r"^PART I"},
    "popular_delusions": {"skip": r"MEMOIRS.*", "drop": r"^Contents$|^END OF VOL|^\W*MEMOIRS OF", "heads": [(r"^THE ALCHYMISTS;.*", "THE ALCHYMISTS"), (r"^INFLUENCE OF POLITICS.*", "THE HAIR AND BEARD")]},
    "first_summer_sierra": {"pictures": True, "begin": r"^CHAPTER I$"},
    "south": {"pictures": True},
    "sailing_alone": {"at": "h3", "pictures": True, "alts": True, "before": synopses, "begin": r"^_A blue-nose ancestry", "open": "Chapter I", "skip": "SAILING ALONE.*"},
    "travels_with_a_donkey": {"at": "h3", "part": r"^(VELAY|UPPER GÉVAUDAN|OUR LADY OF.*|THE COUNTRY OF THE.*)(, CONTINUED)?$", "part_text": True, "heads": [(r" \(continued\)", ", CONTINUED")], "begin": r"^My Dear Sidney Colvin", "open": "To Sidney Colvin"},
    # E. Science, useful arts and reference
    "how_to_live": {"at": "h3"},
    "devils_dictionary": {"letters": True},
    "patience": {"pictures": True, "at": "h2", "begin": r"^EXPLANATION OF THE TABLEAUX", "open": "Explanations", "before": patience_games, "lead": True},
    "bookbinding": {"pictures": True, "alts": True, "part": r"^PART I", "whole": r"^(GLOSSARY|SPECIFICATIONS|REPRODUCTIONS|NOTES?)", "stop": r"ARTISTIC CRAFTS SERIES", "before": synopses},
    "canterbury_puzzles": {"pictures": True, "only": r"^[^\d“\"]+$", "part": r"^SOLUTIONS$", "begin": r"^PREFACE$", "heads": [(r"^(\d+)\.—", r"\1. ")], "as_head": [(r"^(THE CANTERBURY PUZZLES|THE MERRY MONKS OF RIDDLEWELL|(THE )?ADVENTURES OF THE PUZZLE CLUB|THE PROFESSOR'S PUZZLES|MISCELLANEOUS PUZZLES)\.?$", 2)]},
    "candle": {"at": "h2 h4 h5", "only": r"^(PREFACE|LECTURE.*)$", "before": bracket_notes, "begin": r"^PREFACE$", "skip": r"THE CHEMICAL HISTORY.*", "drop": r"^\[Illustration|^NOTES\.$|^CONTENTS|^THE CHEMICAL HISTORY OF|^Poster’s note"},
    "boston_cook_book": {"skip": r"MISS FARMER’S SCHOOL.*", "stop": r"^_?Huntington Chambers"},
    "vocabulum": {"letters": True, "at": "h2 h3", "before": flash_words, "stop": r"^ADVERTISEMENT|^NEW BOOKS", "drop": r"^(VOCABULUM[;.]?|OR,?)$"},
    "etiquette": {"pictures": True, "alts": True, "before": small_heads, "skip": r"by emily post|etiquette|in society.*|and at home", "drop": r"^ToC$"},
    "pleasures_of_the_telescope": {"pictures": True},
    "elements_of_style": {},
    "knots": {"pictures": True, "alts": True, "at": "h2", "begin": r"^The history of ropes", "open": "Introduction"},
    "early_airplane": {"pictures": True},
    # F. Children's books
    "stories_from_andersen": {"pictures": True, "begin": r"^THE SNOW QUEEN", "front": ["With pictures by Edmund Dulac"]},
    "wizard_of_oz": {"pictures": True, "alts": True, "before": oz_chapters, "front": ["With pictures by W. W. Denslow"]},
    "velveteen_rabbit": {"pictures": True, "open": "The Velveteen Rabbit", "begin": r"^HERE was once|^There was once|^T$", "front": ["Or, How Toys Become Real", "With pictures by William Nicholson"]},
    "hand_shadows": {"pictures": True, "alts": True, "open": "Hand Shadows", "begin": r"^PREFACE$", "drop": r"^THE END$"},
    "house_that_jack_built": {"pictures": True, "open": "The House That Jack Built"},
    "babys_own_aesop": {"pictures": True, "open": "The Baby’s Own Aesop"},
    "wind_in_the_willows": {"pictures": True, "front": ["With pictures by Paul Bransom"]},
    "under_the_window": {"pictures": True, "open": "Under the Window", "before": window_pages, "front": ["Pictures and rhymes for children"]},
    "grimm": {"pictures": True, "before": grimm_stories, "front": ["Translated by Lucy Crane", "With pictures by Walter Crane"]},
    "just_so": {"pictures": True, "lead": True, "skip": r"HOW THE LEOPARD GOT HIS SPOTS|RVDYARD KIPLING", "stop": r"Country Life Press|^THE COUNTRY LIFE", "front": ["With pictures by the author and Joseph M. Gleeson"]},
    "nonsense": {"pictures": True, "not_pictures": r"(^|/)149\.", "notes": False, "alts": True, "begin": r"^NONSENSE RHYMES AND", "layout": "rhymegrid|xhtml_table_width", "at": "h2 h3", "lead": True, "before": nonsense_rhymes, "part": r"^(NONSENSE SONGS|NONSENSE STORIES|LAUGHABLE LYRICS)\.?$", "whole": r"^NONSENSE (BOTANY|ALPHABETS|COOKERY)|^INTRODUCTION|^ONE HUNDRED|^TWENTY-SIX", "after": numbered_twins, "skip": r"1894|by Edward Lear.*", "drop": r"^\d+ \d+ \d+ \d+ |^Nonsense Songs, Stories, Botany|^No\. \d No\.|^The (Owl and the Pussy-Cat The|Story of the Four Little Children who Went Round the World The|Dong with a Luminous Nose The)|^(Baccopipia|Barkia|Armchairia) \w+ \w+|^(Baccopipia|Barkia|Armchairia) \w+\.\t|^Amblongus Pie Crumb|I have married a black", "stop": r"^Index$"},
    "winnie_the_pooh": {"pictures": True, "front": ["With decorations by Ernest H. Shepard"]},
    "peter_rabbit": {"pictures": True, "open": "The Tale of Peter Rabbit", "drop": POTTER},
    "squirrel_nutkin": {"pictures": True, "open": "The Tale of Squirrel Nutkin", "drop": POTTER},
    "tailor_of_gloucester": {"pictures": True, "open": "The Tailor of Gloucester", "drop": POTTER},
    "treasure_island": {"pictures": True, "part": r"^PART ", "begin": r"^PART I", "front": ["With pictures by Milo Winter"]},
    # G. Atlases and the city
    "ten_days_mad_house": {"pictures": True, "at": "h2 h3", "part": r"^Miscellaneous Sketches", "heads": [(r"^(TRYING TO BE A SERVANT|Nellie Bly as a White Slave)\..*", r"\1")], "drop": r"^\[THE END|^BY NELLIE BLY|Vandewater Street|^TEN DAYS IN A MAD-HOUSE\.$|CONSTIPATION", "stop": r"^HEALTH FOOD CO|^Neuralgine,|^WHY ARE"},
    "nooks_and_corners": {"pictures": True, "at": "h2", "number": "Chapter", "join": False, "begin": r"INTRODUCTORY NOTE", "before": side_heads, "skip": r"NOOKS AND CORNERS|OF OLD NEW YORK"},
    "new_york_subway": {"pictures": True},
    "brooklyn_bridge": {"at": "h1 h2", "begin": r"^INTRODUCTORY", "drop": r"^(OF|ORATION|Conducted by .*|President of the Board.*|Mayor of the City.*)$", "names": {"Order of Religious Services": "Prayer by the Right Reverend A. N. Littlejohn", "Address of Wm. C. Kingsley": "Address of William C. Kingsley", "Richard S. Storrs, D.D., LL.D": "Oration of Richard S. Storrs"}},
    "making_of_an_american": {"at": "h2 h3", "begin": r"^TO THE READER", "skip": r"CHAPTER [IVX]+ .+", "drop": "^CONTENTS$"},
    "old_new_york": {"volumes": [(61297, "False Dawn"), (61290, "The Old Maid"), (61298, "The Spark"), (61321, "New Year’s Day")], "at": "h2 h3"},
    # H. Plate books and curiosities
    "marriage_of_heaven_and_hell": {"after": numbered_twins},
    "urn_burial": {"at": "h2 h3", "part": r"^HYDRIOTAPHIA", "part_text": True, "whole": r"^A LETTER|^RELIGIO", "stop": r"^NOTES TO THE", "names": {"Part the Second": "Religio Medici, Part the Second"}},
    "culpeper": {"before": herbs, "drop": r"PAUL STREET", "heads": [(r"^DIRECTIONS FOR MAKING.*", "DIRECTIONS FOR MAKING SYRUPS AND CONSERVES"), (r"\n_The way of making", "\nThe Way of Making")]},
    "dance_of_death": {"before": dance_words, "pictures": True, "drop": r"^\[\d+\w?\]$|^Of this edition"},
})

# Tenniel's pictures for Alice stand in a book of their own, and go where he and Carroll put them.
TENNIEL = [
    (2, "a White Rabbit with pink eyes"),
    (3, "a little door about fifteen inches high"),
    (4, "DRINK ME"),
    (5, "Curiouser and curiouser"),
    (6, "The Rabbit started violently"),
    (7, "up to her chin in salt water"),
    (8, "Not like cats"),
    (9, "solemnly presented the thimble"),
    (10, "in a large ring"),
    (11, "one foot up the chimney"),
    (12, "made a snatch in the air"),
    (13, "There goes Bill"),
    (14, "An enormous puppy"),
    (15, "looked at each other for some time in silence"),
    (16, "You are old, Father William"),
    (17, "back-somersault"),
    (18, "with the bones and the beak"),
    (19, "balanced an eel"),
    (20, "For the Duchess"),
    (21, "The door led right into a large kitchen"),
    (22, "neither more nor less than a pig"),
    (23, "which way I ought to go"),
    (24, "vanished quite slowly"),
    (25, "having tea at it"),
    (26, "a raven like a writing-desk"),
    (27, "to put the Dormouse into the teapot"),
    (28, "busily painting them red"),
    (29, "Off with her head!"),
    (30, "managing her flamingo"),
    (31, "cut off a head unless"),
    (32, "her arm affectionately"),
    (33, "fast asleep in the sun"),
    (34, "sitting sad and lonely"),
    (35, "dancing round and round Alice"),
    (36, "voice of the Lobster"),
    (37, "blew three blasts on the trumpet"),
    (38, "with a teacup in one hand"),
    (39, "hurriedly left the court"),
    (40, "upsetting all the jurymen"),
    (41, "Consider your verdict"),
    (42, "nothing but a pack of cards"),
]



def poems(chapters):
    """Langston Hughes called several poems only "Poem"."""
    for chapter in chapters:
        for start, name in (("For the portrait", "Poem, for the Portrait of an African Boy"), ("We have tomorrow", "Poem (We Have Tomorrow)")):
            if chapter["title"].endswith("Poem") and chapter["paragraphs"][0].startswith(start):
                chapter["title"] = chapter["title"][:-4] + name


def dance_titles(chapters):
    chapters[0]["title"], chapters[1]["title"] = "The Book, by Austin Dobson", "The Dance of Death: Chant Royal"


MORE = {
    "age_of_innocence": {"drop": r"^8$"},
    "mountain_interval": {"ends": r"^SOME RECENT POETRY"},
    "stories_from_andersen": {"ends": r"^Printed in Great Britain"},
    "winnie_the_pooh": {"ends": r"^Printed in Canada"},
    "wind_in_the_willows": {"ends": r"^Back Fly Leaf"},
    "culpeper": {"ends": r"^Abortion, "}, # A list of diseases by the numbers of the pages.
    "waste_land": {"fix": [(r"(?m) \d{1,2}0$", "")]},
    "poe_tales": {"fix": [(r"^\(\*\d+\) ", "*"), (r" ?\(\*\d+\)", "*")]},
    "just_so": {"drop": r"^\d+$"},
    "loss_of_the_titanic": {"drop": r"^\[Illustration"},
    "alice": {"inserts": [((114, f"https://www.gutenberg.org/files/114/114-h/images/alice{number:02}a.gif"), words) for number, words in TENNIEL], "front": ["With forty-two illustrations by John Tenniel"]},
    "benjamin_franklin": {"cards": True},
    "elements_of_style": {"cards": True},
    "etiquette": {"cards": True},
    "nonsense": {"fix": [(r"^([A-Z])said", r"\1 said")], "drop": r"^a b c d e|^A B C D E", "names": {"THE CUMMERBUND. An Indian Poem": "The Cummerbund: An Indian Poem"}},
    "devils_dictionary": {"drop": r"^(AFRICAN|PICKANINNY|MINSTREL)\b"},
    "four_million": {"skip": r"TOBIN’S PALM"}, # Its joke rests on a slur, said seven times.
    "weary_blues": {"after": poems},
    "south": {"fix": [(r"^ *1\. WHALEBONE WHALES.*", "WHALEBONE WHALES (_Mystacoceti_)\n  Right whales (_Balænidæ_): southern right whale (_Balæna glacialis_)\n  Rorquals (_Balænopteridæ_)\n    Finner whales (_Balænoptera_): blue, fin, sei, piked and Bryde’s\n    Humpback (_Megaptera nodosa_)"), (r"^ *2\. TOOTHED WHALES.*", "TOOTHED WHALES (_Odontoceti_)\n  Sperm whale (_Physeter catodon_)\n  Beaked whales, including bottlenose whales (_Hyperoodon rostratus_)\n  Dolphins: killer (_Orcinus orca_), black fish (_Globicephalus melas_), porpoises (_Lagenorhynchus_ sp.)")]},
    "babys_own_aesop": {"drop": r"Transcriber|hover"},
    "helen_keller": {"fix": [(r" \[omitted from etext\]", "")], "titles": {r"Supplementary Account of Helen Keller's Life and Education. Chapter I\.": "Supplementary Account. Chapter I."}},
    "candle": {"titles": {r"^Lecture II\. .*": "Lecture II. A Candle: Brightness of the Flame", r"^Lecture V\. .*": "Lecture V. Oxygen Present in the Air", r"^Lecture VI\. .*": "Lecture VI. Carbon or Charcoal"}, "fix": [(r"\[greek: ([^\]]*)\]", r"_\1_")]},
    "flatland": {"titles": {r"Section 16\. .*": "Section 16. How the Stranger vainly endeavoured to reveal the mysteries", r"Section 19\. .*": "Section 19. How I still desired more", r"Section 21\. .*": "Section 21. How I tried to teach my Grandson", r"Section 22\. .*": "Section 22. How I then tried other means"}},
    "pierre_curie": {"titles": {r"^Chapter III\. .*": "Chapter III. Life as the Director of Laboratory Work", r"^Chapter VI\. .*": "Chapter VI. The Struggle for Means to Work"}},
    "room_with_a_view": {"titles": {r"Chapter VI\. The Reverend.*": "Chapter VI. Drive Out in Carriages to See a View"}},
    "houdini": {"fix": [(r"^\[\d\] ", "*"), (r" ?\[\d\]", "*")]},
    "popular_delusions": {"fix": [(r"\[\d+\]\*", "*")]},
    "plague_year": {"fix": [(r" \[Footnotes? in the original\.?\]", "")]},
    "dance_of_death": {"fix": [(r"  +", " ")], "after": dance_titles},
}
for book, rules in MORE.items():
    kept = RECIPES.setdefault(book, {})
    for rule, value in rules.items():
        old = kept.get(rule)
        kept[rule] = f"{old}|{value}" if rule == "drop" and old else {**old, **value} if isinstance(old, dict) else old + value if isinstance(old, list) else value

