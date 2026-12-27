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

### The yard

Things around the base stand in a plan. Keep to it when adding any.

- **The front** (z 13 to 20): the porch's ramp, path lamps, and open ground at the ramp's foot. Leave at least 3 m free there. The rover parks to the west, and the supply yard is behind ropes to the east (x 12 to 22, z 13 to 20) with an aisle at z 16.5.
- **The tanks**: oxygen and hydrogen behind the works (x 11 to 18, z -15), with pipes to its wall.
- **Banks of dust** with sandbags at their feet: high over the north side of the bunks, low elsewhere, none at the airlock, the ladder or the ports.
- **Listening**: the dish at 15,24 and three aerials east of it. Cables run on the ground to boxes at the wall.
- `TRODDEN` in `tools/moon/terrain.py` darkens the ways people walk, and `ROUNDS` in `surface_trail.gd` puts boot prints on them. Change both together.

`tools/moon/models/outside_hull.py`, `outside_yard.py` and `outside_things.py` sculpt all of it into `art/models/moon_outside/`, with `outside_kit.py`. Their paint is in the corners of the mesh, so one material, `surface_paint.gdshader`, draws everything. `outside_skins.py` draws its textures and stencils. When a wall or a port moves, change `outside_hull.py` too, and run `outside_yard.py` again after changing the land.

## Areas

| Area | What it holds |
|---|---|
| `shell` | `moon_base.py`, the land, `MoonBase`, the airlock |
| `suits` | `suit_room`, airlock fittings, the porch, the helmet: seven suits on hooks, visor and breathing, boots and dust brushes, a label maker, and bean bags and a hopping pole for the low gravity. **And all of `works`**: life support, power, water, batteries, the breaker board, Pokorny's bench with a music box to repair |
| `rover` | *Buttercup* at `rover_park`: climb in, drive anywhere, tracks that stay, dust from the wheels, headlamps, map and radio direction finder, a course with a clock (orange lines on the dust, flags, arrow boards outside the bends, numbers and lamps on the next flags), a charging cable, footprints |
| `lander` | *Katydid* at `home_pad`: climb the ladder, lift off, fly and bring her down yourself on any pad or anywhere level, or start a descent from 2,300 feet. Instruments, fuel, scoring in the log |
| `lab` | `laboratory` and its things outdoors: rocks to collect with tongs, a case to fill and name them in, microscope, saw, vacuum bell (hammer and feather), glove box, centrifuge, seismograph, `instruments` with a weight to drop, the `probe`, golf at `golf_tee` |
| `control` | `control` and `observatory`: radio with real recordings, television, teletype, plot board, consoles, the log, telescope with the Earth and New York in it, `dish` and `array` |
| `living` | `galley` and `bunks`: meals, coffee, lettuce, record player, checkers, darts and cards, cooker, seven bunks in curtained cabins, letters, lockers, washroom, laundry, doctor's corner, exercise, posters |
| `surface` | The base from outside (its skin, tanks, masts), and what is out there: the chairs and the **Earthrise**, the Earth set, `well`, `house_rock`, flags, footprints that were there before, the canyon |

## The inside of the station

- **Walls, ceilings and floors** are shaders fixed to the world (`art/materials/moon_wall`, `_ceiling`, `_cove` and the floors `_tile`, `_deck`, `_carpet`, `_cork`, `_rubber_floor` and `_grating`), so panels and joints meet from room to room. The shaders know the rooms by their place: when a room moves, change `room_at` in `moon_shell.gdshaderinc` too.
- **Finishes**: a part painted `moon_enamel #dfe2dc` takes its color from its points and its wear from `moon_enamel`. `moon_metal`, `moon_vinyl` and `moon_canvas` work the same way. Use the names in `moon_kit.py`. `tools/moon/shell.py` draws the textures and writes the materials.
- **The rover** is put together by `tools/moon/models/rover.py` from a CC0 model that `rover_source.py` makes smaller, and `course.py` makes what stands along her course. `lander.py` makes Katydid. Their metal and foil (`moon_rover_*`) mirror the ground by arithmetic in `rover_shine.gdshaderinc`, because no reflection outdoors knows it: whoever wears them sets `sunlit` when the sun is gone.
- **The suit room and the works** are sculpted by `tools/moon/models/suits_*.py`: `suits_cloth.py` settles cloth over a body and paints the space suit (it takes about 10 minutes), `suits_room.py` makes the furniture, `suits_works.py` the machines and `suits_visor.py` the edge of the visor that the wearer sees. Where a machine's gauge or handle moves, its script puts it on the model, so move both together.
- **The control room and the observatory** are sculpted by `tools/moon/models/control_room.py` and `control_observatory.py` (add names to make only some, and `--look` for pictures), with switches, dials and papers from `control_parts.py`. Labels, lit buttons and book spines are drawn into sheets by `control_sheet.py`, which remembers what it was asked for in `control_sheet.json`. If a sheet is full, delete that file and run both scripts. The consoles stand in an arc worked out by `row()` in `moon_control.py`. A solid box must stay behind the sloping panels, or the switches can't be reached.
- **Trim**: `tools/moon/models/shell.py` makes the coves, kick strips, frames, ports, ducts, trays, tube hoops, lamp housings and the door leaf from the floor's data. Run it again when a room, opening or port moves. `tools/moon/models/airlock.py` makes the hatches and the airlock's lining. Collisions stay in the floor's data.
- **Keep free** for the trim: 0.55 m from a wall above 2.35 m, and 0.12 m of height and 20 mm of depth along the floor.
- `MoonDoors` hangs the station's own leaf on every door once the floor is complete, and `housings()` in `moon_base.py` puts a housing around every ceiling light.

## Changing an area

- `tools/floors/moon_<area>.py` has `PROPS`, `place()` and `VIEWS` (see `moon_base.py`). Edit the Python, never the JSON it writes. Ids on the floor start with the area's name, kinds of prop with `moon_<area>_`. An area may add walls of its own inside its rooms.
- Scripts are `game/props/moon/<area>_*.gd`, classes `Moon<Area>...`. Words are in `data/documents/moon_<area>.json` and `data/voices/moon_<area>.json`, sounds `moon_<area>_*.ogg` from `tools/audio/moon_<area>.py`, pictures `art/textures/moon_<area>/` from `tools/assets/moon_<area>.py`, tests in `tests/test_moon_<area>.gd`, based on `MoonSuite`. `tests/test_moon.gd` covers the shell.
- Everything with an obvious use works. Every seat can be sat on, every door, lid, tap, switch and lamp does something.
- Keep the way clear between the doors of a room, 1.2 m in front of each, and x -1.2..1.2 from the elevator to the airlock.
- The time is Houston's, just after 10 PM. Use American English and keep player text short.
