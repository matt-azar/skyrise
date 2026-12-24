"""How tools/library/books.py cuts each book into chapters. Read `Book.split` there for the words used.

at: which headings begin a chapter ("h2" unless it says otherwise). only: and only those that match.
as_head: paragraphs that are headings, with a level. letters: headings may be single letters.
part: headings that name a part, which goes before the titles of its chapters. part_text: a part has words of its own.
skip: chapters to leave out, besides contents, indexes and the like. drop: paragraphs and headings to leave out.
begin, stop: words to begin and stop at. open: the title of a chapter that begins before any heading.
heads: replacements in headings. names: better titles. number: the word before a bare numeral. volumes: more than one Gutenberg book.
pictures: keep the pictures. alts: and their descriptions. not_pictures: names of files to leave out.
gone, keep: classes to leave out or in. fix: replacements. before, after: functions that change blocks or chapters.
front: lines of the title page after the author's name.
"""

import re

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


RECIPES.update({
    # A. Novels
    "pride_and_prejudice": {"heads": [(r"^.*(?=CHAPTER [IVXL]+)", ""), (r"^Chapter I\.\]", "CHAPTER I.")], "begin": r"Chapter I\.", "stop": r"^CHISWICK PRESS"},
    "my_antonia": {"part": r"^BOOK [IV]+", "number": "Chapter"},
    "maggie": {"at": "h3"},
    "tale_of_two_cities": {"part": r"^Book the"},
    "white_nights": {"drop": r"^AND OTHER STORIES|Prohartchin\t|^CONTENTS", "stop": r"^The list of novels", "as_head": [(r"^(WHITE NIGHTS|NOTES FROM UNDERGROUND\*?|A FAINT HEART|A CHRISTMAS TREE AND A WEDDING|POLZUNKOV|A LITTLE HERO|MR\. PROHARTCHIN)$", 2)], "front": ["Translated by Constance Garnett"]},
    "great_gatsby": {"number": "Chapter"},
    "room_with_a_view": {"part": r"^PART "},
    "bartleby": {"open": "Bartleby, the Scrivener", "front": ["A Story of Wall Street"]},
    "mrs_dalloway": {"open": "Mrs. Dalloway"},
    "age_of_innocence": {"skip": "A Note on the Text", "at": "h3", "part": r"^Book I", "number": "Chapter"},
    "ethan_frome": {"number": "Chapter", "begin": r"^I had the story", "open": "Ethan Frome"},
    # B. Poems, plays and essays
    "meditations": {"at": "h2 h3", "number": "Book", "begin": "^BIOGRAPHICAL SKETCH$", "stop": "^INDEX", "front": ["Translated by George Long"]},
    "dracula": {"stop": r"^THE END|^There’s More to Follow", "names": {"Dr. Seward’s Phonograph Diary, Spoken by van Helsing": "Chapter XXIV. Dr. Seward’s Phonograph Diary, Spoken by Van Helsing"}},
    "songs_of_innocence": {"part": r"^SONGS OF"},
    "rur": {"stop": r"PROPERTY LIST", "at": "h2", "names": {"R. U. R. Story of the Play": "The Story of the Play", "R. U. R. (Rossum’s Universal Robots)": "The Cast", "Description of Characters": "The Characters"}, "fix": [(r"^([A-Z][A-Za-z. ]{2,18}): ", lambda m: m.group(1).upper() + ": ")], "front": ["Translated by Paul Selver", "Adapted by Nigel Playfair"]},
    "dickinson": {"plain": True, "letters": True, "after": dickinson_series, "drop": r"^Edited by|^MABEL LOOMIS TODD|^(FIRST|SECOND|THIRD) SERIES", "at": "h2", "as_head": [(r"^(PREFACE\.?|[IV]+\. (LIFE|LOVE|NATURE|TIME AND ETERNITY)\.?)$", 2), (r"^Poems$|^by Emily Dickinson$", 1), (r"^(FIRST|SECOND|THIRD) SERIES$", 1), (r"^[IVXLC]+\.$|^[^a-z]{3,60}$", 4)]},
    "mountain_interval": {"lines": r"\bcg\b", "stop": r"HENRY HOLT"},
    "the_elevator": {"number": "Part"},
    "weary_blues": {"at": "h2 h3", "part_text": True, "begin": r"^INTRODUCING LANG", "names": {"I": "Introducing Langston Hughes to the Reader, I", "II": "Introducing Langston Hughes to the Reader, II", "Poème D’automne": "Poème d’Automne"}, "part": r"^(DREAM VARIATIONS|THE NEGRO SPEAKS OF RIVERS|BLACK PIERROT|WATER-FRONT STREETS|SHADOWS IN THE SUN|OUR LAND)$"},
    "raven": {"pictures": True, "at": "h2", "skip": r"THE POEM", "front": ["With pictures by Gustave Doré"]},
    "sonnets": {"number": "Sonnet"},
    "hamlet": {"play": 72, "at": "h3", "part": r"^ACT "},
    "midsummer": {"play": 72, "at": "h3", "part": r"^ACT "},
    "walden": {},
    "leaves_of_grass": {"only": r"^BOOK ", "before": leaves_titles, "heads": [(r"^BOOKXXXV", "BOOK XXXV")]},
    "importance_of_being_earnest": {"play": 1, "heads": [(r"^SCENE$", "")]},
    "salome": {"at": "h3", "pictures": True, "front": ["Translated by Alfred Douglas", "Pictured by Aubrey Beardsley"]},
    # C. Ghosts, marvels and detection
    "flatland": {"at": "h3", "pictures": True, "part": r"^PART I"},
    "king_in_yellow": {"names": {"The Demoiselle D’ys": "The Demoiselle D’Ys"}},
    "christmas_carol": {"at": "h2 h3", "pictures": True, "alts": True, "begin": "^PREFACE", "drop": r"^(Marley’s Ghost|Mr\. Fezziwig’s Ball|Scrooge’s third Visitor|The Last of the Spirits)$", "front": ["In Prose", "Being a Ghost Story of Christmas", "With pictures by John Leech"]},
    "sherlock_holmes": {"pictures": True, "heads": [(r"^ADVENTURES OF SHERLOCK HOLMES\s+", "")], "begin": r"^Adventure I\n", "front": ["With pictures from the first edition"]},
    "machine_stops": {"at": "h3"},
    "yellow_wallpaper": {"open": "The Yellow Wallpaper"},
    "roger_ackroyd": {"pictures": True, "stop": r"GROSSET"},
    "waste_land": {"drop": r"— Editor$", "names": {}},
    "sleepy_hollow": {"open": "The Legend of Sleepy Hollow"},
    "turn_of_the_screw": {"number": "Chapter"},
    "runaway_skyscraper": {"at": "h3", "number": "Chapter"},
    "poe_tales": {},
    # D. History, travel and lives
    "hull_house": {"at": "h1 h2 h3"},
    "loss_of_the_titanic": {"at": "h3"},
    "pierre_curie": {"at": "h4", "pictures": True},
    "plague_year": {"open": "A Journal of the Plague Year"},
    "opium_eater": {},
    "benjamin_franklin": {"at": "h3 h4", "pictures": True},
    "houdini": {"at": "h3"},
    "helen_keller": {"at": "h2 h3"},
    "popular_delusions": {},
    "first_summer_sierra": {"pictures": True},
    "south": {"pictures": True},
    "sailing_alone": {"at": "h3", "pictures": True},
    "travels_with_a_donkey": {"at": "h3", "part": r"^(VELAY|UPPER G|OUR LADY OF|THE COUNTRY OF THE)", },
    # E. Science, useful arts and reference
    "how_to_live": {"at": "h3"},
    "devils_dictionary": {"letters": True},
    "patience": {"pictures": True, "at": "h2"},
    "bookbinding": {"pictures": True},
    "canterbury_puzzles": {"pictures": True},
    "candle": {"at": "h2 h4", "pictures": True},
    "boston_cook_book": {},
    "vocabulum": {"letters": True, "at": "h2 h3"},
    "etiquette": {"pictures": True},
    "pleasures_of_the_telescope": {"pictures": True},
    "elements_of_style": {},
    "knots": {"pictures": True},
    "early_airplane": {"pictures": True},
    # F. Children's books
    "stories_from_andersen": {"pictures": True, "front": ["With pictures by Edmund Dulac"]},
    "wizard_of_oz": {"pictures": True, "front": ["With pictures by W. W. Denslow"]},
    "velveteen_rabbit": {"pictures": True, "open": "The Velveteen Rabbit", "front": ["With pictures by William Nicholson"]},
    "hand_shadows": {"pictures": True, "open": "Hand Shadows"},
    "house_that_jack_built": {"pictures": True, "open": "The House That Jack Built"},
    "babys_own_aesop": {"pictures": True, "open": "The Baby’s Own Aesop"},
    "wind_in_the_willows": {"pictures": True, "front": ["With pictures by Paul Bransom"]},
    "under_the_window": {"pictures": True, "open": "Under the Window"},
    "grimm": {"pictures": True, "front": ["Translated by Lucy Crane", "With pictures by Walter Crane"]},
    "just_so": {"pictures": True, "skip": r"HOW THE LEOPARD GOT HIS SPOTS"},
    "nonsense": {"pictures": True, "at": "h2 h3"},
    "winnie_the_pooh": {"pictures": True, "front": ["With decorations by Ernest H. Shepard"]},
    "peter_rabbit": {"pictures": True, "open": "The Tale of Peter Rabbit"},
    "squirrel_nutkin": {"pictures": True, "open": "The Tale of Squirrel Nutkin"},
    "tailor_of_gloucester": {"pictures": True, "open": "The Tailor of Gloucester"},
    "treasure_island": {"pictures": True, "part": r"^PART ", "front": ["With pictures by Milo Winter"]},
    # G. Atlases and the city
    "ten_days_mad_house": {"pictures": True},
    "nooks_and_corners": {"pictures": True, "at": "h2"},
    "new_york_subway": {"pictures": True},
    "brooklyn_bridge": {"at": "h1 h2"},
    "making_of_an_american": {"at": "h2 h3"},
    "old_new_york": {"volumes": [(61297, "False Dawn"), (61290, "The Old Maid"), (61298, "The Spark"), (61321, "New Year’s Day")], "at": "h2 h3"},
    # H. Plate books and curiosities
    "marriage_of_heaven_and_hell": {},
    "urn_burial": {"at": "h2 h3"},
    "culpeper": {},
    "dance_of_death": {"pictures": True},
})
