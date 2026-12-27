# The Desert Comet

Levels 61 to 64, floor id `casino`: a Las Vegas casino of 1962, whole and running inside the tower, with nobody in it.

## Look

Atomic-age Las Vegas, looked after ever since. Walnut and brass, splayed legs, starbursts and boomerangs, deep red carpet full of comets, turquoise paper on the walls, a midnight ceiling with small gold stars, cream and coral enamel, chasing amber bulbs. Rooms are dim, tables are bright, and signs glow. Nothing is dirty or broken except in the sign yard, where the old signs are honestly weathered.

- Use the materials, colors and helpers in `tools/floors/casino_kit.py`. The accent is amber light on coral and turquoise.
- In scripts: `CasinoSign` for signs (`sign(...)` in the kit), `CasinoBulbs` for bulbs, which can chase. Fonts: `sign`, `sign_light`, `neon`, `script`, `deco`, `round`.
- `art/materials/casino_*` are fixed to the world, so on anything that moves they would slide. Moving parts use flat paint.
- **There are no clocks and no windows**, except the windows of the suite. This is a rule of the place, and signs and notes may mention it.

## Story (never required, never explained)

- The Desert Comet opened on Sunday, April 1, 1962, when a comet was closest to the sun.
- The owner was Gus Marlowe. Lena Quill was pit boss. Dinah Vale sang the midnight show. Ferris Toll kept the cage. Hob Pickett made the neon. The Reverend Bev Lark ran the chapel.
- Tables run without dealers: the Quill System, with Lena's voice on tape from a small brass grille. This is normal here and nobody remarks on it.
- Ivy won at every table in one night. She appears only as a name among others in the pit's and the cage's ledgers, in the vault's clue, and in three old sign letters that line up from the chair in the sign yard. Don't add her elsewhere.
- **Writing** is direct and minimalist, in full sentences: no quips, no closing jokes, no fragments for effect. **Oddities** are at most one small physical thing in each area, with no text, sound or light pointing to it.

## Chips and stars

- `Casino.of(node)` joins the areas. `Casino.chips(self)` is what the player owns, `Casino.stake(self)` tops them up when they sit down with less than 5, and `Casino.pay(self, change)` settles a bet. Settle only when a round ends, so leaving halfway costs nothing.
- `Casino.win(self, "craps", 40)` tells the others and lights that game's star on the great comet over the well. The ids are in `Casino.STARS`, and each can be lit with ordinary play in a few minutes, by skill, patience or fair odds. There are 16. A game without a star, such as the Orbit, only pays.
- When the last star is lit, `Casino` sends the news `comet`. The areas answer it with something small, such as a bell, a chase or a light.
- `Casino.book(self, "keno")` is a lasting dictionary for one area. Keep a prop's own state in its `capture()` and `restore()`.
- Draw chips with `HotelChipStack.new()` and `show_amount(n)`, and cards with `HotelPlayingCard`. Don't use the hotel's other functions: its chips are its own. `game/props/hotel/blackjack.gd` and `roulette.gd` show how a table is played with a `PropStation`.
- Odds are honest and as in a real casino of the time, unless something says otherwise. Money is only chips. Nothing is ever for sale.

## Plan

Coordinates are `[x, z]`, storeys are 4 m apart. The ceiling is 3.75 m on 61 to 63 and 5.2 m on 64. Rooms made by the shell, `[west, north, east, south]`:

| Place | Rectangle | Notes |
|---|---|---|
| Elevator core | -8, -5, 8, 1.3 | Opening at x 0, z 1.3. Keep 1.5 m clear in front on every storey |
| Stairs | 8.15, -4.9, 10.05, 1.3 | Foot at z 1.3, arriving at z -4.9. Keep x 8 to 11.3, z -8 to -4.9 clear on 62 to 64, and x 8 to 11.3, z 1.3 to 3 on 61 to 63 |
| North room | -8, -15, 8, -5 | Ways in from both sides at z -8.4, 2 m wide. Only the east one on 64 |
| West side | -20, -15, -8, 15 | Open to the middle on 61 and 62 |
| Middle | -8, 1.3, 8, 15 | A foyer to z 5.5 with the suite behind it on 63 |
| East side | 8, -5, 20, 15 | Open to the middle on 61, 62 and 64 |
| Northeast | 8, -15, 20, -5 | The shell has no wall toward the east side. The bar, the buffet and the chapel add their own on 61 to 63. Keep x 8 to 11.3 open as a passage |
| Comet well | -5.5, 4.4, 5.5, 12.6 | 61 to 62. The chandelier hangs 3 m or more above the floor of 61, and its plate stands at x 0, z 12.6 |
| Showroom well | -19.85, -14.85, -8.1, 4 | 63 to 64 |
| Pool well | 11.5, 0, 18, 10 | 63 to 64 |

| Area | What it holds | Where |
|---|---|---|
| `slots` | Rows of one-armed bandits, the giant Comet machine, the big wheel, change booth | 61 west, and the big wheel in the middle of 61 |
| `pit` | Blackjack, craps, roulette, the pit boss's stand | 61 east |
| `back` | The cage, count room and vault. Above it the Eye: catwalk, one-way mirrors, the watch desk | 61 and 62 north |
| `lounge` | The Tail Light bar, its small stage and organ. Above it the Chuck Wagon buffet and kitchen | 61 and 62 northeast |
| `keno` | Keno lounge, race book with a mechanical derby, telegraph results | 62 west |
| `poker` | The card room, and baccarat behind a rope | 62 east |
| `show` | The Perihelion Room: stage, tables, wings, dressing rooms, balcony, light booth | 63 west and north, 64 west |
| `vows` | The Chapel of the Eleven Minutes, and the high roller's suite | 63 northeast and south middle, the foyer |
| `pool` | The Porthole bar around the pool's glass, and the pool under a painted desert night | 63 east, 64 middle and east |
| `gallery` | The Orbit: chips let go from a chute on the gallery's rail, onto a turning table below | The chute on 62, the table under the well on 61 |
| `neon` | The sign yard, Hob Pickett's workshop and the old roadside sign | 64 north and northeast |

## Changing an area

- `tools/floors/casino_<area>.py` starts with `from casino_kit import *` and has `PROPS`, `place()` and `VIEWS`. `tools/floors/casino.py` puts the floor together. Edit the Python, not the JSON.
- Ids on the floor start with the area's name, and kinds of prop with `casino_<area>_`. Scripts are `game/props/casino/<area>_*.gd` with classes `Casino<Area>...`. Words are in `data/documents/casino_<area>.json` and `data/voices/casino_<area>.json`, sounds in `tools/audio/casino_<area>.py` as `casino_<area>_*`, pictures in `tools/casino/<area>*.py`, and tests in `tests/test_casino_<area>.gd`, which start with `enter("Prop")` from `tests/casino_suite.gd`.
- Lena Quill's voice is `af_bella` with the effect `speaker`. Use her for every table's calls.
- Pictures on walls are real vintage posters, not invented ones. `posters` (`tools/floors/casino_posters.py`) hangs them all from its list `PLACES`, and `tools/casino/posters.py` fetches them. Signs that belong to the casino itself are invented.
- Matt also plays on a laptop with Intel graphics. Signs, bulbs and screens glow and light nothing. An area may have about 8 lights in its floor data for each room, and two `lamp`s of its own at most, on only while in use. Use one mesh for many alike things (`"merge": true`, `MultiMesh`), no mirrors, no 3D `SubViewport`, and nothing in `_process` while nobody is using it.
