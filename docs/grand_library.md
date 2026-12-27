# The Lanthorn Library

Levels 28 and 29, floor id `grand_library`: a great public library of 1911 with two stories of real books. Every book with a name on its spine can be taken down and read from the first page to the last. Rolling ladders reach the high shelves, and there is a way through the walls.

Files, props and scripts use the short name `lib`: kinds are `lib_<area>_*`, scripts `game/props/lib/<area>_*.gd` with classes `Lib<Area>...`.

## Look

A Beaux-Arts reading room at blue hour. **Cream limestone, honey oak, verdigris iron, worn brass, and lapis blue.** Lapis is the accent: the glass of every reading lamp, the leather on desks and chairs, the carpet, the ribbon in every book. Lamplight is warm and low and falls on tables, and the ceiling goes up into dusk.

- Take materials, paint and light colors from `tools/floors/lib_kit.py`. Textured ones are fixed to the world, so anything that moves uses the same name with `_loose`.
- Fonts: `serif`, `serif_bold`, `serif_italic` for print and carved words, `hand` for ink, `typed` for catalog cards and slips. Look in `art/fonts/` first.
- Not walnut and green velvet (the penthouse), oxblood (the theater) or tarred timber (the Pequod's library).
- Light in the floor's data (`lights`) is baked and free. Real lamps (`lamp`) cost speed: at most two small ones an area lit at once, without shadows. A reading lamp glows with paint (`LAMP_GLASS`, `GLOW`), and only the one the player works needs a real light.
- Matt also plays on a laptop with Intel graphics. No `SubViewport` that draws the scene again, no screen or depth texture tricks, no big see-through sheets. Merge small parts (`"merge": true`), share meshes, `MultiMesh` for many of one thing, nothing in `_process` while nobody is near or using it. Books on shelves come from `LibCase`, which draws a flat picture of them from afar.
- **Pictures are real.** Matt wants real vintage posters and prints, not invented ones. Take them from public domain or CC0 sources, with a line for each in `docs/assets.csv`. Books, maps and newspapers are real too.

## Tone and story

- The library is open, the lamps are lit and nobody is here. No people, no enemies, no way to fail.
- Writing is plain, short and in full sentences, as CLAUDE.md asks. A document says what a real library would print. It never remarks on how a place feels or hints that something is strange.
- Augusta Lanthorn (1858 to 1931) left her fortune on the condition that the library never close.
- The staff wrote the notes, in ordinary working English: Mr. Pym (cataloguer), Mrs. Adeyemi (children's librarian), Tobias Wren (binder and printer), Dr. Halloran (keeper of maps) and Miss Sorrel (keeper of rare books).
- The odd things are few, easy to miss and never announced. At most one or two in an area.
- **Seat 29.** The book lying open there is the last one the player read, a few pages further on. It changes only while unwatched, and nothing mentions it.
- **One book is overdue.** The register shows a single loan never returned: *The Lanthorn Book*, borrowed by Augusta in 1931. It is in her hidden study.
- **Ivy** is a borrower. Her name is on the date slips of a few books, and nowhere else on the floor.
- Quotations from books must be exact: copy them from the texts in `data/grand_library/books/`, never from memory. Nothing from any film or from anything still in copyright. New writing is short, plain American English.
- Leave out books, passages and pictures built on slurs or on contempt for a people.

## The reader's ticket

`Lanthorn.stamp(self, "bindery")` stamps the player's ticket, once for each thing in `Lanthorn.TICKET`. Nothing is scored. `Lanthorn.of(node)` has `memory` for state the areas share, which is saved, and `tell` / `news`:

| News | From | About |
|---|---|---|
| `stamped` | core | `{"id"}`, after a new stamp |
| `reading` | reader | `{"id"}`, a book was opened. `memory.last_read` is `{"id", "place"}` |
| `shelved` | core | `{"id", "case"}`, a book went back in its own place |
| `borrowed`, `returned` | desk | `{"id"}` |
| `slip` | desk | `{"id"}`, a call slip was sent down. `stacks` sends the book up |
| `sent` | stacks | `{"id"}`, the book is in the lift at the desk |
| `bindery` | bindery | `{"stage"}`, the book in hand moved on |
| `bound` | bindery | `{"id"}`, the player's own book was finished |
| `maps_drawn` | maps | the player finished a map |
| `passage` | walls | `{"open": bool, "door"}`, a hidden door moved |
| `bell` | walls | `{"room"}`, a bell push was pressed |

## Books

`data/grand_library/catalog.json` lists every real book. `LibBooks` reads it.

```json
{"id": "time_machine", "title": "The Time Machine", "author": "Wells, H. G.", "year": 1895,
 "mark": "C 53", "case": "hall_gallery_east", "kind": "words", "cloth": "#34453f", "size": [0.12, 0.185, 0.016],
 "subjects": ["Time travel", "The future", "Machines", "London"], "note": "The author's first novel.", "source": "https://www.gutenberg.org/ebooks/35", "words": 32740}
```

- `kind` `words` is text in `data/grand_library/books/<id>.json.gz`, in the form of `data/moby_dick/book.json` (`_emphasis_`, `\n` for lines of verse, `*` for footnotes) plus `"front"`, the title page's lines. A paragraph that starts with `![name.webp](caption)` is a picture from `art/grand_library/plates/<id>/`. `kind` `plates` is a book of pictures: `"plates": [{"file", "caption"}]`, one to a page.
- `mark` is the class letter and number on the spine, the catalog card and the shelf. `case` is the `case_id` of the `LibCase` it lives in. `words` is counted by `tools/library/books.py`. The case finds its own books and puts them at its shelves in the order of their marks.

| Class | Where | What | Cases |
|---|---|---|---|
| A | Reading Room, west | Novels | `hall_west_1`, `hall_west_2`, `hall_west_3` |
| B | Reading Room, east | Poems, plays and essays | `hall_east_1`, `hall_east_2`, `hall_east_3` |
| C | Gallery | Ghosts, marvels and detection | `hall_gallery_west`, `hall_gallery_east` |
| D | Stacks, lower | History, travel and lives | `stacks_low_1` to `stacks_low_4` |
| E | Stacks, upper | Science, useful arts and reference | `stacks_high_1` to `stacks_high_4` |
| F | Children's room | Children's books | `children_case_1`, `children_case_2` |
| G | Map room | Atlases and the city | `maps_case_1` |
| H | Rare books | Plate books and curiosities | `rare_case_1`, `rare_case_2` |
| Z | Bindery | Books the player bound, kept in `Lanthorn.memory.own_books` | `bindery_case_1` |

`LibVolume.make("time_machine", self)` makes a book to hold, open or lay down. In the hand, F opens it anywhere. `LibReader` is the open book before the eyes, and every book keeps its own ribbon in `Lanthorn.memory`.

## Plan

Coordinates are `[x, z]`: +x east, +z south. The upper floor is 4.4 m above the lower one (`LIFT`). Heights in data count from the storey's own floor. The elevator core is x -8 to 8, z -5 to 1.3 on both storeys, and **it is hollow**: that is where the passage runs. The cab is at x -1.2..1.2, z -1.2..1.3.

**Storey 0, level 28** (ceilings 4.1): `hall` -20,1.3..20,15, the Reading Room, ten meters high, with windows on the city all along the south. `stacks_low` -20,-15..-8,1.3. `bindery` -8,-15..8,-5. `children` 8,-15..20,-5. `stair_hall` 8,-5..20,1.3. Inside the core: `inside_east` 2,-5..8,1.3, `inside_back` -2,-5..2,-1.6, `inside_west` -8,-5..-2,1.3.

**Storey 1, level 29** (ceilings 4.2, the hall 5.6): `gallery`, a walk around the Reading Room: north strip z 1.3..4.1, west strip x -20..-17 and east strip x 17..20, open in the middle. `stacks_high`, `maps`, `rare` and `stair_top` lie over stacks, bindery, children and stair hall. The core has the same three rooms.

Ways through, both storeys, in a loop: hall to stacks at x -14; hall to stair hall at x 14; stair hall to children / rare at x 9.6; children to bindery / rare to maps at z -8; bindery to stacks / maps to stacks at z -8. The great stair climbs west along the north wall of the stair hall, x 18.2 to 11.2, z -4.9 to -2.5. The stacks' iron stair is at x -9.2..-8.2 and climbs north from z -0.3 to -6.2. Hidden doors: from the hall at x 5 (28), from the lower stacks at z -4.3 (28), and to the gallery at x -5 (29). The hidden stair climbs west in the core, x 6.7 to 1.9, z -4.9 to -3.9.

Keep clear: 1.3 m in front of the elevator on both storeys (z 1.3..2.8), 1.1 m before every way through and at both ends of every stair, a walk 1.3 m wide along the gallery.

## Areas

Each has one owner file, `tools/floors/lib_<area>.py`.

| Area | Where | What it holds |
|---|---|---|
| `core` | shared | Shell, materials, `Lanthorn`, `LibBooks`, `LibCase` and its ladder, `LibVolume`, `LibReader` |
| `books` | data | The texts and plates, and the catalog |
| `hall` | `hall`, `gallery` | The Reading Room: oak tables with lapis lamps and numbered chairs, wall cases with rolling ladders on both storeys, coffers and a painted sky from a real ceiling painting, chandeliers, a great clock, two fireplaces to light, newspapers on sticks from real days, a dictionary on its stand to look words up in, the night reader at seat 29, an echo to try from the gallery |
| `desk` | the middle of the hall, x -7..7, z 1.3..11 | The circulation desk: be issued a ticket, borrow and return with a date stamp, sort returns, the book lift, the register with the one overdue loan, lost property. The card catalog in the core's south wall: drawers of real cards for every real book by author, title and subject, call slips |
| `stacks` | `stacks_low`, `stacks_high`, the iron stair | Iron stacks on glass floors: narrow aisles of books, lights on clockwork timers with pull cords, sliding presses moved by a hand wheel, a book lift to load, a cart of books to put back by their marks, one aisle that is longer than the room |
| `children` | `children` | Mrs. Adeyemi's room: picture books by Potter, Crane, Caldecott and Greenaway, a story rug where a voice reads aloud, a giant pop-up book whose pages stand up around the player, a reading boat, a dollhouse of the library with its own tiny library, a hollow tree to sit in, a shadow theater for hands, a train that spells words, rubber stamps |
| `bindery` | `bindery` | Main workshop: set type by hand and print a page or a bookplate on an iron press, fold, sew, press and gild. A tray for marbling paper. **Write and bind a book of your own**, which gets a mark, a card in the catalog and a place on a shelf for good |
| `stairs` | `stair_hall`, `stair_top` | The great stair between two stone owls, busts, listening booths where real recorded voices read poems, vintage library and reading posters, a crate for the wartime book drive, a donors' wall, a case of things found in books |
| `maps` | `maps` | Dr. Halloran's room: real maps of New York from four centuries laid over each other on a table with a dial for the year, drawers of sheets, a great globe, a stereoscope with real views of the city, a drafting table to draw a map of your own, a pantograph, a sextant, a barometer and tide clock |
| `rare` | `rare` | Miss Sorrel's room: illuminated manuscripts to leaf through and gild, chained books, a lamp that shows what was scraped away, a cipher manuscript nobody has read, watermarks on a lit table, wax and seals, a paper-mender's bench, a flower press, plate books |
| `walls` | the core, both storeys | The way through: hidden doors, brick passages with spy holes into the rooms, the hidden stair, a room of lost books (real ones that history lost, with what survives of them), bell pushes for every room, and Augusta's study with the overdue book and her wax cylinders |

## Changing an area

- `tools/floors/lib_<area>.py` has `PROPS`, `place()` and `VIEWS`. Edit the Python, never the JSON it writes. Then run `python3 tools/floors/grand_library.py && scripts/generate --floor=grand_library`. Ids on the floor start with the area's name, and kinds of prop with `lib_<area>_`.
- Words are in `data/documents/lib_<area>.json` and `data/voices/lib_<area>.json`, other data in `data/grand_library/`, sounds are `lib_<area>_*.ogg` from `tools/audio/lib_<area>.py`, pictures from `tools/assets/lib_<area>.py` in `art/grand_library/<area>/`, tests in `tests/test_lib_<area>.gd`, based on `LibSuite`.
- Everything with an obvious use works. Every seat can be sat on, every door, lid, lamp and drawer does something. No door opens across anything the player looks at closely.
