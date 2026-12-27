# Hale Memorial Hospital

Level 39, floor id `hospital`: a city hospital fitted out in 1951, on the night shift, built around an operating theater from 1889. Everything is on, warm and in use, and nobody is there. It is **kind and quiet**. The haunted house is another floor, so nothing here is gory, cruel or meant to frighten: no wounds, no organs, no bodies, no needles going in. Medicine is something careful people do at night for people who can't sleep.

## Look

- **1951:** cream glazed tile to 1.4 m with a cobalt line, butter plaster above, oxblood linoleum or white hexagon tile with cobalt flowers, birch doors and cupboards, white enamel, chrome, oxblood leather, opal globe lamps. **Cobalt is the accent**: glass bottles, signs, lines, blankets' stripes. No pale green or seafoam (other floors have it), no plastic, no screens that aren't round and glowing.
- **1889, only in the old operating theater:** old brick, dark oak, brass, slate, iron, gaslight.
- Colors, materials and small parts are in `tools/floors/hospital_kit.py`. Use those names. Fonts: `sign` on enamel, `typed` on forms, `hand` for handwriting, `serif` for old print.
- Blue dusk outside the windows, warm lamps inside. A room is lit by three to six baked lights in the floor's data, each under something that glows (`globe`, a desk lamp). Script `lamp`s are lit live: at most two in a room, without shadows, and only where a switch needs one.
- It has to run on a laptop with built-in graphics. Merge still parts, use `lods` for round or fine props, keep a room under about 120,000 triangles, no mirrors that draw the scene again, no `SubViewport` that runs while nobody uses it.

## Story (never required, never explained)

- Dr. Josiah Hale's widow, Cornelia, founded the hospital in 1889. When the tower went up, its old operating theater was taken apart brick by brick and put together again here, and the new hospital was fitted out round it in 1951.
- The clocks run from 4:00 to 4:59, and then it is four o'clock again. The staff call it "the quiet hour".
- The night staff, known from notes, voices and things left behind: **Miss Greer**, night supervisor, exact and gentle. **Peg Dunleavy**, switchboard, talks to everyone. **Cass**, orderly, sleeps anywhere. **Dr. Emil Farrow**, consulting, forgets his glasses. **Walter Pike**, X-ray, takes pictures of everything. **Mr. Lindqvist**, pharmacist, labels everything. **Miss Oona Vale**, laboratory, names her cultures. **Dr. Ruth Amsel**, surgeon, has not lost a patient. **Nurse Winnie Bell**, children's ward, mends toys.
- The patients are in `data/hospital/patients.json`, and every area uses the same ones. Nobody is in the beds, but the beds are warm. Bed 7 is yours.
- **Ivy** has bed 9. She is admitted every night at four, cannot sleep, and is counting the floors. Nobody has seen her leave. A trace of her here and there, once in each area at most.
- At most one strange thing in each area, small enough to miss, that happens only unwatched (`Hospital.when_unseen`). Nothing says that it is strange: no caption, note or voice points at it.

## Words

Matt's rules for all text (documents, signs, prompts, captions, voices): direct and minimalist. Whole plain sentences, as few as possible, that say what a working hospital would write. No strings of short fragments, no wry afterthoughts, no hinting, no jokes that wink at the reader. The intrigue comes from the situation, not from the writing. Show, don't tell.

## Your chart

The front desk admits the visitor and gives them a chart. Ten tests can be done in any order, by anybody, with or without the chart. Each writes a line on it, and the front desk discharges the visitor with a letter made from the results. A test that is played badly still gives a plain result, such as "Overexposed. Repeat": nobody can fail. Discharge with all ten done brings morning to the glass in the lobby's ceiling for a while.

| Test | Where | Call |
|---|---|---|
| `measure` `eyes` `hearing` `reflexes` `pressure` | Consulting | `hospital.record("eyes", "20/20, both eyes")` |
| `blood` `heart` | Laboratory | |
| `xray` | X-ray: your own hand | |
| `medicine` | Pharmacy: fill the visitor's own prescription | |
| `rest` | Ward: lie down in bed 7 | |

Anything else worth noting is a remark: `hospital.remark("Completed the night round.")`. Results and remarks are at most about 60 letters.

## What the areas share

`Hospital.of(self)` (`game/props/hospital/hospital.gd`) is null in a test of a single prop, so check. It has:

- `record`, `remark`, `result(test)`, `chart()`, `clear_chart()`, and the signal `charted`.
- `Hospital.patient(id)`, `Hospital.in_bed(9)`, `Hospital.medicine(id)`.
- `memory`, kept in the save. Keys start with the area's name. Read it when `restored` arrives.
- `tell(&"filled", {"medicine": "iron"})` and the signal `news`. Known news: `admitted`, `discharged` {"tests"}, `rx` {"medicine", "patient"} (written), `filled` {"medicine"}, `given` {"bed", "medicine"}, `developed` {"film"}, `tested` {"test"}, or {"patient"} for a blood sample, `called` {"bed"} (a call light), `page` {"line"}, `operated`, `slept` {"minutes"} (in the night room), `front_flowers` {"bed", "stems", "ribbon"} (sent up to the ward), `consulting_glasses` (returned).
- `page("hospital_night/page_farrow")` speaks a voice line from the nearest loudspeaker, after a chime.
- `clock_time()`, and the prop `hospital_clock`.
- `when_unseen(prop, at, action)` and `is_watched(point)`.
- `Hospital.listen_to(node, "loop_...", "words")` lets the stethoscope hear something. The stethoscope hangs in the consulting room.

`HospitalThings.make("hospital_film:quill")` makes what is carried between areas, and `HospitalThings.carried(self, "hospital_film")` says which one the player holds:

| Thing | Made by | Taken by |
|---|---|---|
| `hospital_rx:<medicine>` | Consulting (written at the desk), the pharmacy's own spike | Pharmacy |
| `hospital_medicine:<medicine>` | Pharmacy | The bedside tables on the ward, and the pigeonholes by the hatch; the visitor can drink their own |
| `hospital_film:<patient>` | X-ray, once developed | Any light box: film room, ward, consulting, operating room |
| `hospital_sample:<patient>` | Laboratory's rack | Laboratory |

No area may need another one to be finished. Whatever comes from elsewhere is a bonus.

Shared props: `hospital_clock` (origin on the wall, about y 2.6), `hospital_sign` (`"set": {"text": "X-RAY", "hand": "right"}`), `hospital_speaker`, and `hospital_print` for posters and plates.

## Plan

Coordinates are `[x, z]` in meters, +x east, +z south. The ceiling is 3.5 m. `tools/floors/hospital.py` has the rooms, walls, doors and windows.

| Room | Rectangle [west, north, east, south] | Ways in |
|---|---|---|
| Elevator core | -8, -5, 8, 1.3 | opening at x 0, z 1.3 |
| `lobby` | -8, 1.3, 8, 9 | ward gap at z 6.2 west, night room door z 2.15 west, consulting gap z 3.8 east, X-ray door z 7.6 east, pharmacy door x -5.8 south |
| `pharmacy` | -8, 9, 8, 15 | door x -5.8, open hatch to the lobby x -1.6 to 1.6 |
| `ward` | -20, 3, -8, 15 | gap z 6.2 east, door x -14 north |
| `night_room` | -20, -3, -8, 3 | door z 2.15 east, x -14 south, x -15 north |
| `old_theater` | -20, -15, -7, -3 | door x -15 south, door z -6 east. The floor slopes from 0 at z -6.8 to -1.35 at z -10.6 |
| `surgery` | -7, -15, 4, -5 | door z -6 west, door z -7 east |
| `passage` | 4, -9, 8, -5 | doors at z -7 west and east, gap x 6 north |
| `children` | 4, -15, 20, -9 | gap x 6 south |
| `lab` | 8, -9, 20, -2.5 | door z -7 west, door x 10.2 south |
| `consulting` | 8, -2.5, 20, 6 | gap z 3.8 west, door x 10.2 north |
| `xray` | 8, 6, 15, 15 | door z 7.6 west, doors z 8.4 and z 13 east |
| `film_room` | 15, 6, 20, 10.6 | door z 8.4 west |
| `darkroom` | 15, 10.6, 20, 15 | door z 13 west |

Keep 1.3 m clear at every way in and a walk of 1.2 m through each room. At least a quarter of each room must stay walkable, or a test fails.

| Area | Holds |
|---|---|
| `front` | The lobby: admissions, your chart and discharge, waiting, flowers and cards to send to the ward, a wheelchair to drive, lost property; and the passage, with a gurney and a laundry chute |
| `night` | The night room: switchboard and paging, night kitchen and patients' trays, a bunk, staff lockers, a card game, the master clock, Miss Greer's desk |
| `ward` | Ten beds, night rounds, medicines to give out, a jigsaw, bed 9 |
| `children` | Children's ward and newborn nursery, eight toys to mend, a plaster corner |
| `pharmacy` | Shelves to sort, prescriptions to make up, the hatch |
| `xray` | Machine, booth, darkroom, light boxes, ten closed boxes to match with their films |
| `consulting` | Five tests, the stethoscope, prescriptions, Dr. Farrow's lost glasses |
| `lab` | Blood types, microscope, cardiogram, cultures, cabbage water, Dr. Pym the guinea pig |
| `surgery` | Scrubbing in, the great lamp, a drill with the instruments, Mr. Pemberton the practice patient and his six operations |
| `theater` | The old operating theater: gaslight, the magic lantern and Dr. Hale's lecture, teaching models, a small museum |
| `prints` | Real vintage posters and plates on every wall |

## Changing an area

- `tools/floors/hospital_<area>.py` has `KINDS`, `PROPS`, `LIGHTS` and `VIEWS`. `python3 tools/floors/hospital.py && scripts/generate` puts the floor together. Edit the Python, not the JSON.
- Kinds of prop are `hospital_<area>_...`, and ids on the floor start with `<area>_`. Scripts are `game/props/hospital/<area>_*.gd` with classes `Hospital<Area>...`. Words are in `data/documents/hospital_<area>.json` and `data/voices/hospital_<area>.json`, sounds are `hospital_<area>_*` from `tools/audio/hospital_<area>.py`, tests are `tests/test_hospital_<area>.gd`.
- `hospital_wall` is fixed to the world and only for walls. On props use `hospital_tile` or plain paint.
