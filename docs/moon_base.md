# Stillwater Station

Level 69, floor id `moon_base`: a small American base on the Moon, as it was on the evening of **Sunday, July 20, 1969**. The elevator opens into its suit room. There is no tower here and no city: out of every porthole, and out of the airlock, is the Moon, 600 meters of it to walk, drive and fly over, with hills to the horizon.

## Story

Stillwater has been manned since 1966 and the public was not told. Six people live here. Today two visitors are landing for the first time, twelve hundred miles west. The order on the control room wall says to keep the lights low and stay off the air. The six listened to the landing on the radio, then went up the hill with folding chairs to watch the Earth rise. They will be back for supper.

- The base stands at the edge of the Moon's near side. From anywhere else the Earth never moves. Here it sinks behind the hills and comes up again once in four weeks. The notes say so, so the player can know what the chairs are for.
- The six: **Commander Lionel Brandywine**, **Dr. Iris Calloway** (geologist), **Ed Pokorny** (engineer), **Peg Sorrell** (communications), **Dr. Sam Achterberg** (doctor and cook) and **Theo Lamb** (pilot and driver, the youngest).
- There are seven suits, seven mugs, seven bunks and seven chairs. The seventh suit and bunk are labeled IVY like the others, and the seventh locker SPARE. That is all. Nothing written, spoken or shown draws attention to it, and the name appears nowhere else.
- **The Earth set.** In a crater to the northwest stands a lit film set of a New York living room, with a camera on it. Nobody explains it.
- **The hatch.** An iron hatch in the ground is marked 68. It does not open. It is not mentioned anywhere.
- The two visitors are real people. Speak of them only as "the visitors" or "the two men", and never make up words for them. Real recordings and pictures from NASA are public domain and may be used. No NASA emblems (the round badge, the worm letters or the seal): not on walls, suits or paper. The station's own mark is a still pool: three short level lines under a circle.
- Mood: quiet. The crew has just stepped out: coffee is warm, a record is turning. No people, enemies, disasters or failing.

## Writing

Direct and minimalist, in full sentences, as the project's rules say. Text gives a fact the reader needs and stops. No jokes, no asides, no remarks about what is odd, no narrator's comments when something is used. The crew write as professionals leaving notes for colleagues. A prompt says what the key does. A caption is only for something the player could not see or hear for themselves.

## Look

What the 1960s thought the future was, lived in for three years. **White enamel, sage green, bare aluminum, and one orange.** Rounded corners, toggle switches, tape labels, analog dials, punched cards, cathode-ray tubes in green. In the galley and bunks only, some home: walnut veneer, mustard, avocado and rust. Outside: gray dust, black sky, gold and silver foil, orange flags. Nothing blue but the Earth.

- Colors and materials are in `tools/floors/moon_kit.py`. Fonts: `sign` and `sign_light` for labels, `typed` for papers, `hand` for notes. Never neon ones.
- It has to run on a laptop with integrated graphics. At most one or two small live `lamp`s an area, without shadows; other light goes in the floor's data and is baked. No `SubViewport` that draws the scene again, except in the lab's and lander's instruments if there is no other way, and then only while in use. Merge small parts, use `MultiMesh`, and do nothing in `_process` while nobody is near. Outdoors has only the sun.
- Pictures on walls are real: NASA and Air Force photographs and lunar charts, and real vintage posters in the public domain (WPA, old travel and film posters). Matt asked for real ones, not invented ones.

## How the Moon works

`MoonBase.of(node)` (in `floors/moon_base/floor.tscn`) joins everything.

- **Gravity** is a sixth. The player jumps with **Space** (`Player.hop`), two meters up, everywhere on the floor. What they put down falls slowly by itself. Your own physics must use `MoonBase.GRAVITY`. Outside there is no air: dust and balls fly in clean arcs, nothing flutters or hangs.
- **Suit.** `MoonBase.suited` is true outside. Room sounds are muffled then, as there is no air. A thing that must be heard there (radio, breathing) plays on the Master bus, not `prop.sound`. `suited_changed` tells when.
- **Outdoors.** Stand props with `O(id, kind, x, z, yaw)` from the kit, which finds the ground, and call `MoonBase.outdoors(self)` at the end of `_ready`, which puts them on the sun's layer. Anything you add later needs it too. A prop outside that doesn't do so stays dark. Prop scripts can ask `MoonGround.height(at)`, `.normal(at)` and `.place("chairs")`. Level ground is made in `tools/moon/terrain.py` (`PLACES`). Rover and lander must not pass through rocks (`MoonGround.rocks_near`).
- **Dust and tracks.** `rover_trail` draws all tracks, boot prints and flying dust. Get it with `get_parent().get_node_or_null(^"RoverTrail") as MoonRoverTrail`, after `FloorManager.when_complete`.
  `puff(at, speed, wild, count, size)` throws grains from a world position. `wild` is how much their speeds vary, in m/s; `size` is about 0.05 to 0.1.
  `print_at(Vector2(x, z), yaw, hand)` leaves one boot print. Its position counts from the floor's middle, and `hand` is 1 for the left boot and -1 for the right.
- `MoonBase.place_of(at)` is a room's id, or `outside`. `is_outside()` is for the player.
- `MoonSight` (`game/props/moon/moon_sight.gd`) leaves undrawn whatever the camera can't see, by the rooms and openings in the floor's data.
- `set_daylight(0..1)` and `set_earth(...)` belong to the Earthrise. Nobody else touches them.
- **Log.** `MoonBase.enter(self, "golf")` writes a line in the station log, once. The lines are in `data/moon/log.json`. Peg's board in the control room shows them.
- **News**: `MoonBase.of(self).tell(&"thump", {...})`, and `news` to listen. **Memory**: `memory` is saved.

| News | From | About |
|---|---|---|
| `airlock` | shell | `{"out": bool}` |
| `thump` | anyone | `{"at": Vector3, "size": 0..1}`, something shook the ground. The seismograph in the lab draws it. The player's own landings are told by the lab |
| `rover` | rover | `{"driving": bool}` |
| `launched` | lander | `{"pad"}` |
| `landed` | lander | `{"pad", "speed"}` |
| `sample` | lab | `{"kind"}`, a rock was put in the tray |
| `power` | works | `{"on": bool}`, station lights went to emergency and back |
| `transmission` | control | `{"id", "times"}`, the transmit key was pressed |
| `earthrise` | surface | someone sat it out |

## Plan

Coordinates are `[x, z]`: +x east, +z south. The floor is at 0 and the ground outside at -0.5. Ceilings 2.9. The elevator core is x -4 to 4, z -4 to 1.3, and its doors open south.

| Room | Where | |
|---|---|---|
| `suit_room` | -6,1.3..6,7 | Arrival. The inner hatch of the airlock is in the south wall at x 0. Ways to the tubes at x -5 and 5 in the north wall |
| `airlock` | -1.7,7..1.7,10.5 | `MoonAirlock`. Outer hatch at z 10.5, with steps down to the dust |
| `west_tube`, `east_tube` | x -6..-4 and 4..6, z -4..1.3 | Passages past the elevator to the laboratory |
| `laboratory` | -6,-12..6,-4 | North |
| `galley` | -18,-1..-6,7 | West, from the west tube at z 0.1 |
| `bunks` | -18,-11..-6,-1 | Doors from the tube at z -2.4 and the galley at x -12 |
| `control` | 6,-1..18,7 | East, from the east tube at z 0.1 |
| `works` | 6,-11..12,-1 | Life support and power. Doors from the tube at z -2.4, control at x 9, observatory at z -6 |
| `observatory` | 12,-11..18,-1 | From control at x 15 |

Outside, from `PLACES`: `porch` 0,14. `rover_park` -14,20. `home_pad` -44,34. `far_pad` 150,-125. `rim_pad` -165,150. `earth_set` -118,-72 in a dark crater, with the film set itself at -123,-80. `probe` 92,38. `golf_tee` 30,-24. `array` -31,-10. `dish` 15,24. `instruments` -14,62. `chairs` 34,118, on top of Supper Hill. `house_rock` 70,-96. `well` 150,72, a crater that has never seen the sun. The hatch marked 68 is at -9,-27. A canyon runs across the north at about z -205, with a lookout at 0,-177. The sun stands low in the west, the Earth low in the south.

## Areas

| Area | What it holds |
|---|---|
| `shell` | `moon_base.py`, the land, `MoonBase`, the airlock |
| `suits` | `suit_room`, airlock fittings, the porch, the helmet: seven suits on hooks, visor and breathing, boots and dust brushes, a label maker, and bean bags and a hopping pole for the low gravity. **And all of `works`**: life support, power, water, batteries, the breaker board, Pokorny's bench with a music box to repair |
| `rover` | *Buttercup* at `rover_park`: climb in, drive anywhere, tracks that stay, dust from the wheels, headlamps, map and radio direction finder, a course with a clock (orange lines on the dust, lamps on the next flags), footprints |
| `lander` | *Katydid* at `home_pad`: climb the ladder, lift off, fly and bring her down yourself on any pad or anywhere level, or start a descent from 2,300 feet. Instruments, fuel, scoring in the log |
| `lab` | `laboratory` and its things outdoors: rocks to collect with tongs, a case to fill and name them in, microscope, saw, vacuum bell (hammer and feather), glove box, centrifuge, seismograph, `instruments` with a weight to drop, the `probe`, golf at `golf_tee` |
| `control` | `control` and `observatory`: radio with real recordings, television, teletype, plot board, consoles, the log, telescope with the Earth and New York in it, `dish` and `array` |
| `living` | `galley` and `bunks`: meals, coffee, lettuce, record player, checkers, darts and cards, seven bunks, letters, lockers, exercise, posters |
| `surface` | The base from outside (its skin, tanks, masts), and what is out there: the chairs and the **Earthrise**, the Earth set, `well`, `house_rock`, flags, footprints that were there before, the canyon |

## Changing an area

- `tools/floors/moon_<area>.py` has `PROPS`, `place()` and `VIEWS` (see `moon_base.py`). Edit the Python, never the JSON it writes. Ids on the floor start with the area's name, kinds of prop with `moon_<area>_`. An area may add walls of its own inside its rooms.
- Scripts are `game/props/moon/<area>_*.gd`, classes `Moon<Area>...`. Words are in `data/documents/moon_<area>.json` and `data/voices/moon_<area>.json`, sounds `moon_<area>_*.ogg` from `tools/audio/moon_<area>.py`, pictures `art/textures/moon_<area>/` from `tools/assets/moon_<area>.py`, tests in `tests/test_moon_<area>.gd`, based on `MoonSuite`. `tests/test_moon.gd` covers the shell.
- Everything with an obvious use works. Every seat can be sat on, every door, lid, tap, switch and lamp does something.
- Keep the way clear between the doors of a room, 1.2 m in front of each, and x -1.2..1.2 from the elevator to the airlock.
- The time is Houston's, just after 10 PM. Use American English and keep player text short.
