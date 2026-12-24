---
name: add-floor
description: Build a new floor of the skyscraper, or add a storey to one, from idea to finished. Use when asked for a new floor, level, room set or place in the building, or to expand an existing floor with stairs.
---

# Adding a floor

CLAUDE.md has the data format ("Floors", "Floors with several storeys"). `data/schema/floor.schema.json` describes every value. This is the order to work in and what a floor needs to be finished.

## 1. Decide what it is

- Read `docs/design.md`. The mood is quiet and a little uneasy, at blue hour. No people, no enemies, no way to fail.
- Give the floor **one look**: a period, four or five materials and an accent color. Everything on it keeps to that.
- Give it **many things to do**, with one main activity. Matt asks for floors as rich as possible.
- Give it one or two small oddities that nothing explains. Story never blocks a room, a stop or an activity.
- Invent every brand and name. Hang real vintage posters where they fit (`tools/assets/vintage_posters.py`), and invent only the ones that tell the floor's story.
- Pick a free level from `data/building.json`. Check open branches too, since several floors are often built at once.
- If the place would naturally be tall, use several storeys with stairs.

## 2. Lay it out

1. Write `data/floors/<id>.json`. For a big floor, write it from Python with `tools/floor_kit.py`, or start from the JSON of a floor like it. Say in CLAUDE.md which of the two is edited from then on.
2. Add the stop to `data/building.json`, in order of level. The elevator's buttons and the lobby directory come from it.
3. Run `scripts/generate`. It creates `floors/<id>/floor.tscn`, which must be committed too.
4. Run `scripts/test building` before adding detail.

Rules that tests check, or that have gone wrong before:

- Leave the elevator opening in the wall at z = 1.3 on every storey, 1.2 m wide and 2.2 m high, and keep the doorway clear.
- Stay within x -20 to 20 and z -15 to 15.
- At least a quarter of every room must be walkable, and every station reachable from its front. A crowded room fails.
- With several storeys, ceilings are at most 3.75 m, unless nothing is above.
- Seats need clear space where the sitter's head goes.
- Ids become node names and are used in saves. Start them with the room or area, and don't rename them later.

## 3. Fill it

Work one area at a time, each with its own `data/props/<floor>_<area>.json`, scripts in `game/props/<floor>/` and `tests/test_<floor>_<area>.gd`. This also lets several agents work side by side: agree on materials and ids first, and let one agent own the floor's JSON.

Use the `add-prop` skill for things to use, and `add-art` for textures, models, pictures, sounds and voices.

## 4. Finish it

- [ ] Everything with an obvious use works: seats, doors, taps, drawers, switches, phones, papers
- [ ] New soft floor materials are in `SOFT_FLOORS` in `game/core/ambience.gd`
- [ ] `data/views.json` has several views in `shots` and a route in `routes` through the busiest rooms
- [ ] You looked at pictures of every room, and fixed what was wrong
- [ ] `docs/design.md` has the floor in its table and a short paragraph on how it fits together
- [ ] CLAUDE.md has a short section only if later work needs to know something that isn't obvious
- [ ] It has security cameras, at most one in each room: `scripts/cctv suggest FLOOR`, correct `data/cameras/FLOOR.json`, `scripts/cctv record FLOOR`, and look at the stills
- [ ] Every asset is in `docs/assets.csv`
- [ ] Tests pass (`check-work`), and it is merged (`land-changes`)
- [ ] The light is baked and the speed measured on dellpc (`bake-and-bench`), or you told Matt that both are still to do
