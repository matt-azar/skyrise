# The Comet Diner and Drive-In

Level 57, floor id `diner`. One storey. A steel diner, a soda fountain and a drive-in movie lot under a sky that is only painted on. Its three main things to do: cook at the grill, play the jukebox, and watch a movie from a parked convertible.

## Look

The night of **Friday, October 4, 1957**, at 10:26 PM. Outside it is dark, cool and blue, with neon and headlights in it. Inside it is bright, warm and clean.

- Turquoise and cream everywhere, cherry red as the accent, butter yellow light, stainless steel with flutes, black and cream checks. Paints, neon colors and materials are named in `tools/floors/diner_kit.py`. Use those.
- Shapes are of the time: rounded corners, chrome edges, starbursts, boomerangs, comets with three-line tails.
- It is well kept. Somebody wiped the counter a minute ago. Coffee is hot.
- Neon glows but lights nothing. A group of signs gets one soft baked light with `glow(...)`. A script may use a `lamp` only if it has to switch or move, and never with a shadow. The whole floor has room for about ten: one for the movie's light, two for headlights in use, and the rest one for each area at most.
- It must run on built-in Intel graphics. Merge props (`"merge": true`, `"lods": true` for round ones). Aim for less than 15,000 triangles for a big thing, 3,000 for a small one, and 60,000 for a car.
- Fonts: `script` for the Comet name, `neon` for tubes, `sign` and `round` for menus, `typed` and `hand` for notes.

## Story (never required, never explained)

- It is 10:26 PM on every clock, and nobody is in. The radio news is about Sputnik, and the staff's last notes say they went out on the lot.
- Mel Tarrant owns the place and painted the sky. Dot Yancey runs the counter and calls the orders. Skip Novak cooks. June Pell-Ortega is the carhop. Walter Fenn runs the projector and keeps a log. Ruthie Tarrant, nine, keeps a notebook of things that cross the sky.
- Orders still come in from the parked cars. The food is gone when nobody is looking, and there is a tip.
- Ivy orders from space 10: a Cherry Comet and cherry pie with two forks, paid ahead.
- One light crosses the painted sky every few minutes.

Matt wants the strange parts subtle and the writing plain. So the texts are what these people would really have written: orders, prices, dates, instructions. They never remark on anything strange, and there are no jokes in passing, sentence fragments or hints. What is odd is only in what happens and in small facts that don't agree.

## Plan

Coordinates are `[x, z]`. +x is east, +z is south. The front of the diner faces west, across the forecourt, to the lot.

| Room | Rectangle [west, north, east, south] | Ceiling |
|---|---|---|
| `lot` | -20, -15, -2.6, 11.4, and the corners on both sides of the block, to z 15 | 7.6, sky |
| `yard` | -2.6, -15, 5, -3 | sky |
| `alley` | 2.6, -3, 5, 1.3 | sky |
| `forecourt` | -2.6, 1.3, 5, 15 | sky |
| Sign tower, with the elevator in it | -2.6, -3, 2.6, 1.3, opening at x 0, z 1.3 | solid, 7.6 high |
| `projection` (booth) | -15.5, 11.4, -11.4, 15, ports in the north wall at x -13.8 and -12.6, y 1.97 | 3.1 |
| `snack_bar` | -11.4, 11.4, -7.5, 15, hatch in the north wall at x -9.45, 2.4 wide, y 1.05 to 2.15 | 3.1 |
| `dining` | 5, -3, 12.4, 15. Street door at z 3.2; windows for booths at z 6.6, 9.9 and 13.2 | 3.2 |
| `juke_room` | 5, -15, 12.4, -3. Street door at z -5 | 3.2 |
| `kitchen` | 12.4, 1, 20, 15. Pass at z 8.5 in the west wall, 2.2 wide, y 1.12 to 1.74; door at z 13.7 | 3.2 |
| `store_room`, `walk_in` | 12.4, -5, 16.8, 1 and 16.8, -5, 20, 1 | 3.2, 2.6 |
| `office` | 12.4, -11, 20, -5 | 3.2 |
| `restroom` | 12.4, -15, 20, -11 | 3.2 |

Keep these clear: 1.5 m in front of the elevator and every door, a way of 1.3 m through every room, and the driving lanes. At least a quarter of every room must be walkable.

**The lot.** The screen is on the north wall, its middle at x -11.3, 8.0 m wide and 6.0 m high (4:3), y 1.35 to 7.35, facing south. Cars park facing it (yaw 180) in two rows of five spaces, at x -17.7, -14.5, -11.3, -8.1 and -4.9: the front row at z -2.7 and the back row at z 6.4. Spaces are numbered 1 to 5 in front, from the west, and 6 to 10 behind. Speaker posts stand between spaces. Lanes run at z -5.6 to -9, z 0.2 to 3.6 and z 9.2 to 11.2, and the west edge. The player's own car, the turquoise convertible, is in space 3. Cars stand in 1, 4, 6, 9 and 10. Space 10 is Ivy's.

**The dining room.** Booths along the windows, x 5.1 to 7.0, z 4.8 to 14.8. Aisle x 7.0 to 8.2. Stools x 8.4. Counter x 8.8 to 9.5, z 4.2 to 13.4. Behind it, a way x 9.6 to 11.1 and the back bar x 11.2 to 12.3. On the back bar, the **grill has z 4.2 to 8.0** in full view of the stools, the pass is at z 8.5 with the order wheel over it, and the **soda fountain has z 9.4 to 13.2**. The register is at the north end of the counter by the street door. The way behind the counter is open at both ends. Six booths, `booth:1` to `booth:6` from the north, have their tables' middles at x 5.8 and z 5.615, 7.265, 8.915, 10.565, 12.215 and 13.865. A table is 0.77 high, 0.6 wide and reaches from x 5.12 to 6.47. Its window end is kept clear for a wall box, 0.3 along z and 0.2 along x. Stools `stool:1` to `stool:8` stand from z 5.4 to 12.89, 1.07 apart.

## Areas

Each area has `tools/floors/diner_<area>.py` (its props, lights and views), which writes `data/props/diner_<area>.json`, scripts `game/props/diner/<area>_*.gd` with classes `Diner<Area>...`, `tools/audio/diner_<area>.py` with sounds named `diner_<area>_...`, and `tests/test_diner_<area>.gd`. `shell` has only the first two. Areas with papers or voices keep the words in `data/documents/diner_<area>.json` and `data/voices/diner_<area>.json`. Kinds of prop start with `diner_<area>_`, and ids on the floor with `<area>_`.

| Area | What it holds | Where |
|---|---|---|
| `shell` | Rooms, walls, sky, roofs, first lights | `diner.py`, `diner_shell.py` |
| `show` | The screen and its light, the films, two projectors to run by hand, glass slides, speaker posts, sound | North wall, posts, booth |
| `cars` | New 1950s car models, the convertible that drives, everything usable in a car | The lot |
| `hop` | Roller skates, a delivery bicycle, order posts, trays, serving cars, tips, the canopy and mechanical horse in the forecourt, the snack bar | Forecourt, lot, snack bar |
| `grill` | Griddle, fryer, toaster, order wheel, pass, the cook's test of ten tasks, the back kitchen, dishwashing, the cold room | Back bar z 4.2 to 8, kitchen, walk-in |
| `counter` | Counter, stools, booths and who orders there, soda fountain, shakes, coffee, pies, doughnuts, register | The rest of the dining room |
| `juke` | Jukebox, wall boxes, records to try on a portable player, a dance floor that teaches six dances, a bandstand with drums, bass, guitar and microphone | `juke_room`, booth tables |
| `signs` | The neon tower and roof sign, menu boards, real vintage posters, fences and the loose board with the real city behind it, trim, clocks, restroom | Everywhere |
| `yard` | Playground, satellite watch, short-wave radio, office, store room, telephone, story papers, night sounds | Yard, alley, office, store room |

## What the areas share

- `Diner.of(node)` (`game/props/diner/diner.gd`) holds `memory`, `tell`, `news`, orders, tips and `is_watched`. `Diner.when_unseen(prop, at, action)` waits for the player to look away.
- The menu is `data/diner/menu.json`. `Diner.item(id)` reads it.
- Food is a `DinerDish` in the hands, or dishes on a `DinerTray`. Both carry `data`, which says all there is to know: `{"item": "cheeseburger", "quality": 0.9}`. Whoever makes food ends with `Hands.of(player).take(DinerDish.new({...}))`. `DinerFood.draw(root, data)` draws any of it: `grill_food.gd` belongs to `grill`, `fountain_food.gd` to `counter`.
- `Diner.order("car:4", ["cheeseburger", "cola"])` puts up a ticket, and `serve(place, dishes)` serves it. `hop` places the orders of cars, and `counter` those of `stool:N` and `booth:N`. `grill` shows them all on the wheel.

| News | Who tells | About |
|---|---|---|
| `eaten` | dishes | `item` |
| `cooked` | grill, counter | `item`, `quality` |
| `show` | show | `playing`, `film`, `title` |
| `horn` | cars | `space` |
| `lights` | cars | `space`, `on` |
| `song` | juke | `id`, `title`, or empty when it ends |
| `skates` | hop | `on` |
| `satellite` | yard | `up`: it is crossing now |
| `neon` | signs | `on`, and `tower`, `roof` and `eaves` for each switch |
| `cook_test` | grill | `task`, and `done`, how many of the ten |
| `dark` | yard | `on`: for about a minute every sign and lamp that a script lights goes out, and the stars come out |

- `DinerShow.of(node)` (`show`) is the screen: `is_playing()`, `film`, `light()` from 0 to 1. `DinerCar` (`cars`) is any car on the lot, in the group `diner_cars`, with `space` (1 to 10) and `window()`, a `Marker3D` at the driver's window where a tray or a speaker hangs.
- `DinerMoonwatch.of(node)` (`yard`) works the sky: `is_up`, `loudness()` from 0 to 1 for radios near 20.005 megacycles, `starlight()`. The sound `diner_yard_beep` is one beep and its rest (0.6 s), and `loop_diner_yard_beep` repeats ten of them.
