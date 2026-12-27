# The secret lab

Level 51, floor id `secret_lab`. The elevator opens on a dull government office, **Weights and Measures, Annex**. Behind its filing cabinet is a laboratory that has kept a flying saucer since 1947 and does not officially exist.

## Look

A Cold War laboratory in November 1962: **sand and ivory enamel, brushed aluminum, waxed vinyl tile and bare concrete under even fluorescent light.** Everything is government issue, tidy, labeled, and built by people with a budget and nobody to show it to. There are no windows.

- **Magenta and yellow** are the warning colors (as on real American radiation signs of the time) and the only strong ones. Use them for warnings, stripes, tags and rails, never for decoration.
- **Pale violet light** belongs to the craft and what came with it. Nothing people made gives it off. It should be rare enough to notice.
- Take materials, paint and light colors from `tools/floors/lab_kit.py`. `FLOOR`, `WALL`, `CONCRETE` and `APRON` are fixed to the world, so use plain paint on anything that moves.
- Fonts: `typed` for paperwork and labels, `sign` and `sign_light` for stencils and door signs, `hand` for ink, `terminal` for tubes. Engraved plates are dark letters on aluminum or ivory on dark.
- It must not look like its neighbors: the security floor is pale green plaster and black iron, the basement's shelter is green block, the white room is a white void. Here it is warm sand, clean and bright.
- Real lamps (`lamp`) cost speed: at most two small ones an area, without shadows. All other light goes in the floor's data (`lights`), and is baked. Glowing paint costs nothing.
- Matt also plays on a laptop with integrated graphics (Intel UHD). No `SubViewport` that draws the scene again, no screen or depth texture, no full-screen see-through layers, few see-through sheets, no mirrors. Merge small parts (`"merge": true`), share meshes, use `MultiMesh` for many of one thing, and do nothing in `_process` while nobody is near or using it. The whole floor should stay under about 700,000 triangles: aim for 60,000 an area.

## Tone and story

The mood is Skyrise's: quiet, and a little uneasy underneath. No people, no enemies, no gore, no way to fail. Nothing alive is hurt or kept against its will.

The craft (always "the Article" on paper) came down in 1947, undamaged, with its hatch open and nobody in it. **Project Porchlight** is the fifteen-year plan to be ready for whoever owns it to come back.

**The Visitor.** The staff concluded that whoever comes back will arrive alone, by elevator, will not speak and will pick things up. So the rooms were left lit, stocked and unlocked, and on November 15, 1962, everyone went home. The player is the Visitor. The game never says so and never hints at it: nothing addresses the player as the Visitor, and nobody remarks on what the player does. A plain sheet that lists what was used and when is as far as it goes.

**Facts that several areas state.** The craft arrived on July 19, 1947, 5,598 days before the last working day, November 15, 1962. The office is open 9 to 5. The canteen serves breakfast at 6:00, lunch at 11:30 and supper at 5:30. Dell signs as A. Dell.

**Writing.** Matt wants all writing direct and minimalist, in full sentences, and eeriness kept subtle.

- Papers are what a careful government laboratory would really write: dates, readings, procedures, requisitions. Say one plain thing and stop.
- No fragments that imitate casual talk, no punch lines, no aphorisms, no repeated-sentence jokes, no wry asides, no objects described as if they had feelings, no remarks to the reader. Lists, labels and table cells may be fragments, as in any real form.
- Intrigue comes from a fact that doesn't fit, stated without comment, such as a weight that differs between two readings. At most one such fact in a paper, and none in most.
- Voices sound like professionals reading a procedure or a dictated note. They don't react knowingly to the player.
- If a paper or line has nothing to say, remove it.

- People, only ever in paper and voices: **Col. Amos Tull**, in command, stiff and secretly sentimental. **Dr. Lenore Vail**, physics, impatient and brilliant. **Dr. Iwo Halasz**, signals, a listener. **Dr. June Okafor**, life sciences, kind to everything. **Pete Rourke**, hangar crew chief. **Edith Crane**, front office, who truly loves weights and measures. **Sgt. Dell**, the guard, and cook.
- **Ivy** turns up on other floors and is never explained. Her one trace here is a signature on the sign-in sheet in the `files` area. Add no more.
- The real place that this resembles is never named. Neither are real people, agencies or cases, except on real vintage posters and photographs. Use nothing from any film, show or game: no famous greys, tunes or props.
- New writing is short, plain American English. Player text is short.

**The clearance card.** Each area's main thing stamps the visitor's card once: `SecretLab.stamp(self, "weights")`. The ids are in `SecretLab.STAMPS`. Nothing is scored. With all eight, a drawer in the colonel's office opens (`is_cleared()`, `stamped`).

`SecretLab.of(node)` also has `memory`, which is saved, `tell` and `news` for word between areas, and `is_watched` and `when_unseen` for changes nobody may see. It is null in a test of one prop, so check. The news:

| News | From | About |
|---|---|---|
| `field` | hangar | `{"on": bool}`, the lifting field under the craft. The craft hums, glows and lightens |
| `door_wanted` | saucer, hangar | `{"open": bool}`, asks for the hangar doors |
| `door` | hangar | `{"open": bool}`, the hangar doors have finished opening or shutting |
| `flight` | saucer | `{"away": bool}`, the craft has left or is back |
| `sample` | physics | `{"power": 0.0 to 1.0}`, how hard the test cell is running |
| `signal` | signals | `{"sent": bool}`, a message came in or went out |
| `alarm` | front | `{"on": bool}`, the test alarm |

## Plan

Coordinates are `[x, z]`: +x east, +z south. The elevator is at `[0, 0]` and opens south into the office. Rooms are 3.5 m high unless noted.

| Room | Rect (west, north, east, south) | Ways in |
|---|---|---|
| `office` (2.9 high) | -4.5, 1.3, 4.5, 7.3 | Elevator. West wall: a gap at z 5.5, 1.1 wide and 2.15 high, that the false cabinet fills |
| `airlock` (3.0) | -9.5, 1.3, -4.5, 7.3 | The cabinet. Door north at x -7 |
| `west_passage` (3.0) | -20, -2.2, -2, 1.3 | Wide gap north to the hangar at x -9 (4.4 wide). Door south to signals at x -14.5 |
| `east_passage` (3.0) | 2, -2.2, 20, 1.3 | Gap north to the hangar at x 3. Doors to physics at x 12.5, canteen at x 6.8, life sciences at x 13.5 |
| `hangar` (7.2) | -20, -15, 4, -2.2 | The gaps above, a door in the east wall at z -3.7. Bay doors in the north wall, x -14.7 to -3.3, 6.2 high |
| control gallery | 0.2, -14.85, 3.95, -5.6 at height 3.0 | Stairs along the north wall, foot at x -3.1, z -14.1, climbing east. Its steelwork is `lab_hangar_steelwork` |
| `physics` | 4, -8, 20, -2.2 | Doors north to the centrifuge at x 10.4 and the test cell at x 14.6, with windows at x 6.6 and x 17.6 |
| `centrifuge` | 4, -15, 12.5, -8 | From physics |
| `test_cell` | 12.5, -15, 20, -8 | From physics |
| `signals` | -20, 1.3, -9.5, 9.3 | West passage. Door south to the crates at x -12 |
| `crates` | -20, 9.3, -9.5, 15 | Signals. Door east to the briefing room at z 12.5 |
| `briefing` | -9.5, 7.3, -1.5, 15 | Crates. Door east to observation at z 8.6 |
| `observation` (2.8) | -1.5, 7.3, 4.5, 10.3 | Briefing. Door south to interview at x 3.7. One-way glass at x -0.2 to 1.8 |
| `interview` (2.8) | -1.5, 10.3, 4.5, 15 | Observation |
| `colonel` (3.0) | 4.5, 7.3, 9, 15 | Observation at z 8.6. Door north to the canteen at x 6.5 |
| `canteen` (3.0) | 4.5, 1.3, 9, 7.3 | East passage, colonel, and life sciences at z 5.9 |
| `life` | 9, 1.3, 20, 9 | East passage, canteen. Door south to specimens at x 12 and a window at x 14.7 to 17.7 |
| `specimens` | 9, 9, 20, 15 | Life sciences |

The craft stands in the hangar with its middle at `[-9, -8.6]`: 9.6 m across, on three legs, its hatch and ramp toward the south (+z), the way people arrive. Keep 1.2 m clear all round it, and nothing but the craft within 5 m of its middle. Keep the way from the passage gap to the ramp clear, and the space inside the bay doors.

The hangar's things are sculpted by `tools/secret_lab/hangar_models.py`: `lab_hangar.glb` holds what stands still, placed by `lab_hangar.py`, and `lab_hangar_moving.glb` what the scripts move, hung with `LabHangarKit.model`. End no name there in `wheel` or another word that Godot turns into a node of its own kind. When something big moves, change `TAKEN` in `hangar_crane.gd` and the homes in `hangar_loose.gd` with it.

Leave 1.3 m clear in front of the elevator, 1 m on both sides of every door and gap, and 1.2 m along the passages. At least 40% of every room must stay walkable.

## Areas

Each has one owner file, `tools/floors/lab_<area>.py`.

| Area | Where | What it holds | Stamp |
|---|---|---|---|
| `front` | office, airlock, both passages | The cover office, where weighing things is a real job: balances, a set of brass weights, a yardstick of record, a counter bell, forms, Miss Crane's desk. The false cabinet, slightly ajar with light behind it, which opens by itself if nobody tries it. Decontamination: a shower of air and light, suits to put on, the clearance card and its board of eight lamps, the test alarm. The passages: colored lines on the floor that lead to each room, wall telephones that reach the staff's recorded voices, lockers, a drinking fountain, a public address system, door signs | `weights` |
| `hangar` | hangar, gallery | The bay doors, floodlights, the lifting field and its consoles in the gallery, things on the floor that rise when it is on, a crane to drive, workbenches where the scrap heals after it is cut, a tow tractor to sit in, a rolling work stand, tool chests, a floor scale, a surveyor's transit, tape round the craft, the flight recorder's plot, the front porch the crew built under the gallery | `field` |
| `saucer` | the craft at -9, -8.6, and the city | The craft inside and out: hatch, ramp, a room that is a little too large, a seat that fits, controls that answer to hands. **Flying it out over Manhattan** and back is the floor's main activity | `flight` |
| `physics` | physics, centrifuge, test_cell | Ride the centrifuge. Raise the sample's power in the test cell until things in there float and fall sideways. A cloud chamber, a wind tunnel with smoke over a model of the craft, a great spark generator, pendulums, magnets and a gyroscope, a spectroscope, a Geiger counter to carry, blackboards, an element that isn't on the periodic table on the wall | `spin` |
| `signals` | signals | The receiver: turn the dish, find the signal among the noise, decode its picture, write an answer and send it. A room-sized computer with tapes and punched cards that runs, chart recorders, oscilloscopes, a teleprinter, headphones, a tape library, Dr. Halasz's dictation, a star map | `signal` |
| `life` | life, specimens | Specimen 9, which is glad to be fed. A glove box, a microscope, an X-ray light box, seeds that grow into something that turns toward you when you look away, a scale and height chart for staff and for Specimen 9, incubators, tanks, a garden under lamps | `life` |
| `files` | crates, briefing, colonel | A film projector with the Annex's own film, slides, rows of briefing chairs, the map of sightings with pins and string, a warehouse of numbered crates to open with a crowbar, stencils to mark crates with, the colonel's desk with its red telephone, safe and the drawer that opens last | `film` |
| `talks` | observation, interview, canteen | The interview: sit down and be asked questions by a recorded voice, answer or don't, on the record, with a polygraph and a tape machine. Then hear it from the other side of the glass. The canteen: coffee, pie, soup, a radio, Sgt. Dell's menu for a guest whose tastes are not known, taste samples to mark, a vending machine, a chess game by mail | `interview` |
| `prints` | the walls | Real vintage posters and photographs (see below), clocks, notice boards, a page-a-day calendar and room signs | |

The furniture and equipment of `life` and `talks` are sculpted: `tools/secret_lab/life_models.py` and `talks_models.py` write `art/models/lab_life/` and `lab_talks/`, with shapes from `room_kit.py`. The layouts place them with `shown("name")` and a `hit` for each solid. Parts that move are models of their own, which the scripts take with `LabLife.model` and `LabTalksKit.model`. The sand in Specimen 9's home follows `SAND_SPOTS` in `life_models.py`.

In the canteen the counter, refrigerator and vending machine stand along the west wall, the card table in the northeast corner and the cart of samples in the southeast. In the interview room the other chairs stand in a row along the south wall, each under its card.

## Pictures

Matt wants **real vintage posters**, not invented ones. `lab_prints_poster` shows any from `data/secret_lab/prints.json`: American government posters on security and safety from the 1940s to 60s, and photographs of the time (disc aircraft that were really built, radio telescopes, test ranges). All are works of the US government or otherwise public domain or CC0, each with its source in `docs/assets.csv`. Only the `prints` area hangs them, by the list `HUNG` in `lab_prints.py`. Other areas make their own diagrams, maps and labels.

## Changing an area

- `tools/floors/lab_<area>.py` has `PROPS`, `place()` and `VIEWS` (see `secret_lab.py`). Edit the Python, never the JSON it writes. Ids on the floor start with `<area>_`, kinds of prop with `lab_<area>_`.
- The furniture of the offices, airlock, passages and crate store is modeled by `tools/secret_lab/office_front.py` and `office_files.py` (`--look FILE.jpg NAME` draws one). In the layouts `thing("counter")` from `tools/floors/office_furniture.py` places a piece, and in scripts `LabFrontKit.model("file_face")` gives the mesh of a part that moves.
- Scripts are `game/props/secret_lab/<area>_*.gd` with classes `Lab<Area>...`. Documents are in `data/documents/lab_<area>.json`, voices in `data/voices/lab_<area>.json`, other data in `data/secret_lab/`. Sounds are `lab_<area>_*.ogg` (`loop_lab_<area>_*.ogg` if they repeat) from `tools/audio/lab_<area>.py`, pictures come from `tools/assets/lab_<area>.py` into `art/textures/lab_<area>/`, and tests are `tests/test_lab_<area>.gd`, based on `LabSuite`.
- Everything with an obvious use works. Every seat can be sat on, every door, lid, tap, switch and lamp does something. Papers can be read.
- The machines of `physics` and `signals` are models: `tools/secret_lab/physics_models.py` and `signals_models.py` make them with Blender, from the parts in `machine_parts.py`, into `art/models/lab_physics/` and `art/models/lab_signals/`. `NAME --look DIR` makes one and pictures it. Dials, knobs, lamps, reels and paper are put on by the scripts, so a panel's place in the model must follow the script's.
- In the physics laboratory the spark generator stands in the middle of the east half and is worked from its south side. Its two signs hang on plates in its rail (`guard()` in `lab_physics.py`). In signals the operator's desk stands before the computer and faces north, and the light table is under the blackboard.
- An area may add walls and rails of its own inside its rooms. The shell is in `secret_lab.py`.
