#!/usr/bin/env python3
"""Fetches the library's books of plates, all of them out of copyright.

  tools/library/plates.py            Every book whose pictures are missing.
  tools/library/plates.py ID ...     Only these, again.
  tools/library/plates.py --sheet ID A picture of all its plates, in /tmp.
  tools/library/plates.py --imports  How Godot reads them, after it met new ones: small files,
                                     sharp when read flat. Then let it import again.

Each plate is (where it is, its caption, quarter turns to the left). The place is
"ARCHIVE_ITEM/leaf12" or "/n12" for a page of a scan on archive.org, the number of a
print in the Metropolitan Museum's open collection, or an address.
"""

import io
import json
import re
import subprocess
import sys
import time
import urllib.parse
import urllib.request
from pathlib import Path

from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parents[2]
CATALOG = ROOT / "data/grand_library/catalog.json"
CACHE = Path.home() / ".cache/skyrise-tools/plates"
LONGEST = 1600
MOST = 150_000


def scan(item: str, pages: list) -> list:
    out = []
    for page in pages:
        leaf, caption, *turn = page
        out.append((f"{item}/{leaf if isinstance(leaf, str) else f'leaf{leaf}'}", caption, *turn))
    return out


def haeckel() -> list:
    out = []
    for item, plates in (("kunstformenderna01haec", HAECKEL_1), ("kunstformenderna02haec", HAECKEL_2)):
        out += [(number, f"{item}/leaf{leaf}", f"Plate {number}. {name}") for number, (leaf, name) in plates.items()]
    return [(place, caption) for _, place, caption in sorted(out)]


HAECKEL_1 = {
    1: (11, "Phaeodaria: radiolarians"),
    2: (17, "Thalamophora: foraminifera"),
    5: (29, "Calcispongiae: calcareous sponges"),
    8: (41, "Discomedusae: disc jellyfish"),
    9: (47, "Hexacoralla: six-rayed corals"),
    10: (51, "Ophiodea: brittle stars"),
    17: (85, "Siphonophorae: siphonophores"),
    20: (93, "Crinoidea: feather stars and sea lilies"),
    24: (113, "Desmidiea: desmids"),
    26: (121, "Trachomedusae: jellyfish"),
    28: (129, "Discomedusae: disc jellyfish"),
    30: (141, "Echinidea: sea urchins and sand dollars"),
    34: (167, "Melethallia: green algae"),
    36: (175, "Leptomedusae: jellyfish"),
    38: (183, "Peromedusae: jellyfish"),
    40: (193, "Asteridea: sea stars"),
    42: (209, "Ostraciontes: boxfish"),
    43: (213, "Nudibranchia: sea slugs"),
    44: (219, "Ammonitida: ammonites"),
    47: (233, "Aspidonia: trilobites and horseshoe crabs"),
}
HAECKEL_2 = {
    53: (189, "Prosobranchia: sea snails"),
    54: (193, "Gamochonia: octopus and squid"),
    58: (215, "Tineida: moths"),
    62: (241, "Nepenthaceae: pitcher plants"),
    65: (253, "Florideae: red algae"),
    66: (257, "Arachnida: spiders"),
    67: (261, "Chiroptera: bats"),
    68: (265, "Batrachia: frogs and toads"),
    70: (275, "Ophiodea: brittle stars"),
    72: (291, "Muscinae: mosses"),
    82: (13, "Hepaticae: liverworts"),
    84: (25, "Diatomea: diatoms"),
    85: (31, "Ascidiae: sea squirts"),
    86: (35, "Decapoda: crabs"),
    89: (49, "Chelonia: turtles"),
    92: (71, "Filicinae: tree ferns"),
    98: (101, "Discomedusae: disc jellyfish"),
    99: (105, "Trochilidae: hummingbirds"),
    100: (109, "Antilopina: antelopes"),
}


def audubon() -> list:
    out = []
    for volume, leaf, name, *turn in AUDUBON:
        out.append((f"birdsofamericafr0{volume}audu/n{leaf}", name, *turn))
    return out


# Turned plates stand on their side in the book.
AUDUBON = [
    (1, 78, "Golden Eagle"),
    (1, 99, "Common Osprey, or Fish Hawk"),
    (1, 119, "Swallow-tailed Hawk"),
    (1, 174, "Snowy Owl"),
    (1, 199, "Barn Owl"),
    (1, 244, "Whip-poor-will"),
    (1, 281, "Barn Swallow"),
    (2, 86, "Blackburnian Wood-Warbler"),
    (2, 259, "Crested Titmouse"),
    (2, 305, "Common Blue-bird"),
    (3, 158, "Painted Bunting"),
    (3, 162, "Indigo Bunting"),
    (3, 217, "American Goldfinch"),
    (3, 330, "Common Cardinal Grosbeak"),
    (3, 370, "Scarlet Tanager"),
    (4, 49, "Red-winged Starling"),
    (4, 55, "Baltimore Oriole, or Hang-nest"),
    (4, 110, "Raven"),
    (4, 137, "Common Magpie"),
    (4, 156, "Blue Jay"),
    (4, 299, "Belted Kingfisher"),
    (4, 310, "Ivory-billed Woodpecker"),
    (4, 324, "Pileated Woodpecker"),
    (4, 446, "Carolina Parrot, or Parrakeet"),
    (5, 39, "Passenger Pigeon"),
    (5, 60, "Wild Turkey"),
    (5, 81, "Common American Partridge", 3),
    (5, 103, "Ruffed Grouse", 3),
    (5, 258, "Whooping Crane"),
    (6, 23, "American Woodcock", 3),
    (6, 49, "Long-billed Curlew", 3),
    (6, 70, "Glossy Ibis", 1),
    (6, 102, "Roseate Spoonbill", 1),
    (6, 114, "Black-crowned Night Heron, or Qua Bird", 1),
    (6, 225, "American Flamingo"),
    (6, 236, "Canada Goose"),
    (6, 288, "Trumpeter Swan", 1),
    (7, 18, "Frigate Pelican, or Man-of-war Bird"),
    (7, 328, "Tufted Puffin", 1),
    (7, 345, "Great Auk", 3),
]

MERIAN = [(12 + (number - 1) * 3, f"Plate {number}. {name}") for number, name in {
    1: "Pineapple, with cockroaches",
    2: "Ripe pineapple, with butterflies",
    4: "Cassava, with a moth and a lizard",
    5: "Cassava root, with a sphinx moth, caterpillars and a tree boa",
    7: "American cherry, with blue morphos",
    8: "Frangipani, with a butterfly",
    9: "Pomegranate, with blue morphos",
    10: "Cotton, with a moth",
    11: "Coral tree, with silk moths",
    12: "Banana flower and fruit, with a moth",
    15: "Watermelon, with a moth",
    16: "Cashew, with a butterfly",
    17: "Lime, with swallowtails",
    18: "Guava, with spiders, ants and a hummingbird",
    19: "Guava, with a moth and caterpillars",
    21: "Passionflower, with true bugs",
    22: "Red lily, with a moth",
    23: "Banana, with an owl butterfly and a lizard",
    25: "Vanilla, with butterflies",
    26: "Cacao, with a moth",
    28: "Citron, with a harlequin beetle",
    29: "Pomelo, with butterflies",
    31: "Changing rose, with swallowtails",
    34: "Grapes, with a sphinx moth",
    40: "Papaya, with moths",
    45: "Peacock flower, with a sphinx moth",
    46: "Jasmine, with a garden boa",
    49: "Pomegranate flowers, with lantern flies and a cicada",
    52: "Orange, with a silk moth",
    53: "Medlar, with a blue morpho",
    55: "Peppers, with a sphinx moth",
    56: "Water hyacinth, with frogs and a giant water bug",
    59: "Surinam toad carrying her young",
    60: "Owl butterfly, with a wasp",
}.items()]

HOOKE = {
    1: "The microscope, and other instruments", 2: "The point of a needle, and the edge of a razor",
    3: "Fine lawn, and tabby", 4: "Watered silk, and glass drops", 5: "Sparks struck from a flint, sand, and hairs",
    6: "Colors in thin plates", 7: "Gravel, and diamonds in flints", 8: "Frozen figures",
    9: "Kettering stone, sponge, and seaweed", 10: "Petrified wood", 11: "Cork, and the sensitive plant",
    12: "Blue mold, and a plant on rose leaves", 13: "Moss", 14: "Seaweed, and the surfaces of leaves",
    15: "The stinging points of a nettle, and the beard of a wild oat", 16: "Cowage, and the sting of a bee",
    17: "The seeds of Venus's looking glass", 18: "The seeds of thyme", 19: "The seeds of poppy",
    20: "The seeds of purslane", 21: "The scales of a sole", 22: "Feathers, and a peacock's feather",
    23: "The feet and wings of flies", 24: "The eyes and head of a gray drone fly",
    25: "The teeth of a snail, a silkworm's egg, and the eels in vinegar", 26: "A blue fly",
    27: "The water insect, or gnat", 28: "The tufted gnat", 29: "The great-bellied gnat",
    30: "A white feather-winged moth", 31: "The shepherd spider", 32: "An ant",
    33: "The wandering mite, a crab-like insect, and the bookworm", 34: "A flea", 35: "A louse",
    36: "Mites that live on vines", 37: "Light bent by the air", 38: "Stars, and a valley in the moon",
}

JONES = [
    (50, "Egyptian, No. 1"), (54, "Egyptian, No. 2"), (58, "Egyptian, No. 3"), (66, "Egyptian, No. 4"),
    (78, "Egyptian, No. 7"), (90, "Nineveh and Persia, No. 1"), (94, "Nineveh and Persia, No. 2"),
    (114, "Greek, No. 2"), (126, "Greek, No. 5"), (130, "Greek, No. 6"), (138, "Greek, No. 8"),
    (150, "Pompeian, No. 2"), (154, "Pompeian, No. 3"), (182, "Byzantine, No. 2"), (212, "Arabian, No. 4"),
    (224, "Turkish, No. 1"), (228, "Turkish, No. 2"), (244, "Moresque, No. 1"), (258, "Moresque, No. 4*"),
    (276, "Persian, No. 1"), (284, "Persian, No. 3"), (292, "Persian, No. 4*"), (320, "Indian, No. 5"),
    (348, "Hindoo, No. 2"), (364, "Chinese, No. 2"), (368, "Chinese, No. 3"), (372, "Chinese, No. 4"),
    (426, "Stained Glass"), (430, "Middle Ages, No. 5"), (434, "Illuminated MSS., No. 1"),
    (438, "Illuminated MSS., No. 2"), (442, "Illuminated MSS., No. 3"), (484, "Renaissance, No. 5"),
    (488, "Renaissance, No. 6"), (518, "Elizabethan, No. 3"), (540, "Italian, No. 1"),
    (548, "Italian, No. 2"), (556, "Italian, No. 4"), (598, "Leaves and Flowers from Nature, No. 8"),
]

ATLAS = [
    (17, "The Assyrian Empire and the Region about the Eastern Mediterranean, 750-625 B.C."),
    (20, "The Orient, 600-500 B.C. The Beginnings of Historic Greece, 700-600 B.C."),
    (21, "Vicinity of Troy. The Shores of the Propontis. Olympia"),
    (24, "Greek and Phoenician Settlements in the Mediterranean Basin, about 550 B.C."),
    (31, "Plans of Rome and Athens"), (32, "Republican Forum. Imperial Forums"),
    (43, "Territorial Expansion of Rome"), (45, "Germanic Migrations and Conquests, 150-1066"),
    (48, "The Roman and Hunnic Empires about 450"), (53, "The Califate in 750. Growth of Frankish Power, 481-814"),
    (59, "Europe and the Byzantine Empire about 1000"), (64, "Italy about 1050. Dominions of Cnut, 1014-1035"),
    (68, "Asia Minor and the States of the Crusaders in Syria, about 1140"),
    (71, "Europe and the Mediterranean Lands about 1190"), (77, "Europe in 1360"),
    (92, "The Mongol Dominions, 1300-1405"), (93, "The Ottoman Empire, 1451-1481. Constantinople"),
    (96, "Plan of Rome in the Middle Ages"), (99, "Mediaeval Commerce (Europe)"),
    (101, "Ground Plan of a Monastery (St. Gall, Switzerland)"), (103, "Mediaeval Commerce (Asia)"),
    (111, "Europe about 1560"), (120, "The Spread of Colonization, 1600-1700"), (123, "Europe about 1740"),
    (131, "The Growth of Russia in Europe, 1300-1796"), (141, "Plans of Versailles and Paris in 1789"),
    (147, "Central Europe in 1812"), (154, "Industrial England since 1750"),
    (159, "Europe at the Present Time"), (164, "Australia and New Zealand since 1788"),
    (175, "European Exploration and Settlement in the United States, 1513-1776"),
    (176, "Reference Map of the Middle Colonies, 1607-1760"), (179, "Campaigns of the American Revolution, 1775-1781"),
    (183, "Territorial Expansion of the United States since 1803"), (195, "Westward Development of the United States"),
    (199, "South America"), (200, "The Panama Canal"),
]

BYRNE = [
    (23, "Book I. Definitions 10 to 16"),
    (35, "Book I, Proposition 1. To make an equilateral triangle on a given line"),
    (36, "Book I, Proposition 2. From a given point, to draw a line equal to a given line"),
    (37, "Book I, Proposition 3. From the greater of two lines, to cut off a part equal to the less"),
    (38, "Book I, Proposition 4. Triangles with two sides and the angle between them equal"),
    (39, "Book I, Proposition 5. The angles at the base of an isosceles triangle are equal"),
    (40, "Book I, Proposition 6. If two angles are equal, so are the sides opposite"),
    (41, "Book I, Proposition 7. Two such triangles cannot stand on the same base"),
    (42, "Book I, Proposition 8. Triangles whose three sides are equal"),
    (43, "Book I, Proposition 9. To halve an angle"),
    (44, "Book I, Proposition 10. To halve a line"),
    (45, "Book I, Proposition 11. To raise a perpendicular from a point in a line"),
    (46, "Book I, Proposition 12. To drop a perpendicular from a point outside a line"),
    (47, "Book I, Proposition 13. One line standing on another makes two right angles"),
    (48, "Book I, Proposition 14. When two lines make one straight line"),
    (49, "Book I, Proposition 15. Where two lines cross, the opposite angles are equal"),
    (50, "Book I, Proposition 16. The outer angle of a triangle is greater than either inner one opposite"),
    (51, "Book I, Proposition 17. Any two angles of a triangle are less than two right angles"),
    (52, "Book I, Proposition 18. The greater side faces the greater angle"),
    (53, "Book I, Proposition 19. The greater angle faces the greater side"),
    (54, "Book I, Proposition 20. Any two sides of a triangle are longer than the third"),
    (55, "Book I, Proposition 21. A triangle inside a triangle"),
    (56, "Book I, Proposition 22. To make a triangle of three given lines"),
    (57, "Book I, Proposition 23. To copy an angle"),
    (70, "Book I, Proposition 35. Parallelograms on the same base, between the same parallels"),
    (82, "Book I, Proposition 47. The squares on the sides of a right triangle"),
    (94, "Book II, Proposition 6. A line halved, and made longer"),
    (106, "Book III. Definitions 5 to 9"),
    (130, "Book III, Proposition 16. The line that touches a circle"),
    (142, "Book III, Proposition 25. To complete a circle from a piece of it"),
    (154, "Book III, Proposition 35. Two lines that cross inside a circle"),
    (166, "Book IV, Proposition 7. To draw a square around a circle"),
    (178, "Book IV, Proposition 16. A figure of fifteen sides in a circle"),
    (250, "Book VI, Proposition 3. A line that halves an angle of a triangle"),
]

COLLINS = [
    (7, "Washington Square", 3), (8, "Hotel Brevoort. Washington Arch. 1 Fifth Avenue, William Butler Duncan"),
    (11, "The Old First Presbyterian Church. 40, William B. Boulton. 42, William Brockie"),
    (12, "The Farragut statue, Madison Square Park. Cafe Martin"),
    (13, "Hotel Victoria. Hoffman House. Calumet Club"),
    (14, "Church of the Transfiguration. Holland House. Marble Collegiate Church"),
    (15, "Knickerbocker Club. Mrs. M. H. Dehon. Mrs. Louis T. Hoyt. Knickerbocker Trust"),
    (16, "33rd to 34th Streets. The Waldorf-Astoria Hotel"),
    (17, "Union League Club, 39th Street. Tiffany & Co., 37th Street"),
    (18, "The Gorham Building. Dr. Isaac L. Kipp. Hotel Renaissance. Brick Presbyterian Church"),
    (19, "Sherry's. Delmonico's. Temple Emanu-El. The Night and Day Bank"),
    (21, "48th Street. Mrs. Harriet Goelet. The Collegiate Church of St. Nicholas. Carlton House. Mrs. Roswell P. Flower"),
    (23, "50th to 51st Streets. St. Patrick's Cathedral"),
    (24, "The Vanderbilt twin houses. William K. Vanderbilt, 52nd Street"),
    (25, "Around 52nd and 53rd Streets"),
    (26, "Dr. Seward Webb. Hamilton McK. Twombly. Criterion Club. Levi P. Morton"),
    (27, "University Club. St. Thomas' Church. John D. Rockefeller, Jr. John D. Rockefeller, Sr."),
    (28, "55th Street. The Gotham Hotel and the Hotel St. Regis"),
    (29, "56th Street. Former residence of Edwin Gould, and its neighbors"),
    (30, "57th Street. Mrs. C. P. Huntington. Former home of Harry Payne Whitney"),
    (31, "57th to 58th Streets. Mrs. Cornelius Vanderbilt", 3),
    (32, "Mrs. Herman Oelrichs. Hotel Netherlands. Hotel Savoy"),
    (33, "The Plaza Hotel. Metropolitan Club"),
    (34, "Van Norden Trust Co. Mrs. J. A. Bostwick. Albert C. Bostwick"),
    (38, "65th Street. John Jacob Astor, and his neighbors"),
    (39, "66th Street. Mrs. H. O. Havemeyer. Grant B. Schley. Mrs. Benjamin Thaw"),
    (40, "Thomas F. Ryan. George J. Gould. Stranger's Gate, Central Park"),
    (43, "70th to 71st Streets. The Lenox Library. The Hunt Memorial"),
    (46, "76th Street. Temple Beth-El, and its neighbors"),
    (47, "77th Street. Ex-Senator William A. Clark, of Montana", 3),
    (49, "80th Street. Frank W. Woolworth, and his neighbors"),
    (50, "82nd Street. James B. Duke. 83rd Street. William Salomon"),
    (52, "87th Street. Henry Phipps, and his neighbors"),
]

KING = [
    (28, "Manhattan, from the harbor", 3), (29, "East River and Brooklyn. North, or Hudson, River", 3),
    (21, "Staten Island. Governor's Island. Ellis Island. Blackwell's Island"),
    (25, "The steamship piers"), (26, "Blackwell's Island Bridge, being built. Williamsburg Bridge. Brooklyn Bridge"),
    (27, "Manhattan Bridge, as it will look from Brooklyn. Harlem River"),
    (31, "The Narrows. Washington Building and Bowling Green Offices. Battery Park"),
    (32, "The Produce Exchange. The financial district, seen from a roof"),
    (43, "New York Clearing House. National City Bank, Wall Street"),
    (46, "Monuments: Grant's Tomb, the Soldiers' and Sailors' Arch, Washington and Lincoln"),
    (47, "Statue of Liberty. American Surety Company. New York Harbor"),
    (55, "The Federal Building. City Hall Park"), (59, "Broadway and City Hall Park, looking north"),
    (64, "Printing House Square. Subway and elevated. Chinatown. The Bowery", 3),
    (65, "Street scenes"), (73, "Union Square"), (79, "Greeley Square. Herald Square"),
    (82, "The Pennsylvania Railroad's new terminal. The subway"), (83, "New York Central terminal"),
    (86, "The Plaza. The Windsor Arcade"), (87, "The Sherman statue. The St. Regis"),
    (93, "College of the City of New York. New York University"),
    (94, "Metropolitan Museum of Art. Brooklyn Institute. Lenox Library. Normal College"),
    (95, "New York Public Library. American Museum of Natural History"),
    (100, "Churches, with the Cathedral of St. John the Divine as planned"),
    (107, "Fifth Avenue. Washington Arch. Riverside Drive. The subway viaduct"),
    (108, "Race tracks. The Speedway. Washington Heights viaduct. The Hudson from Riverside Park"),
    (109, "Cathedral Heights. Morningside Park. The elevated at 110th Street. Harlem River"),
    (110, "Central Park: terrace, lake, reservoirs, bridge, music pavilion and bridle path"),
    (111, "Central Park: the Mall, the menagerie, the Arsenal and the Dell"),
    (113, "Parks of the Bronx"), (114, "Prospect Park. New York Zoological Park. Botanical Garden"),
]

# By the page before each, where its name is printed.
ALPHABETS = {
    5: "8th century. Vatican",
    7: "8th century. British Museum", 9: "8th and 9th centuries. Anglo-Saxon", 11: "9th century. From an Anglo-Saxon manuscript, Battel Abbey",
    13: "From a manuscript, Library of Minerva, Rome", 15: "10th century. British Museum", 17: "11th century, and numerals",
    19: "12th century. From the Mazarin Bible", 21: "12th century. British Museum",
    25: "12th century. Bodleian Library", 27: "13th century. Henry the Third. Westminster Abbey", 29: "13th century. From a Latin manuscript",
    31: "13th century. Manuscript", 33: "14th century. About 1340", 35: "14th century. British Museum", 37: "14th century. Illuminated manuscript",
    39: "14th century. Richard the Second. Westminster Abbey", 43: "14th century. British Museum", 45: "14th century. From a manuscript, Munich",
    49: "1475. British Museum", 51: "1480. British Museum", 53: "1490. British Museum", 55: "Henry the Seventh. Westminster Abbey",
    57: "15th and 16th centuries. German", 61: "15th and 16th centuries. Ornamental riband", 63: "16th century. Henry the Eighth",
    65: "16th century. From an Italian manuscript", 67: "16th century. Albert Dürer's prayer book. Large", 69: "16th century. Albert Dürer's prayer book",
    71: "16th century. Vatican", 73: "16th century. Gothic", 77: "16th century. Gothic", 81: "17th century", 83: "17th century. Church text",
    85: "German arabesque", 89: "Metal ornamental", 91: "Initials", 95: "15th century", 101: "Numerals", 109: "Monograms, crosses and so on",
}

MET = [
    ("384881", "A South West View of the City of New York, in North America, 1768"),
    ("386248", "A Plan of the City of New York, surveyed by James Lyne, 1728. Copy of 1834"),
    ("13018", "View of the Battery, New York, about 1800"), ("355544", "View of New York, 1801"),
    ("12736", "New York City and Harbor from Weehawken, about 1811"),
    ("380748", "The City of New York: Longworth's Explanatory Map and Plan, 1817"),
    ("10141", "View of South Street, from Maiden Lane, about 1827"), ("13019", "View of New York from Weehawken, about 1840"),
    ("339874", "Panoramic View of New York, Taken from the North River, 1844"),
    ("367528", "Panoramic View of New York, Taken from the East River, 1844"),
    ("371042", "Bird's Eye View of Trinity Church, New York, 1847"), ("344030", "View of New York from Brooklyn Heights, 1849"),
    ("13017", "View of New York from New Jersey, about 1850"), ("339881", "An Interior View of the New York Crystal Palace, 1853"),
    ("339887", "The Empire City: Birdseye View of New York and Environs, 1855"),
    ("381068", "Broadway, from Warren to Reade Street, about 1855"),
    ("366863", "Broadway, West Side, from Fulton Street to Courtland Street, 1856"),
    ("381177", "Broadway, from Canal to Grand Street, West Side, 1856"),
    ("10353", "Wall Street, Half Past Two, October 13, 1857"),
    ("390117", "Skating on the Ladies' Skating Pond in Central Park, 1860"), ("349271", "Skating in Central Park, New York, 1861"),
    ("341751", "Bird's-Eye View of the Great New York and Brooklyn Bridge, and Fireworks on Opening Night, 1883"),
    ("270042", "Winter, Fifth Avenue, 1893"),
]

PINK = ("371042", "381068", "366863", "381177", "390117") # Photographed through a colored film.

ARCHIVE = "https://archive.org/details/"
# Each book: its plates, and the facts of the copy that go in the catalog.
BOOKS = {
    "birds_eye_new_york": ([(number, caption) for number, caption in MET], {
        "title": "Views of New York: A Portfolio", "author": "Various hands", "year": 1893, "subjects": ["New York", "Maps"],
        "note": "New York, drawn again and again by people who were sure it was finished.",
        "source": "https://www.metmuseum.org/art/collection"}),
    "fifth_avenue": (scan("collinsbothsides00newy", COLLINS), {
        "title": "Both Sides of Fifth Avenue", "author": "Collins, J. F. L.", "year": 1910,
        "note": "The avenue, house after house, with the owners' names. We are not in it. We had not been built.",
        "source": ARCHIVE + "collinsbothsides00newy"}),
    "old_manhattan": (scan("kingsviewsnewyor00king", KING), {
        "title": "King's Views of New York", "author": "King, Moses", "year": 1906,
        "note": "Photographs, mostly, and a few buildings drawn before they were finished. The captions are proud.",
        "source": ARCHIVE + "kingsviewsnewyor00king"}),
    "historical_atlas": (scan("historicalatlas00shep_0", ATLAS), {"source": ARCHIVE + "historicalatlas00shep_0"}),
    "birds_of_america": (audubon(), {"year": 1840, "source": ARCHIVE + "birdsofamericafr01audu"}),
    "euclid": (scan("firstsixbooksofe00eucl", BYRNE), {"source": ARCHIVE + "firstsixbooksofe00eucl"}),
    "ornamental_alphabets": ([(f"https://www.gutenberg.org/files/23450/23450-h/images/illo{number + 2:03}.jpg", caption)
        for number, caption in ALPHABETS.items()], {}),
    "art_forms_in_nature": (haeckel(), {"source": ARCHIVE + "kunstformenderna01haec"}),
    "micrographia": ([(f"https://www.gutenberg.org/files/15491/15491-h/images/scheme-{number:02}.png", f"Scheme {number}. {caption}")
        for number, caption in HOOKE.items()], {"source": "https://www.gutenberg.org/ebooks/15491"}),
    "grammar_of_ornament": (scan("gri_33125008700086", JONES), {"source": ARCHIVE + "gri_33125008700086"}),
    "insects_of_surinam": (scan("Metamorphosisin00Meri", MERIAN), {"source": ARCHIVE + "Metamorphosisin00Meri"}),
}


def get(url: str, kept: str) -> bytes:
    path = CACHE / "original" / kept
    if path.exists():
        return path.read_bytes()
    for turn in range(5):
        time.sleep(0.7)
        try:
            request = urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"})
            data = urllib.request.urlopen(request, timeout=120).read()
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
            return data
        except OSError as error:
            print(f"  {url}: {error}", file=sys.stderr)
            time.sleep(10 * (turn + 1))
    raise SystemExit(f"{url} can't be fetched.")


def original(place: str) -> bytes:
    if place.startswith("https://"):
        return get(place, "_".join(place.split("/")[-4:]))
    if place.isdigit():
        found = json.loads(get(f"https://archive.org/advancedsearch.php?q=identifier:(mma_*_{place})&fl[]=identifier&output=json", f"met_{place}.json"))
        item = found["response"]["docs"][0]["identifier"]
        return get(f"https://archive.org/download/{item}/{place}.jpg", f"met_{place}.jpg")
    item, page = place.split("/")
    return get(f"https://archive.org/download/{item}/page/{page}_w{LONGEST}.jpg", f"{item}_{page}.jpg")


def trimmed(picture: Image.Image) -> Image.Image:
    """Without the black cloth that some scans lie on."""
    light = picture.convert("L").point(lambda v: 255 if v > 90 else 0).resize((200, 200), Image.Resampling.BOX)
    columns = [sum(light.crop((x, 0, x + 1, 200)).tobytes()) / 200 for x in range(200)]
    rows = [sum(light.crop((0, y, 200, y + 1)).tobytes()) / 200 for y in range(200)]
    def ends(values: list) -> tuple:
        good = [i for i, v in enumerate(values) if v > 110]
        return (good[0], good[-1] + 1) if good else (0, 200)
    left, right = ends(columns)
    top, bottom = ends(rows)
    wide, high = picture.size
    return picture.crop((left * wide // 200 + (6 if left else 0), top * high // 200 + (6 if top else 0),
        right * wide // 200 - (6 if right < 200 else 0), bottom * high // 200 - (6 if bottom < 200 else 0)))


def write(name: str) -> None:
    plates, facts = BOOKS[name]
    folder = ROOT / "art/grand_library/plates" / name
    folder.mkdir(parents=True, exist_ok=True)
    listed = []
    for at, (place, caption, *turn) in enumerate(plates, 1):
        picture = Image.open(io.BytesIO(original(place)))
        picture = picture.convert("RGBA" if "A" in picture.mode or "transparency" in picture.info else "RGB")
        if picture.mode == "RGBA":
            picture = Image.alpha_composite(Image.new("RGBA", picture.size, "white"), picture).convert("RGB")
        if name in ("grammar_of_ornament", "historical_atlas"):
            picture = trimmed(picture)
        if name in ("historical_atlas", "old_manhattan"):
            picture = ImageOps.autocontrast(picture, cutoff=0.5, preserve_tone=True)
        if place in PINK:
            picture = ImageOps.autocontrast(picture.convert("L"), cutoff=0.5).convert("RGB")
        if turn:
            picture = picture.rotate(90 * turn[0], expand=True)
        for longest, quality in ((1600, 82), (1600, 72), (1500, 65), (1400, 60), (1250, 55), (1100, 50)):
            small = picture.copy()
            small.thumbnail((longest, longest), Image.Resampling.LANCZOS)
            out = io.BytesIO()
            small.save(out, "WEBP", quality=quality, method=6)
            if out.tell() <= MOST:
                break
        file = f"plate_{at:02}.webp"
        (folder / file).write_bytes(out.getvalue())
        listed.append({"file": file, "caption": caption})
    for path in folder.glob("*.webp"):
        if path.name not in {plate["file"] for plate in listed}:
            path.unlink()
    catalog = json.loads(CATALOG.read_text())
    for entry in catalog["books"]:
        if entry["id"] == name:
            entry.update(facts)
            entry["plates"] = listed
    CATALOG.write_text('{\n  "books": [\n' + ",\n".join("    " + json.dumps(e, ensure_ascii=False) for e in catalog["books"]) + "\n  ]\n}\n")
    size = sum(path.stat().st_size for path in folder.glob("*.webp"))
    print(f"{name}: {len(listed)} plates, {size // 1024} KB", flush=True)


def sheet(name: str) -> None:
    files = sorted((ROOT / "art/grand_library/plates" / name).glob("*.webp"))
    out = f"/tmp/plates_{name}.webp"
    subprocess.run(["montage", "-label", "%t", *map(str, files), "-geometry", "190x250+3+3", "-tile", "9x", out], check=True)
    print(out)


def imports() -> None:
    settings = {"compress/mode": "1", "compress/lossy_quality": "0.9", "mipmaps/generate": "true", "detect_3d/compress_to": "0"}
    for path in (ROOT / "art/grand_library/plates").glob("*/*.import"):
        if not path.with_suffix("").exists():
            path.unlink()
            continue
        old = path.read_text()
        new = re.sub(r"^([\w/]+)=.*$", lambda m: f"{m[1]}={settings[m[1]]}" if m[1] in settings else m[0], old, flags=re.M)
        if new != old:
            path.write_text(new)


if __name__ == "__main__":
    asked = [word for word in sys.argv[1:] if not word.startswith("--")]
    if "--imports" in sys.argv:
        imports()
    elif "--sheet" in sys.argv:
        for each in asked:
            sheet(each)
    else:
        for each in asked or [b for b in BOOKS if not (ROOT / "art/grand_library/plates" / b / "plate_01.webp").exists()]:
            write(each)
