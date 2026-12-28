# Working on Skyrise

Read [docs/design.md](docs/design.md) first. The game is Godot 4.7, Forward+, in typed GDScript.

Step-by-step instructions for common jobs are skills in `.claude/skills/`: `cloud` (set up a machine without a graphics card), `add-floor`, `add-prop`, `add-art`, `check-work`, `land-changes`, `dev-notes`, `bake-and-bench` and `work-in-a-copy`. Use the one that fits before starting, and correct it when it turns out wrong.

## Rules

- **This repository is public.** Only assets that may be redistributed (CC0, or fonts under an open licence) and our own work go in it. Add a line to `docs/assets.csv` in the same commit as any asset. Never add Fab, Megascans or other restricted files.
- Never copy or clone the whole project by hand. `scripts/copy get NAME` gives a job its own copy, and `scripts/copy done NAME` ends it once its work is pushed. Copies once filled the disk. See the `work-in-a-copy` skill. When a script says the disk is too full, stop and do what it says.
- Matt plays and approves each milestone before the next one starts.
- The target is dellpc: GTX 1660 Ti (6 GB, no ray tracing hardware), Core i7-9750H. High must hold 60 fps at 1080p.
- Story can add things. It must never block a floor, an elevator stop or an activity. Only the finale does (see The Divine Comedy), because Matt asked for it.
- Posters are real vintage ones wherever a public domain one fits (Matt asked for this). `tools/assets/vintage_posters.py` fetches them and puts them into the floors' pictures; run it again after any tool that redraws one of those pictures. A poster is invented only when it belongs to a floor's own story. Other brands and games are invented.
- Player text uses American English and stays short.
- Writing in the game is direct and minimalist, in full sentences. Matt's words: "Avoid the constant sentence fragments that aim to mimic a "casual" writing/conversation style. Make all writing direct and minimalist. Let the intrigue come from the situation, not the writing. "Show dont tell"". This covers everything read or heard: documents, voices, signs, prompts, mail and magazines.
- Eeriness is subtle. Matt's words: "in general I want the eeriness to be subtle. A lot of it is very heavy-handed and obvious." Read [docs/writing.md](docs/writing.md) before writing any text or adding anything strange. It has examples.

## Dev notes

Matt plays in dev mode and leaves notes on things in the game. At the start of any work here, run `scripts/notes`.

- Each note gives Matt's words, the thing pointed at, the data line or script it comes from, and two pictures. Look at the pictures: `marked.jpg` outlines the thing.
- The outline is where Matt pointed, and the words may be about something beside it.
- After a change, `scripts/shots --note=ID` takes the same view again. Compare it with `clean.jpg`.
- Then close it with `scripts/notes done ID "what changed"`.
- Notes live in `dev_notes/` and sync through the private repository `matt-azar/skyrise-notes`, so `scripts/notes` shows those from every computer Matt plays on. Never commit them here: this repository is public.
- Everything only dev mode needs goes in `game/dev/`, loaded by name through `Game._add_tool`, so an export can leave the folder out.

## Floors

- Edit `data/floors/*.json`, `data/props.json` or `data/building.json`, then run `scripts/generate`. Commit the data and the generated scenes together.
- `scripts/generate` builds only what changed, which takes a few seconds. The second line of each scene says what it was built from, so this works the same on every computer and on a fresh clone. `--floor=lobby` looks at one floor and its props, but run it without that before committing.
- After changing how `tools/floor_generator.gd`, `Blocks` or `Shapes` build things, run `scripts/generate --fresh --check`, which builds everything again and takes a few minutes. If it lists scenes, raise `VERSION` in the generator and run `scripts/generate`.
- If git shows a conflict in a generated scene, take either side and run `scripts/generate`.
- Never edit `generated.tscn` or anything in `game/props/generated/`. Hand edits go in `floors/<id>/floor.tscn`, which the generator creates once and never writes again.
- Ids become node names. Hand edits and saves refer to them, so renaming one breaks both.
- To replace a grey-box prop with a finished model, give its entry in `data/props.json` a `scene`.
- After changing a floor or `data/props.json`, run `scripts/bake FLOOR` for each floor affected and commit `lit.tscn`, `light.lmbake` and `light.res`. If a `light.exr` is left over, run `scripts/pack_light`. Until then the game warns and shows that floor without baked light. Changing only a material's color doesn't trigger the warning, but the bounced light will be out of date.
- Baked light stays in the public repository for good, so bake a floor once its data is finished. A floor whose `light.res` is over about 15 MB should set `"light_detail"` below 1. Where baking leaves black corners on a dark floor, `"faint_light"` in its data adds a little light everywhere.
- Two boxes of a prop whose surfaces lie in the same plane flicker. Before baking a floor, run `python3 tools/floors/apart.py FLOOR --check`. Without `--check` it moves them a little apart in the JSON. Where a Python layout writes the props, pass `apart=True` to `wprops` instead.
- `scripts/survey FLOOR` lists blocked doorways, doors that hit things, props in walls or in the air, and surfaces in one plane, which flicker, solid shapes that show nothing, and the free space at both ends of each stair (aim for 1.5 m). `--rooms` adds plans and two pictures of every room. Run it on a new or changed floor. What it lists is where to look, not always a fault.
- After moving furniture or shifting parts by millimeters, `tools/keep_light.py --write --moved FLOOR` keeps the baked light instead of baking. The old shadow stays until the next bake. Without `--write` it says what changed.
- Prop shapes in `data/props.json` can be boxes, cylinders or rounded boxes. Give a prop with many small parts `"merge": true` so it draws as one mesh, and `"lods": true` too if its shapes are round or fine, which adds plainer versions for far away. Props made from downloaded models are small scenes in `game/props/`.
- A floor with many props of its own keeps them in `data/props/<floor>.json`, in the same format as `data/props.json`.
- Matt wants real models, not shapes that stand in for them: "Replace the code-built procedural standins with some sort of art model." Food, clothes, crockery, plants, animals and small things on show need a model. `tools/assets/find_model.py` finds free ones and `tools/assets/shape_kit.py` helps make them. `scripts/gallery FLOOR` pictures every prop alone.
- Other shapes are `lathe` (spun outline), `sphere`, `tube` (bar along a path) and `prism` (cut-out outline). A lathe is drawn from one side only: its outline must run upward on the outside, or the shape is inside out. A material can also be plain paint written in place, such as `"#a03020 r0.3 m1 g2"`: roughness, metal and glow.
- Join shapes in a script with `append_from(Shapes.loose(mesh), ...)`. Godot drops turned, bent and cut-out shapes that are joined with boxes in any other way. `tests/test_joined_shapes.gd` looks for that on every floor.
- A script must leave the prop's own boxes where they are, because they carry baked light. To merge what the script made, give it a node of its own first. If the boxes themselves must move, put `"moves": true` in the prop's data, which keeps them out of the bake.
- A prop's `script` adds moving and usable parts to its boxes. In floor data, `set` gives one copy its own exported values.
- A room's `slope` ramps its floor down, for raked seating or a sunken end. Props stand on the ramp by themselves. Walls beside it need a `bottom` below 0.
- A prop's `models` places downloaded models beside its boxes, with `at`, `turn`, `scale` and `only` (one node of the file). The material `"none"` makes a box solid but unseen, for the shape of a model.
- The shape `model` puts one part of a downloaded model (`scene` and `only`) among a prop's boxes, and merges it with them. Parts that share a material are drawn as one, so many small things cost little. `tools/rome/finds.py` packs scans that way, and is worth copying for another floor.
- `tools/floor_kit.py` has short names for writing a floor's data from Python. `tools/assets/get.py` fetches one texture or model and records it.
- A floor can have several storeys. See "Floors with several storeys" below.
- Plan coordinates are `[x, z]` in meters. +x is east, +z is south, and the elevator cab is at `[0, 0]`. Every floor leaves the same elevator opening in its wall at z = 1.3.

## Sculpted models

- `tools/blender/kit.py` makes models with Blender: bevels, spun and cut-out shapes, draped cloth, darkened seams. Its opening comment says how to install Blender as a Python module, and `tools/reststop/models/` has examples. It works in the cloud.
- Color is kept in the points of the mesh, so everything of one roughness draws as one. Round the finishes to a few values.
- Put the model in a prop's `models`, or take its nodes from a script when parts move, and give the prop solid boxes of `"none"` that fit what is seen. A gap that looks wide enough must let the player through, and an edge over about 0.08 m stops them unless it has an unseen slope beside it.

## Floors with several storeys

All storeys are one scene, loaded once. The hotel is the example: a well through four storeys with stairs in it.

- In `data/building.json`, give each storey a stop on consecutive levels, all naming the same floor, with `"storey"` counting from 0. Storeys are 4.0 m apart (8.0 above the lobby). `"lift"` sets another height, such as a mezzanine inside a tall hall.
- In the floor's data, a room, wall, prop or light takes `"storey": 1`. Its heights then count from that storey's floor. Ceilings are at most 3.75, or they show through the floor above, but a wall or room may be taller where nothing is above it.
- Every storey needs its own walls and the elevator opening at z = 1.3.
- `wells` cut the ceilings and floors between two storeys. `stairs` are straight flights, `landings` join flights that turn, and `rails` guard edges. The schema describes each value. Leave the rail out where a flight arrives.
- About 0.19 to 0.22 m of run for each 0.178 m of rise is steep, and 0.28 m is comfortable: 6.2 m of run for a whole storey, 2.8 to 3.2 m for half.
- `"ceiling": "none"` leaves a room open above.
- The elevator comes to whichever storey calls it. `FloorManager.level` follows the player up the stairs, and saves are kept once for the whole floor, under `FloorManager.base`.
- Walls and slabs hide what is behind them on these floors, so closed rooms cost little to draw.
- `tools/floor_kit.py` has `on(storey, ...)`, `well`, `stairs`, `landing` and `rail`.

## Lobby

- Levels 1 and 2. `left_behind` is something from another floor lying about, picked by its `thing` from `LOOKS` in `game/props/lobby/left_behind.gd`. These hints never name a floor, and those of the finale are the faintest.
- `lost_skates` and `night_radio` are hints that are used where they stand. They are lit by probes, not baked. After adding only such things, put the new `Building.bake_key("lobby")` in `lit.tscn` instead of baking.

## 1980s office

- Floor `office80`, levels 26 and 27. Its props are split by area in `data/props/office80*.json`, scripts are in `game/props/office80/`, and words and tables in `data/office80/`, `data/documents/office80_*.json` and `data/voices/`.
- Anything made of paper goes through `Office80Sheets.hold(sheet)`, so every machine can take it. A sheet has the form of an entry in `data/documents`.
- Aisles 1 to 8 each need shelves with bays A and G, because cards name them. A tube run `serves` the letters of the stations beyond its last point.
- `tools/audio/office80_voices.py` records this floor's telephone and tape voices, with real pauses. Don't use `voices.py` for `office80_voice`.
- `tools/assets/office80_*.py` and `tools/office80/` draw its textures.

## Elevator

- `game/core/elevator.gd` is the ride and the cab. `ElevatorPanel` makes a button for every level, the finale's included, a display for typed floor numbers and a "?" button that goes to a floor not visited yet, or to the finale once there are none. Only the "?" goes to new floors: numbers work once any storey of the floor has been visited (`Visited.has_floor`), and in the finale only where `Finale.is_served`. `ElevatorDirectory` draws the tower. All follow `data/building.json`, so a new stop needs nothing else. A floor is listed by its first stop's name, or by its entry under `directory`.
- `ElevatorLook` dresses the doors, frames and cab in steel, bronze and brass lines, and the lobby's and office's other shafts too. `ElevatorSign` shows the level and `ElevatorCall` is the call button, both on the frame of the doorway, because props may stand anywhere beside it. Keep things above a landing's doors over 2.34 m. None of it is baked.
- The player only learns a level's name by going there. Anything that shows the name of a stop takes it from `Visited` (`name_of`, `title_of` or `line_of`), never from `stop.name`. `Visited.whenever(node, show)` calls again when a level is entered. `tests/test_visited.gd` looks for names given away.
- Number keys choose a floor while standing in the cab, unless `Captions` is offering numbered answers.

## City

- `tools/city/fetch.py` downloads building outlines and streets from NYC Open Data into `data/city/`. `scripts/city` turns them into `game/city/generated/blocks.scn`. Both are committed, so neither is needed to play.
- The city is on render layer 2, and its sky light only reaches that layer.
- Run `tools/assets/compress.py FOLDER` on new pictures. Godot imports them uncompressed, which takes four to eight times the memory.
- Then run `tools/assets/sizes.py`, which limits textures sharper than anyone can see: 512 dots a meter on surfaces, 1024 on models. It keeps the files whole, and leaves signs and pictures alone. Before fetching a texture, look in `docs/assets.csv` for its source: if another floor has it, use that copy in your material.
- `tools/assets/fetch.py` downloads the textures, models and sounds listed in `docs/assets.csv`.

## Code

- `game/core/` is the shared machinery, `game/stations/` holds activities, and `game/dev/` holds the picture and benchmark drivers.
- New activities extend `ActivityStation`, or `ScreenStation` if they have an interface on a screen. Don't write separate camera or input handling.
- Things whose state should be remembered join the `persist` group and provide `capture()` and `restore(state)`.
- `Hands.of(player).take(held)` gives the player something to carry. F uses it, Q puts it down, and other things can ask `Hands.has(self, "id")`. `Captions` shows subtitles and numbered answers.
- Every scale shows `Player.POUNDS`, and what the player carries counts nowhere. A telephone rings only to answer something the player did, or once in a save for a step of a story.
- A thing taken from its place and put back uses `game/props/kept_place.gd`, so that no second one is left behind.
- A prop's script extends `Prop`, which makes parts, lamps, sounds and words. `handle("Open", size, at, action)` is something to use, and `station(...)` holds the camera and sends keys to its `pressed` signal. Call `remember()` and write `capture()` and `restore(state)` to keep its state.
- `game/props/` has parts for any floor: `hinged.gd` (cupboards, fridges, ovens), `tap.gd` and `waste_bin.gd`.
- Q held throws what the player carries, and R held turns it before the eyes. `Stuff` guesses from an item's title what it is made of, which decides its sound, bounce, rolling and breaking. Set `made_of` where the title misleads, and `precious` on anything glass that can't be fetched again. Set `own_throw` where F already throws it, so that Q does the same. A thrown thing also works bells and switches (`Interactable.KNOCKED`), and loose things are in the group `loose_things`.
- After adding only props with `"moves": true` to a baked floor, run `tools/rekey.py FLOOR` instead of baking. It checks that nothing in the baked light changed.
- `Hands` items with `data["water"]` can be filled at a tap.
- Floors come in one prop at a time while the elevator moves. In `_ready`, don't look for props beside you; use `FloorManager.when_complete(action)`. A long `_ready` calls `await FloorManager.breathe(self)` between its parts, or does work that needs no scene tree in `prepare()`, which runs on the reading thread. Never put a `Label3D` or `Sprite3D` in a scene file, or make one in `_init` or `prepare()`: use `SignWords` there, because those two draw themselves from the main thread while the reading thread still builds them, and that crashes the game. Where the player walks from one floor to another, give `load_floor` its `underfoot`: it swaps what the player is shut in within one frame and brings the rest in behind it, so nothing may open or be seen through until `is_complete`.
- On Medium and Low, `LampLight` (`game/core/lamp_light.gd`) lights whatever the bake left out from a grid, and the floor's baked lamps aren't drawn. If a script switches or dims lamps from the floor's data, add the floor to its `SWITCHED`. Make big loose things in patches of a few meters: one longer than `lamps_from` in `Settings.GRAPHICS` keeps every lamp near it.
- Never `preload` a scene or a model (`.tscn`, `.glb`, `.gltf`) in a script, or `load` one into a static variable where it is declared. Godot compiles one script at a time, and one that waits there for a file another thread is reading can hold up both forever, so the floor never arrives. Keep the path in a constant, `load` it in `_ready`, `prepare()` or another function, and add it to the floor's list in `data/loads.json`, which reads it ahead. `tests/test_data.gd` checks this. Shaders, scripts, pictures and sounds can be preloaded.
- Set a material up fully before giving it to a mesh, and read meshes with `Shapes.arrays_of()` or `Shapes.loose()`. Asking the card, or compiling a shader twice, holds up a frame. `scripts/bench --rides 22` measures the longest frame of a ride; run `scripts/bench --loads` when props load new things (`scripts/bench --loads -10` does one floor, also in the finale). Keep shaders in `.gdshader` files, as code inside a script can't be made ready ahead.
- A mesh to stand on (`ConcavePolygonShape3D`) takes about 1 ms for each 1000 triangles when it first becomes solid. `FloorManager._make_solid` does that before the floor wakes, one shape in a frame, so cut a large one into shapes of 10,000 triangles under one body, as `FinaleGround` does.
- To read a floor's or a prop's scene on Godot's threads, use `QuickScenes.ask` and `take`, not `load_threaded_request`, which can read a file twice at once.
- Give a sun or skylight of your own `sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY`. Otherwise it is part of the sky, and Godot draws the sky's light again for every room's reflection, which holds up a frame by about 50 ms on Intel graphics. `tests/test_data.gd` checks that `sky_mode` is set.
- Give a `SubViewport` that films the building `SecondView.like_the_screen(view)`. With other smoothing than the screen's, its first picture waits while everything in sight is made ready again. Draw it only while somebody can see it. A mirror that draws again and again takes `SecondView.mirror(view)` instead, which follows the graphics setting and leaves out what walls hide, and it stops while `SecondView.is_in_view` is false. Give any other `SubViewport` that starts with `UPDATE_DISABLED` `SecondView.start_dark(view)`, or it shows leftovers of the card's memory until its first picture. `tests/test_data.gd` checks both.
- A `VisibleOnScreenNotifier3D` tells only when something comes on screen, and it does so through walls and from any distance. A script that stops itself must keep going while `is_on_screen()`, or it never wakes when the player walks up.
- `game/start.gd` is the loading screen. It must not name the game's larger classes, or Godot reads them all before drawing it. Behind it the 3D view is off until `Game._look_around` draws the first view on every side. `scripts/bench --startup [LEVEL]` measures starting.
- `QuickScenes` reads generated scenes from binary copies in `.godot/quick_scenes`, some 20 times as fast as the text. A copy is named after its text, so it can't be out of date. The game makes a floor's copies as it first loads it, and `scripts/quicken` makes all that are missing (`./play` runs it in the background). `scripts/quicken --check` compares every copy with its text. Never commit copies.
- Close the game with `Game.quit()`, never `get_tree().quit()`. Godot can wait forever if shaders or files are still queued, so `quit` lets that work run out first.
- `Lettering` names the fonts in `art/fonts/`. Use them for signs, not for the game's own interface.
- Give every variable, argument and return value a type. Tabs for indentation.

- Matt wants everything with an obvious use to work. Give a box prop places to sit with a `"seats"` list in its data, and a downloaded model a `Seat` node in its scene. Seated players can still use whatever is in reach.
- A station's camera follows its `view` while in use, and `field_of_view` can zoom it. Its `hint` shows for a few seconds along the bottom of the screen.

## Computers

- Every desk computer runs SkyOS (`game/skyos/`). A program is one script in `game/skyos/programs/` and one entry in `data/skyos/programs.json`. Mail, files and photos are in `data/skyos/`.
- `data/skyos/profiles.json` says whose computer each is, by floor and node name, such as `office/FrontComputer`.
- A `security_camera` prop with a `feed` name shows up on the lobby's security desk.

## Sound

- `Sounds.play(node, "door_open")` plays a file from `art/sounds/` with the echo of the room. Names starting with `loop_` repeat.
- `game/core/ambience.gd` plays the vents, the city and footsteps on every floor, from the floor's rooms. Add new soft floor materials to its `SOFT_FLOORS`.
- `tools/assets/fetch.py` lists where each recording comes from and how it is cut.

- `tools/audio/sounds.py` makes the sounds that aren't recordings. Add a function named after the file. SkyOS, the kitchen and the office machines keep theirs beside their scripts.

## Voices and notes

- `Voice.add_to(node).speak("food_court/order_58")` says a line from `data/voices/<file>.json` with a subtitle. `tools/audio/voices.py` records new and changed lines with a free synthetic voice. Commit `art/voices/` with the data. A line without a recording still shows its subtitle.
- Letters, signs and forms are in `data/documents/<file>.json`. Put the prop kind `document` on a floor with `"set": {"text": "food_court/inspection"}`, and `standing` for one on a wall. Styles and blocks are at the top of `game/stations/document_page.gd`.

- `game/music/upright_piano.tscn` (a player piano) and `grand_piano.tscn` can be played from the keyboard or left to play their rolls. `Piano.near(node).play_roll("prelude_in_c")` starts one. `tools/music/rolls.py` writes the rolls, and only public domain works go in it.

## Magazines

- The words are in `data/magazines/<id>.json`, one list of blocks for each page. Pages come in pairs. `game/stations/magazine_art.gd` draws the pictures.
- For a new one, add the file, a `game/stations/magazine_<id>.tscn` with its `issue`, a prop in `data/props.json` and a place on a floor.

## Museum

- Levels 6 and 7. Each gallery has its own files: `game/props/museum/<gallery>/`, and `museum_<gallery>.json` in `data/props`, `data/documents` and `data/voices`. Its props' ids on the floor start with the gallery's name.
- `museum_plaque_wall` and `museum_plaque_stand` show a document and a button for the audio guide. A voice line with a two-digit `"stop"` can be dialed anywhere while wearing the guide (`MuseumGuide`).
- `museum_print` is a framed picture. `"set": {"picture": "rhinoceros"}` names one from `tools/museum/prints.py`, which fetches the prints, writes their captions and packs them into sheets. `tools/museum/posters.py` paints the exhibition posters.
- `tools/assets/scan.py` fetches Smithsonian scans, CC0 only. Sounds are made in `tools/audio/museum/`, and painted pictures in `tools/museum/`.

## Aquarium

- Levels 4 and 5. Read `docs/aquarium.md` before changing it. A prop with `game/props/aquarium/tank.gd` becomes the tank in `data/aquarium/tanks.json` that its `tank_id` names, and everything in the water uses a material from `tank.wet()`.
- Framed pictures and posters are `aq_print`. `tools/aquarium/prints.py` makes the sheet they come from.

## Hotel

- Levels 22 to 25, one floor with four storeys. Everything's id starts with its area: `hall`, `bar`, `dining`, `kitchen`, `phones`, `library`, `ballroom`, `common` (galleries and corridors), `rooms` (furniture), `stories` (what the guests left) and `odd` (2508 and 2513). Sounds are made in `tools/audio/hotel_<area>.py`.
- `Hotel.of(node)` joins the areas: guests, locks and keys, `memory`, and `tell(&"bell")` for news others can listen to through `news`. The guests are in `data/hotel.json`.
- Things there change only unwatched. Use `HotelBehindBack.whenever(...)` or `Hotel.is_watched(at)`.
- Paintings are `hotel_painting` with a `work` from `data/hotel_paintings.json`. `tools/assets/hotel_paintings.py` fetches them from museums.
- Every room has a telephone, `hotel_telephone` with its `extension`. The news `ring` with `to` and `say` makes one ring.

## Basement

- Levels -1 to -9 (B1 to B9), six floors whose ids start with `basement_`. Read `docs/basement.md` first.
- `tools/floors/basement_<section>.py` lays out each section, using `basement_kit.py`. Edit those, not the JSON, then run `scripts/generate`. Scripts are in `game/props/basement/<section>/`.
- Sections are swapped while the player is in a closed stairwell (`BasementStair`), which must stand at the same place in both. Only the stairwell is swapped at once. The rest comes in over the next second, and the door waits for it. Keep the space behind those doors free.
- Things that run on power ask `Basement.of(self).power()` and listen to `power_changed`.
- `Building.stops_above_ground()` is for anything that draws the tower. There is no level 0.
- Garage: cars come from `tools/garage/cars.py`. A `GarageCar` that `drives` needs free space on its +X side, and handling is in `motion.gd`. `garage_keep_clear` patches tow cars left at doors, so give any new door one. Bay numbers must match `key_board`'s `bays`.
- Freight: finds, claims and orders are in `data/basement_freight/`. `FreightFloor` fills shelves only near the player, on other threads, which may not wait for the main one, and aisle 12 repeats every 8 bays. Vehicles stay out of `KEEP_CLEAR` in `vehicle.gd`.
- Everything in the lost and found is shaped by `tools/assets/freight_finds.py`, which packs it all into `art/models/freight_finds/`. The size a thing takes on a shelf is in `FreightThings.ROOM`. Saves name things by their place, so don't change those numbers.
- `tools/assets/basement_things.py` makes the small models of the basement and the security floor: coats, bedding, tins, tools, lanterns. `thing("mug_blue", x, y, z)` in `basement_kit.py` places one.
- Machine halls: `PlantWorks.of(node)` holds generator speed, steam and the hall-by-hall lights. Workshop machines ask `PlantLineShaft.turning(self)`. `PlantSqueak.ALL` must match the number of dry bearings. `PlantStoker.of(node).add(tons)` sends coal to all five boilers.
- Vault: box stories are in `data/basement_vault/boxes.json`. Each needs one `vault_key` on the floor and its number in a `vault_boxes` wall. `VaultDynamo` lights the shelter apart from the building's power. `vault_gadget` makes a small thing usable.
- Subway: the track's path is in both `basement_subway_kit.py` and `line.gd`, so change them together. Only scripts use the `subway_car_*` props, so run the whole `scripts/generate` after changing the car. Straight stairs are all in `FLIGHTS` in `basement_subway_shapes.py`, and `tests/test_basement_subway_places.gd` walks them. `tools/subway/models.py` makes the sculpted models and `model.json` for the company's model.
- Waterworks: `deep_waters` must stay the first prop. `DeepWaters.of(node)` holds levels, gates and ripples, from `data/basement/deep_waters.json`, which the layout script writes.

## Arcade

- To add a machine, add it to `data/arcade.json`, copy a scene in `game/props/arcade/`, and give it an entry in `data/props.json`.
- A new game extends `ArcadeGame` and lives in `game/arcade/games/`. Override `_setup`, `_start`, `_tick` and `_paint`. It ticks 60 times a second, reads `stick`, `fire` and the rest instead of `Input`, and draws in its own dots.
- Sprites are rows of letters (`PixelArt`), words use `PixelFont`, and sounds are arithmetic (`ArcadeSound`), so games need no asset files.
- CHIP-8 programs must be CC0. Each needs a line in `docs/assets.csv` and its author on the title page.
- `tools/arcade/art.py` paints the posters, box art, cartridge labels and signs. `ArcadeArt.panel("poster/moth_hour", height)` shows one, and the prop `arcade_poster` hangs a framed one. The collector's things are in `game/props/arcade/decor/`, with their facts in `data/arcade_decor.json`.

## Theater

- Everything in `game/theater/` finds the auditorium through `Theater.of(node)`, which holds the reel, lamp, motor, focus, curtain and house lights and emits `changed`.
- To add a film, check the rights of the exact print, add it to `tools/theater/films.py` and run that. It writes the Theora file, a sheet of stills and `data/theater/films.json`. Then add its id to the reel rack in `data/floors/theater.json`, its music to `Theater.MUSIC` and its rows to `docs/assets.csv`.
- A film too big for the repository is a release file (tag `films-1`) with its `url`, size and `sha256` in `data/theater/films.json`. The feature locker downloads it once to `user://films/`.
- The projector's lens, the screen and the balcony rail are lined up so the beam clears the rail. People standing in it throw a shadow (`Theater.shade`).
- Render layer 6 (`Theater.ONLY_ON_FILM`) is seen by cameras, such as the photo booth's, and never by the player.
- A new noise for the foley room is a `foley_maker` with a sound from `art/sounds/`. Whatever is recorded there plays with The Haunted House.
- For another poster, add it to `tools/assets/vintage_posters.json` and to the films in `vintage_posters.py`, run that, add its caption to `data/theater/posters.json`, then hang a `poster_case` with that `film`. Lobby cards, portraits, photographs, display cases and the clock are the `decor_*` props. `tools/theater/decor.py` makes their pictures.
- `tools/theater/sounds.py`, `patterns.py` and `flipbooks.py` make the theater's sounds, wallpaper, carpet and flip books.

## Bowling

- `tools/floors/bowling_floor.py` lays out levels 8 and 9, and `bowling_lanes.py`, `_tables.py`, `_bar.py`, `_music.py`, `_concourse.py` and `_decor.py` write the props. Edit those, not the JSON, then run `scripts/generate`. Scripts are in `game/props/bowling/`.
- The lane hall's floor drops 0.16 m past the foul line to make room for the gutters. Lanes stand at the foul line, 1.75 m apart, lane 1 to the west.
- Lights that follow the shoe counter's switches join `bowling_cosmic`, `bowling_mirror_ball` or `bowling_sign`.
- Jukebox records are in `data/bowling_records.json`. Both the tune and the recording must be public domain or CC0.

## Penthouse

- Closed: the finale has its levels. Its props still furnish Limbo's castle (B10) and other floors, so its floor and tests stay in the repository. Edit `data/floors/penthouse.json` and `data/props/penthouse_<area>.json`. Scripts are in `game/props/penthouse/`, and the tests start with `enter("Prop")` from `tests/penthouse_suite.gd`.
- Pictures are `salon_picture` with a `texture`, `title`, `width` and `height`. The museum pictures come from `tools/assets/penthouse_collection.py`, CC0 only.

## TV studio

- Vesper Television is one floor, `tv_studio`, on levels 45 and 46. Its props are in `data/props/tv_*.json`, one file for each group of rooms, and its scripts in `game/props/tv_studio/`.
- `TvNet.of(self)` is the station's wiring: `add_camera` and `add_picture` make sources, `cut` and `take` choose what is on air, and `TvScreen.make("cam1", size)` shows one. "program" and "preview" are sources too.
- A camera draws the scene again, so only cameras on a screen in view are drawn, one in each frame. Don't add another 3D `SubViewport`: the makeup mirrors are the one exception.
- Studio A's show lights are script lamps worked by the lighting desk. Keep the baked ones there low, or the desk can't darken the set.

## Mall

- Levels 14 to 17, one floor with four storeys. The food court is the bottom one. Scripts are in `game/props/mall/<area>/`, with `mall_<area>.json` in `data/props`, `data/documents` and `data/voices`. The food court keeps its own names (`food_*`, `game/props/food_court/`).
- The areas are `west15`, `east15` and `beds` on 15, `west16`, `east16` and `magic` on 16 and `golf` and `video` on 17.
- An `escalator` carries whoever stands on it. Footsteps leave out the speed of whatever the player stands on.
- The food court was on level 3. `"moved"` in `data/building.json` sends old saves and dev notes to its new place. Add a line there whenever a floor changes level or name.
- The time is about 2000: silver, aqua and orange plastic, chrome letters and new pop in the halls (`tools/audio/mall/halls.py`), over older plum and teal stores.
- `tools/mall/` draws the posters and pictures, and `tools/audio/mall/` makes the sounds.

## Radio station

- Level 52. `python3 tools/floors/radio/build.py` writes the floor, its props and its views, then runs `scripts/generate`. Edit the parts beside it, one file for each room, not the JSON. Scripts are in `game/props/radio/`.
- Everything heard on the station goes through `RadioAir.on(node)`: `play` or `say` on a channel, which the desk's faders and switches carry to the monitor nearest the player. It emits `aired`, `carrier_changed` and `desk_changed`.
- `tools/audio/radio.py` makes the sounds and `radio_music.py` the albums. Real records must be out of copyright, with a line in `docs/assets.csv`.
- Posters and stickers are `radio_print`, drawn by `tools/floors/radio/prints.py`.

## Athletic club

- Levels 18 to 20, floor `gym`. `python3 tools/floors/gym_floor.py` lays it out from the `gym_<area>.py` files beside it: `reception`, `graphics` (paint, signs and prints), `pool`, `court`, `baths`, `training` (weights, cardio and the track), `hall` (climbing and gymnastics) and `ring` (boxing and the studio). Edit those, not the JSON, then run `scripts/generate`. Scripts are in `game/props/gym/`.
- Each area has a stripe color, in `gym_kit.py` and `GymClub`. `GymClub.post(self, "free_throws", value)` hands a result to the record board, whose list is `data/gym/records.json`, and `GymClub.tell` sends news to the group `gym_listeners`.
- `Water` (`game/core/water.gd`) makes any volume swimmable. The pool's basin hangs into level 18, with windows into it.
- A static function that returns its own class can leak scripts at exit. See `ring_lights.gd`.

## Amusement park

- Levels 35 to 38, floor `amusement_park`, "Cloud Pier". Read `docs/amusement_park.md` before changing it: it is run down, but every ride works.
- `python3 tools/floors/amusement_park.py` puts the floor together from `tools/floors/pier_<area>.py`, one file for each area. Edit those, not the JSON, then run `scripts/generate`. It also writes the floor's views.
- Scripts are in `game/props/pier/`. Rides and games go through `Pier`: `Pier.punch(self, "wheel")` marks the ride card and `Pier.pay(self, "water_race", 4)` gives prize tickets. A ride's seat is a `PierSeat`, which can be left at any moment.

## The Pequod

- The Moby-Dick floor, `moby_dick`, levels 53 to 56. Read `docs/moby_dick.md` before changing it.
- `python3 tools/floors/moby_dick.py` puts it together from `moby_<area>.py` beside it: `ship`, `works`, `masthead`, `chase`, `inn`, `chapel`, `town`, `cabin`, `hold`, `craft`, `library`, `deep` and `bower`. Edit those, not the JSON, then run `scripts/generate`. It writes the floor's views too. Scripts are in `game/props/moby/` and start with their area.
- `Pequod.of(node)` joins the areas: `memory`, `tell` and `news`. `Pequod.enter(self, "deep")` writes a line in the ship's log, from its `LOG`. Things there move only unwatched.
- A disabled `Interactable` still stops the player's aim. Give it `collision_layer = 0` where something else is behind it.
- Everything in the water on 53 uses `MobyDeep`'s materials, and `MobyDeepSea` hides the city down there. If a window is ever cut in 53, that has to change.
- `MobyDeepSea.depth_at` says where the water is. It puts the diving dress on the player and sets `Player.diving`. A new dry room on 53 needs a `moby_deep_lock` in its doorway and its place in `DRY`, which keeps weeds and drifting specks out.
- `tools/moby/book.py` prepares the novel. Then `godot --headless --path . --script res://tools/moby/pages.gd` counts its pages again.
- Doors take a finished model by `style`, such as `moby_street`, made by `tools/assets/moby_doors.py`. Any floor can add its own as `art/models/door_<style>/`.
- Level 54 has no white paint: see "Look" in the doc. `lining` in `moby_kit.py` boards over the inner side of a street wall.
- If the mainmast moves, change `CLIMB`, `MAST` and `SHIP_HEAD` in `moby_masthead.py` and its scripts. If the windows change, run `tools/moby/masthead_spots.py`.
- After `voices.py moby_chase`, run `tools/audio/moby_chase_whisper.py`.
- `tools/assets/moby*.py` make the textures and models, and `tools/audio/moby_<area>.py` the sounds.

## White room

- Level 21. `python3 tools/floors/white_room.py` writes the floor, its props and its views. Edit it and the `white_room_<area>.py` files beside it, not the JSON, then run `scripts/generate`. Scripts are in `game/props/white_room/` and start with their area: `suite`, `capsule`, `bath`, `behind` (gallery, office, stores) and `attempts`.
- `WhiteRoom.of(node)` holds the visitor's age (`ARRIVED`, `DINNER`, `ABED`, `SLAB`), `memory`, and `tell` for news others hear through `news`. A prop that belongs to some ages extends `WhiteRoomProp` and sets `first` and `last`.
- Things change only unwatched: use `when_unseen`. It counts the gallery's window and the capsule's as places to be seen through.
- The floor is an homage. Use no names, pictures, words or recordings from the film, and don't name it in the game.

## Haunted house

- The Merrow House, levels 65 to 68, one floor with four storeys. `tools/floors/haunted_house.py` lays out its rooms, walls and stairs, and `tools/floors/haunted/<area>.py` what stands in them. Edit those, not the JSON, then run `python3 tools/floors/haunted_house.py` and `scripts/generate`. Scripts are in `game/props/haunted/<area>/`.
- `HauntedHouse.of(node)` joins the areas: `memory`, `tell(&"bell")` and `news`, `player_place()`, and `rest("pip")`, which lays a spirit to rest. The spirits and their hints are in `data/haunted.json`. When all seven rest and the hall's candles are lit, the wake begins.
- `HauntedGhost.add_to(...)` is a ghost, with a `pose`. Things there move only unwatched.
- Props extend `HauntedProp`, and use `HauntedShapes` instead of `Shapes`: it builds round shapes faster and shares equal ones. Never change a mesh it returns.
- Pictures are `haunted_house_picture` with a `work`, hung by the list in `tools/floors/haunted/house.py`. `tools/assets/haunted_papers.py` draws the wallpapers, and sounds are made in `tools/audio/haunted_<area>.py`.

## Liminal floors

Six quiet floors with one idea each. Edit their Python in `tools/floors/`, not the JSON, run it, then `scripts/generate`. Scripts are in `game/props/<id>/`, sounds in `tools/audio/<id>.py`. Change things only when nobody can see them; each floor has its own check for that.

- Every endless stretch jumps the player back over identical bays, so anything added there must repeat too: `yellow` corridor (four alike turns), `airport` jet bridge and carousel 3, `school` North Hall (every 2.4 m), `reststop` road (every 4 m past x = ±12), `waiting` corridor (every 3.6 m, lit by `corridor.gdshader`).
- `yellow` (13): `yellow_plan.py` has the walls and movable panels, and `yellow.py --check` proves every arrangement leaves a way out. `YellowLight`'s own map lights it, so use `yellow_*` materials or plain paint, and call `YellowLook.convert_all` on things made later.
- `airport` (40, 41): board text is in `data/airport/flights.json`, suitcases in `cases.json`. `Airport.of(node)` holds `memory`, `news` and `announce(line)`. `tools/airport/art.py` draws signs.
- `school` (42, 43): pictures come from `tools/school/pictures.py` and are shown with `school_papers`. `School.of(node)` holds the clock and bells. Locker codes are in `data/school/lockers.json`.
- `suburb` (70, 71): don't bake it, because its light is live and the hour changes. `house()` in `suburb.py` writes both houses. `SuburbTown.of(node)` holds the hour, lamps and `memory`. `SuburbStill` joins parts at load, so keep a part in a script variable if it moves.
- `reststop` (72, 73): `RestStop.of(node)` holds the night, quarters and `memory`. Wet ground mirrors its `LAMPS` list, so move a lamp in both places.
- `waiting` (74): `WaitingBureau` in `floor.tscn` holds the errand. Its forms, clerks and drawers are in `data/waiting.json`.
- Their models are sculpted by `tools/<id>/models/*.py` with Blender. See "Sculpted models" above.
- `reststop`'s motel props are in `reststop_motel.py`. The walls and sky are `night.gdshader`, which draws the land past the edges by where the eye looks, so anything seen out there is added in the shader.
- `liminal_balloon` is on all six. Its `spots` are `[x, z, storey]`, and `tests/test_liminal.gd` checks there is room at each.

## Julius Caesar

- Levels 31 to 34. Read `docs/julius_caesar.md` before changing it: it has the look, the plan, the voices and the rules for quoting.
- `python3 tools/floors/julius_caesar.py` puts the floor together from `tools/floors/rome_<area>.py`, one file for each area. Edit those, not the JSON, then run `scripts/generate`. It also writes the floor's views. Scripts are in `game/props/rome/`.
- `Rome.of(node)` holds `memory`, `tell` and `news`, the storm and `when_unseen`. `Rome.play(self, "3.2")` marks a scene as played, and `Rome.speeches("3.2")` gives its words.
- The painted sky and horizon are shaders, `rome_sky` and `rome_horizon`. Veiled statues are draped by `tools/rome/statues.py`.

## Restaurant

- Personne, level 3, floor `restaurant`. Read `docs/restaurant.md` before changing it: it has the look, the story, the seven courses and the news.
- `python3 tools/floors/restaurant/build.py` puts the floor together from the file for each area beside it and runs `scripts/generate`. Edit those, not the JSON. Scripts are in `game/props/restaurant/<area>/`, and tests start from `tests/restaurant_suite.gd`.
- A plate is `RestDish.held(course, quality)`, and `RestPlace` is anywhere one can be set down. Serving all seven brings the third star.
- Pictures are real prints, hung with `rest_prints_poster`. `tools/restaurant/prints.py` fetches them.

## 1957 diner and drive-in

- Level 57, floor `diner`. Read `docs/diner.md` before changing it: it has the look, the plan and who tells what.
- `python3 tools/floors/diner.py` puts the floor together from `tools/floors/diner_<area>.py`: `shell`, `show` (films and booth), `cars`, `hop` (carhops and snack bar), `grill`, `counter`, `juke`, `signs` and `yard` (with the office and store room). Edit those, not the JSON, then run `scripts/generate`. It also writes the floor's views. Scripts are in `game/props/diner/` and start with their area.
- `Diner.of(node)` holds `memory`, `news`, orders and tips. Food is a `DinerDish`, drawn from its `data`. The menu is `data/diner/menu.json`; after changing it run `tools/diner/counter_art.py` and `signs_art.py`, which draw it.
- `tools/diner/films.py` cuts the films, `tools/diner/cars.py` builds the cars (models of the garage's `GarageCar`), and `tools/audio/diner_<area>.py` makes the sounds and records.

## The Lull

- The jazz club, floor `jazz_club`, level 44. Read `docs/jazz_club.md` before changing it.
- `python3 tools/floors/jazz_club.py` puts it together from `jazz_<area>.py` beside it: `front`, `bar`, `hall`, `band`, `kitchen`, `gallery`, `camera`, `cellar`, `alley`, `office`, `back`, `booth` and `desk`. Edit those, not the JSON, then run `scripts/generate`. It writes the floor's views too. Scripts are in `game/props/jazz_club/<area>/`.
- `LullBand.of(node)` is the band. `tools/audio/jazz_club_band.py` arranges and renders the tunes, one recording for each part, all of one length. Tunes must have been published by 1930, and old recordings released by 1925.
- `Lull.of(node).raided` tells the areas to hide or show the club. It comes again after a load.
- `jazz_picture` hangs any picture in `data/jazz_club/pictures.json`.

## Casino

- The Desert Comet, levels 61 to 64, floor `casino`. Read `docs/casino.md` before changing it: it has the look, the plan, the rules for chips and how the words are written.
- `python3 tools/floors/casino.py` puts the floor together from `tools/floors/casino_<area>.py`: `slots`, `pit`, `back` (cage, vault and the Eye), `lounge` (bar and buffet), `keno`, `poker`, `show`, `vows` (chapel, suite and foyer), `pool`, `neon` and `posters`. Edit those, not the JSON, then run `scripts/generate`. It also writes the floor's views. Scripts are in `game/props/casino/` and start with their area.
- `Casino.of(node)` holds chips, stars, `book` and `news`. A new game needs a star in `Casino.STARS`.
- `CasinoSign.fit(label, width)` keeps words inside their board. A label's own box is empty in the frame it is made.
- Posters are real ones from the Library of Congress. `tools/casino/posters.py` fetches them.

## The Lanthorn Library

- Levels 28 and 29, floor `grand_library`. Read `docs/grand_library.md` before changing it: it has the look, the plan, the news and the format of a book.
- `python3 tools/floors/grand_library.py` puts the floor together from `tools/floors/lib_<area>.py`: `core`, `hall`, `desk`, `stacks`, `children`, `bindery`, `stairs`, `maps`, `rare` and `walls`. Edit those, not the JSON, then run `scripts/generate`. It also writes the floor's views. Scripts are in `game/props/lib/` and start with their area.
- `LibReader.open(player, "walden")` opens a book. Any floor can use it: `LibBooks.others` takes books from elsewhere.
- Books are in `data/grand_library/`, prepared by `tools/library/`. After changing a book's words or `LibPages`, run `godot --headless --path . --script res://tools/library/pages.gd`, which counts the pages again.
- `Lanthorn.of(node)` holds `memory`, `tell` and `news`, and `Lanthorn.stamp(self, "map")` stamps the reader's ticket. A new bookcase needs its place in words under `cases` in `data/grand_library/desk.json`.
- An export needs `art/grand_library/rare/*.zip`, `data/grand_library/*.json.gz` and the books' texts in its include filter.

## Moon base

- Stillwater Station, level 69, floor `moon_base`. Read `docs/moon_base.md` before changing it: it has the story, the look, the plan and the news.
- `python3 tools/floors/moon_base.py` puts the floor together from `tools/floors/moon_<area>.py`: `suits` (with the works), `rover`, `lander`, `lab`, `control` (with the observatory), `living` and `surface`. Edit those, not the JSON, then run `scripts/generate`. It also writes the floor's views. Scripts are in `game/props/moon/` and start with their area.
- `MoonBase.of(node)` holds `memory`, `news`, the suit, and the sky and gravity, which end when the player leaves. Physics of your own uses `MoonBase.GRAVITY`.
- Props outdoors stand with `O(...)` and call `MoonBase.outdoors(self)`, or they stay dark. `MoonGround.height(at)` is the ground. The land is made by `tools/moon/terrain.py`.
- `MoonSight` hides whatever the camera can't see, by room. A new opening between rooms has to be in the floor's data for it to be looked through.
- Models are sculpted by `tools/moon/models/`, a file or more for each area. Afterwards run `lighter.py`, which leaves out needless triangles, and `apart.py`, which keeps surfaces of a model from flickering, then `moon_base.py` and `scripts/generate`. The rover's motion doesn't follow its looks: Matt likes how it drives.
- `moon_*` wall, floor and ceiling materials are laid by where a point is in the world. What lines a room is a prop named `trim_<room>`, and `MoonSight` goes by that name.

## Secret lab

- Weights and Measures, level 51, floor `secret_lab`. Read `docs/secret_lab.md` before changing it: it has the story, the look, the plan, the areas and the news.
- `python3 tools/floors/secret_lab.py` puts the floor together from `tools/floors/lab_<area>.py`: `front`, `hangar`, `saucer`, `physics`, `signals`, `life`, `files`, `talks` and `prints`. Edit those, not the JSON, then run the whole `scripts/generate`, because only scripts use some `lab_physics_*` props. It also writes the floor's views. Scripts are in `game/props/secret_lab/` and start with their area.
- `SecretLab.of(node)` holds `memory`, `tell` and `news`, and `when_unseen`. `SecretLab.stamp(self, "field")` stamps the clearance card.
- `signals_net` must stay the first prop of its area.
- The saucer's shape is in `saucer_mesh.gd`, and its hatch is also cut in `saucer_hull.gdshader` and `saucer_cabin.gdshader`. It moves, so keep it out of the bake.
- Specimen 9's home is laid out in both `lab_life.py` and `life_nine.gd`. The knobs of the signals desks are placed in both `tools/assets/lab_signals.py` and `tools/floors/lab_signals.py`.
- The interview's words are in `data/secret_lab/talks_interview.json` and `data/voices/lab_talks.json`.
- Posters are hung by the list `HUNG` in `lab_prints.py`. `tools/assets/lab_prints_made.py` draws the notices and signs.

## Cathedral

- Levels 75 to 79, floor `cathedral`. Read `docs/cathedral.md` before changing it: it has the look, story, plan, areas and the news between them.
- `python3 tools/floors/cathedral.py` lays out the shell and puts in `tools/floors/cathedral_<area>.py`: `organ`, `pipes`, `nave`, `choir`, `transept`, `cloister`, `crypt`, `treasury`, `bells`, `glass`, `school`, `roof` and `bible`. Edit those, not the JSON, then run `scripts/generate`. It also writes the floor's views. Scripts are in `game/props/cathedral/` and start with their area.
- `Cathedral.of(node)` holds `memory`, `tell` and `news`. `Cathedral.keep(self, "candle")` ticks a duty from `ROUND`, and lights a candle at the crossing.
- The stonework is cut by `tools/cathedral/stone.py`, with `tools/cathedral/mesh.py`. `cathedral_*` materials are fixed to the world; anything that moves uses the one ending in `_loose`.
- The organ's pipes are made by `tools/audio/cathedral_organ.py` (`--check` measures them), its pieces by `tools/cathedral/organ_music.py` and its printed book by `organ_pages.py`.
- It is the Cathedral of Saint Peter, a Christian church and nothing else: Matt wants no pagan, occult or exorcism-like content there.
- Windows are painted by `tools/cathedral/glass_windows.py`, which sets old glass (`glass_photos.py`, listed in `glass_sources.json`) into drawn frames by the plan in `glass_program.json`. Then run `glass_workshop.py light` and `tools/assets/compress.py art/pictures/cathedral_glass`, and set `shop/easel_kept.png.import` back to uncompressed without mipmaps.
- The choir's stalls and desk are also listed in `PLACES` in `choir_desk.gd`.
- The Bible's text comes from `tools/cathedral/bible_text.py`. It opens in the library's reader, `game/props/lib/`. When that sets pages differently, raise `LibPages.VERSION` and run `tools/cathedral/bible_pages.gd`.

## The Divine Comedy

- The end of the game, 25 floors: `inferno_1` to `_9` (B10 to B18), `purgatorio_1` to `_7` (80 to 86) and `paradiso_1` to `_9` (87 to 95). Read `docs/divine_comedy.md` before changing it: it has the look, the rules for an act and what each level is.
- The way opens when every other floor has been visited, on any of its storeys. The elevator's "?" then goes to B10. `./play --finale` tries it out at once, with a save of its own. Its levels are under `"finale"` in `data/building.json`, not `"stops"`. After a change to `game/finale/`, run `scripts/test finale_route`, which plays the whole way.
- `python3 tools/floors/inferno.py`, `purgatorio.py` and `paradiso.py` write the floors, with `finale_kit.py` and a file for each level such as `inferno_b11.py`. Edit those, not the JSON, then run `scripts/generate`. Scripts are in `game/props/finale/<set>/`, and tests extend `FinaleSuite`.
- `Finale.of(node)` is the route: what is done, the elevator, the lamp and the marks. `finish(level)` ends a level's act. An act extends `FinaleAct`, and a way between levels is a `FinaleGate`.
- Here story does decide where the player can go. It is the only place.
- `FinalePoem` is the poem as a book, and the prop `finale_canto` a stone with a canto on it.
- `tools/finale/figures.py NAME --look` sculpts people in any pose, with cloth. `FinaleFigures` puts them in the game.

## Hospital

- Level 39, floor `hospital`. Read `docs/hospital.md` before changing it: it has the look, the plan and what each room gives the others.
- `python3 tools/floors/hospital.py` puts the floor together from `tools/floors/hospital_<area>.py`: `front`, `night`, `ward`, `children`, `pharmacy`, `xray`, `consulting`, `lab`, `surgery`, `theater` and `prints`. Edit those, not the JSON, then run `scripts/generate`. It also writes the floor's views. Scripts are in `game/props/hospital/` and start with their area.
- `Hospital.of(node)` holds the visitor's chart (`record`, `result`), `patient`, `medicine`, `tell` and `news`, and the clock. Patients and medicines are in `data/hospital/patients.json`, which every room reads.
- `tools/hospital/prints.py` fetches the posters and plates and packs them into sheets.
- A prop generated while its script is broken keeps no script until its scene is deleted and generated again. `grep -rl "^script = null" floors game/props/generated` finds them.

## Security cameras

- Every floor's cameras are in `data/cameras/<floor>.json` (`data/schema/cameras.schema.json`), at most one for each room, high in a corner. `Cctv` hangs them when the floor loads, so they need no `scripts/generate` and no bake. Leave bathrooms and changing rooms out.
- For a new or changed floor: `scripts/cctv suggest FLOOR` writes a camera for each room, then correct names, drop poor ones, and run `scripts/cctv record FLOOR`, which takes the stills in `art/cctv/<floor>.zip` that the security floor shows until the player has been there. Look at them. Don't edit `scripts/cctv` while it runs.
- `CctvRecorder` takes new stills behind the elevator's shut doors when the player leaves a floor. Anything else that swaps floors should await `Elevator.record_floor()` first.
- A floor that hides what the player can't see joins the group `CctvRecorder.SPARING` and shows everything on `all_drawn(true)`.
- The stills are read as files, so an export needs `art/cctv/*.zip` in its include filter.

## Security floor

- Levels 47 to 50, floor `security`. `python3 tools/floors/security/build.py` writes the floor, its props and its views and runs `scripts/generate`. `base.py` is the shell and the cells, and each `room_<name>.py` one place. Edit those, not the JSON. Scripts are in `game/props/security/<name>/`.
- `sec_net` must stay the first prop, because others ask for it in their `_ready`.
- `SecurityNet.of(node)` deals every camera in the building into cells, nine to a cell or up to twelve when cells run short, each floor in its own, and loads the stills in the background. It has 88 cells of twelve screens, and when they run out, neighboring floors with few cameras share one. The screens are one mesh drawn many times (`screen_wall.gd`), and `add_screens` puts more of them anywhere.
- `SecurityPicture` (interfaces) and `SecurityView` (in the world) show one camera large, with turning and zoom inside its wide still. Only this floor's and the elevator's cameras are live, and only while somebody looks.
- Shared parts from `game/props/security/intake/`: `SecurityThings` (small things to carry), `SecurityShelf`, `SecurityCabinet` and `SecurityPrint`.

## Checking

- Run `scripts/test NAME` for what you are working on, and `scripts/test --changed` before landing. That runs what your changes can break, and everything when something shared changed. All of it takes about 16 minutes on 4 cores. The tests do real walking, riding, saving and reachability of every room.
- A test on a floor begins with `start_on(level)`, which starts the game in the elevator there. `start_game()` starts in the lobby, and loading a floor after it costs a second for nothing.
- What another thread reads or works out takes real time: wait for it with `wait_for_work`, not `wait_until`.
- Tests read the generated scenes through `QuickScenes` too, and make copies as they need them.
- Tests run on a fast clock, many in one game. One that depends on real time needs `# At real speed: why.` above its `func`.
- A test that visits every floor should return its floors from `parts()`, as `tests/test_building.gd` does, so that they run side by side.
- For anything visible, run `scripts/shots` and look at the pictures.
- A shader must never give an invalid value. `normalize` of a zero vector, such as crossed screen steps on a face seen edge on, or a division by zero paints a whole room black through its reflection. After changing shaders, run `scripts/reflections FLOOR` on the GTX: it checks every room and names the cause.
- In a shader's cloud or grain, take the corners of a cell as `hash(floor(i + vec2(1, 0) + 0.5))`. Without the `floor`, the GTX rounds neighboring cells differently and the cells show as rectangles. Intel doesn't show it. `tests/test_data.gd` checks this. Where a cell covers much of the screen, or a surface takes its slope from the noise, that isn't enough: work the hash out in whole numbers, as `b17_sky.gdshader` does.
- A `shader_type sky` must not read `TIME`, and a script must not set its values again in every frame: Godot then works out the sky's light for all that mirrors it each time, which took a third of a level's time. In the finale use `finale_clock` and `FinaleGround.tell_sky`. `tests/test_data.gd` checks for `TIME`.
- `COLOR` and other values from a mesh's points can run past 0 and 1 on thin edges. Clamp them before a `sqrt`, a `pow` or anything that sets an exponent: one invalid pixel shows as a big white spot where a level glows. `scripts/reflections` doesn't find these.
- The finale's shaders read soft noise from a picture on Medium and Low: begin a new `cloud` with `if (grain_is_read()) { return grain_read(p); }` from `game/finale/finale_grain.gdshaderinc`. `scripts/bench --parts=purgatorio_5_up --finale --graphics=low` names what each shader costs in a view.
- `scripts/test`, `shots`, `bench`, `bake` and `generate` use their own data folder and never touch Matt's save. `./play` uses the real one.
- dellpc overheats, so only one heavy job runs there at a time (Matt asked for this). The scripts here take turns by themselves, also with Dinosaur Park's use of the card, and wait while Matt plays either game or the computer is hot. Don't start them side by side. Run any other heavy work, such as carving or Blender, as `scripts/heavy COMMAND`. `SKYRISE_GPU=0` uses the built-in Intel graphics instead, which is fine for pictures but not for speed.
