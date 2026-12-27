# Personne, the restaurant

Level 3, floor id `restaurant`: a grand Paris restaurant of 1900, built inside the tower and kept polished ever since. *Personne* is French for "nobody". Everything is ready for the eight o'clock seating, and no guests are there.

## Look

**Art Nouveau, about 1900.** Nothing is straight that could be a stem. Warm red-brown bent wood, gilt lilies, opal glass, ivory wallpaper with peacock feathers, a plum carpet, cream mosaic, white linen. **Peacock blue-green is the accent**: seats, plate rims, ribbons, ink. The big dining room lies under a stained glass ceiling. Behind the swing doors it is all white tile, copper, black iron and patterned cement floor.

- Colors, materials and curves are in `tools/floors/restaurant/kit.py`. Keep to them. `frame`, `column` and `bend` draw the whiplash line that ties the rooms together.
- Materials whose name ends in `_loose` (in the kit, a trailing underscore) are for things that are small, repeated or moving. The others are fixed to the world.
- Pictures are real posters and prints of the time, all in the public domain, hung with `rest_prints_poster`. Never invent a poster here.
- Fonts: `deco` for signs, `serif` and `serif_italic` for print, `script` for menus, `hand` for handwriting.
- Lights are baked `glow()`s in the floor's data. A prop's own `lamp` costs speed: at most two in a room, small, and only while something burns. No `SubViewport` with a 3D scene. Matt also plays on a laptop with built-in Intel graphics: merge still parts, and keep a room under about 150,000 triangles.

## Story

A **M. Personne** has table 7 reserved for one at eight o'clock, every night. His name stands among the other guests in the book, on the tickets and on the last stool at the bar. Dishes set down at a table are eaten while the player isn't looking, his dinner goes on slowly, and his absinthe is drunk and paid for. That is the only strange thing here.

**No text points it out.** Nothing says that a chair is warm, that a plate came back clean or that nobody is there, and nothing puns on the name. Matt asked for eeriness that is subtle and for writing that is direct and minimalist, without fragments or quips: "Show, don't tell." So:

- Captions are plain whole sentences that tell the player what to do, what something is or why it didn't work. If the player can see it, there is no caption.
- Documents are real working papers: recipes, rotas, orders, letters with a purpose.

The staff left notes, and speak only through tubes, a house telephone and recordings:

| Who | What | Voice |
|---|---|---|
| Monsieur Anselme | Maître d'hôtel. Exact and polite | `bm_george` |
| Odile Marchand | Chef. Few words, all of them about heat | `bf_isabella` |
| Lucien Faure | Sommelier. Patient | `bm_fable` |
| Bettine | Pastry cook. Cheerful, whispers near a soufflé | `bf_emma` |
| Old Gaspard | Oysters, ice and cold things. Was a sailor | `bm_daniel` |
| Madame Rose | Cloakroom. Knows everybody by their coats | `bf_lily` |

Record with `tools/audio/voices.py restaurant_<area>`. A line is what a colleague would really say, in one or two whole sentences. American spelling.

## The evening

Seven courses, in any order, each made by hand somewhere on the floor. A finished one is a `Held` plate from `RestDish.held(course, quality)`. The player can taste it, or set it down at any `RestPlace`, where the player eats it, or it is eaten unseen. When all seven have been served, the third star arrives. Nothing can fail: a worse plate only gets a different remark. Nothing is locked behind anything.

| Course | Made in | How |
|---|---|---|
| `oysters` | larder | Open them with a knife: find the hinge, twist, cut |
| `consomme` | kitchen | Clear a cloudy broth: raise the raft slowly, ladle through cloth |
| `sole` | kitchen | Brown the butter by eye and ear, turn once, lemon |
| `sorbet` | larder | Carve a dish from a block of ice, then fill it |
| `duck` | carts | Turn the silver press, reduce the sauce over a flame |
| `cheese` | carts | Choose and cut from the trolley, mild to strong |
| `souffle` | pastry | Whisk, fold, and don't open the oven |

## Rooms

| Room | Built by | What there is to do |
|---|---|---|
| Dining room | `dining` | Lay a table to Anselme's ruler, fold napkins, order a course at the lectern, ring for service, eat the seven courses |
| on wheels there | `carts` | Duck press, crêpes Suzette in flames, cheese trolley, dessert trolley |
| Bar | `bar` | The absinthe ritual, bottles and beer at a zinc counter, dominoes against an empty chair, a machine that plays three violins |
| Foyer, cloakroom, washroom | `foyer` | The reservation book, seating plan, telephone, coats and tickets, hats to try on, a shoe-shine, perfume. The telephone rings for the parties while the player works on the plan, and once for each piece of news |
| Kitchen and passage | `kitchen` | The great range, consommé, sole, order tickets, the pass, sauces, chopping, washing up, silver polishing |
| Pastry kitchen | `pastry` | Soufflé, pulled sugar, a tower of cream puffs, tempering chocolate, a cake to write on, dough to roll |
| Cold larder | `larder` | Oysters, ice carving, the sorbet churn, the lobster tank, a ham slicer, Gaspard's knots and cylinders |
| Private salon and winter garden | `salon` | The table for thirteen and its fourteenth guest, the scratched mirror, musical glasses, a clockwork nightingale, coffee under palms |
| Cellar and office | `cellar` | Opening champagne with a saber, blind tasting, decanting by candle, writing and printing the menu, the *Guide*, the locked bottle kept for M. Personne |
| Everywhere | `prints` | Real posters of the 1890s and 1900s, and a folder of more |

## Sharing

- `Personne.of(self)` is the floor, and null when a prop is tested alone. `memory` is saved: keep each room's part under its own name. `restored` says it is filled in.
- `tell(&"what", {...})` and `news` pass word between rooms.

| News | From | Means |
|---|---|---|
| `bell` {"at"} | any service bell | Somebody rang. The bell for that room swings in the kitchen |
| `ticket` {"course"}, and from the foyer {"table", "for"} | dining, foyer | An order for the kitchen's rail |
| `menu` {"title", "motto"} | cellar (office) | The menu was printed again. It is also in `memory.menu`, and every menu card shows it |
| `wine` {"id", "name"} | cellar | A bottle was decanted. It is also in `memory.wine` |
| `star` {} | Personne | All seven courses have been served. `has_star()` stays true |

`bar_tab`, `coats`, `plate_back`, `reservation` and `seated` are heard only in the room that sends them.

- `served(course, quality)` is emitted each time a course has been eaten.
- `RestPlace.add_to(prop, "Place", at)` puts a place for a plate on a table top.
- `rest_dado_100` and `rest_dado_200` are paneling for the foot of a wall in rooms for guests, `rest_sconce` a wall lamp, `rest_column` an iron column, `rest_door_frame` a frame for a door 1 m wide.
- A course is drawn by `game/props/restaurant/<room>/dish_<course>.gd`. See `dish.gd`.
- Things there change by themselves only unwatched: `when_unseen`.

## Building it

`tools/floors/restaurant/build.py` puts the floor together from one file for each area, and runs `scripts/generate`. Edit those, not the JSON. Scripts are in `game/props/restaurant/<area>/`, words in `data/documents/restaurant_<area>.json` and `data/voices/restaurant_<area>.json`, sounds in `tools/audio/restaurant_<area>.py`, tests in `tests/test_restaurant_<area>.gd`, based on `RestaurantSuite`.
