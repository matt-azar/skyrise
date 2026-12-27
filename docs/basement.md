# The basement

Nine levels below the lobby, B1 to B9. The tower above is 40 by 30 m. The basement is several times wider, and the deeper it goes, the older it gets.

| Level | Section | Floor id | Look |
|---|---|---|---|
| B1, B2 | Parking garage | `basement_garage` | 1970s: painted concrete, sodium lamps, faded color bands, dust |
| B3 | Mail, freight, lost and found | `basement_freight` | 1960s: green paint, brown linoleum, steel shelving, stenciled signs |
| B4, B5 | Machine halls | `basement_plant` | 1930s: cream and black tile, green enamel, brass gauges, riveted steel |
| B6 | Bank vault and fallout shelter | `basement_vault` | 1929 marble and bronze, then 1962 Civil Defense grey and yellow |
| B7 | Abandoned subway | `basement_subway` | 1904: white and oxblood tile, mosaics, cast iron, varnished wood |
| B8, B9 | Waterworks and the footings | `basement_deep` | 1840s brick vaults and black water, then dressed stone older than the city |

**What it says.** Each section belonged to whatever stood here before. All of them kept the same shaft in the same place. At the bottom are the footings of the first building, and they fit the tower exactly. No text explains this.

## How it fits together

- Each section is one floor with its own levels, loaded one at a time like any other. Levels below the lobby are negative, and there is no level 0.
- Sections meet in `BasementStair`, a closed stairwell that stands at the same place in both. While the player is in it with the door shut, the next section's stairwell replaces the last one around them within one frame, and the rest of the section follows in short steps. The door opens once all of it is there. Nothing visible changes. Two stairs join each pair of sections: one beside the elevator and one far off in the north wall at z = -30. `LINKS` in `tools/floors/basement_kit.py` says where.
- Anything else that is closed can do the same. Call `Basement.of(self).prepare(level)` as the player gets near, then `cross(level)` once they can see nothing but the inside of a thing that is identical, and in the same place, in both sections.
- `Basement.of(node).set_power(on)` switches every section. Baked light and ceiling lamps go out by themselves. A machine that needs power asks `power()` and listens to `power_changed`. Stairs, the elevator and `basement_emergency` lamps stay on, and going above ground brings the power back.
- `basement_torch` is a flashlight on a hook, and it can be carried anywhere.
- A floor with `"underground": true` may reach past the tower's walls. The city and sky are hidden below the street, and `art/underground.tres` replaces them.
- A section with one storey may have ceilings of any height, because nothing is drawn above it.

## What there is to do

Every section's machines and games work, and none of them blocks the way.

| Section | Activities |
|---|---|
| Garage | Cars to drive, a car wash, a hoist and a turntable. A timed lap through the wash and between the cones (`garage_course`), with drums and tires to knock about. Tires to roll at oil pails (`garage_tire_alley`) |
| Freight | A forklift and shipping orders, letters to sort, pneumatic tubes, a parcel conveyor and packing table, and claim tickets for the lost and found |
| Machine halls | Boilers to stoke, a traveling crane, a steam organ and a chess problem. A coal bucket on a rail that feeds all five boilers (`plant_coal_bucket`, `plant_stoker`), safety valves to set (`plant_safety_valve`) and blocks of ice to slide at a target (`plant_ice_lane`) |
| Vault and shelter | The vault door, deposit boxes and their keys, the shelter's own power, a filmstrip and a periscope. Table tennis in the canteen (`vault_table_tennis`) and a marble run in the dormitory (`vault_marble_run`) |
| Subway | A car to ride or drive, a handcar, the signal tower and a telegraph. Horseshoes in the carriage court (`subway_horseshoe_pit`) and wheels to test and sort in the workshop (`subway_wheel_shop`). An arc lamp to turn on the drowned car at the river crossing (`subway_inspection_lamp`), and at Harbor End the company's model of the line, whose drawer opens when its car stands at Tallow Street (`subway_company_model`) |
| Waterworks | A rowboat, sluices, a beam engine, fishing, stones to skip and a dig. Floating lights on the lost pool (`deep_pool_lights`) and a row of sounding stones with one missing (`deep_stone_row`) |

`tools/floors/basement_<section>.py` lays out each section, with scripts in `game/props/basement/<section>/` and tests in `tests/test_basement_<section>*.gd`.

The ground of B9 is one material, `deep_ground`, in every room: worn earth, gravel along the walls, and mud and puddles between the piles. A painted map (`art/textures/deep_ground/map.png`) says what lies where, so nothing changes at a doorway. After moving a wall, a doorway or a lamp down there, run `tools/assets/deep_ground.py --map`, and `tools/assets/deep_rock.py` for the rooms cut in rock. The stones come from `tools/assets/deep_stone.py` and the six cornerstones from `deep_cornerstone.py`. Each of these files says at its top how to run it.

The vaults over B8 get an arch on two pillars about every 4 m. `raise_vaults()` in `basement_deep.py` moves each one clear of openings, lamps and furniture, or leaves it out, so run the script again after moving any of these.

## The chamber

Six meters under B9 is the tower's lobby again, cut in stone. It opens once the six cornerstones are read, so it has to be worth the search.

- The stone cab has a button for each cornerstone's year: 1609, 1664, 1791, 1846, 1931 and 2091. The slab closes, the cab rumbles, and when it opens the windows look out on Manhattan in that year. The worn button leads back to today, with the dark lake behind the glass.
- Each year leaves one thing on the table, which can be carried off. After all six, a small stone tower stands in the middle. Turned, it runs the windows through the years. Nothing down there is explained in words.
- `DeepChamber` (`chamber.gd`) is the room and the ride. `DeepYears` (`years.gd`) has each year's light, birds, smoke and what passes by. `DeepKeepsake` is a thing from the table.
- `panes.gdshader` puts three round pictures at 46, 170 and 1300 m, so the view shifts as the player walks. Only the current year's pictures are in memory.
- The pictures are rendered from models: `tools/deep/views_fetch.py` gets the skies and plants, `views.py YEAR` renders and `views_grade.py YEAR` makes the game's pictures. Then run `tools/assets/compress.py art/pictures/deep_views`. A place or size of something that moves is in both `views.py` and `years.gd`.
- `tools/deep/chamber_models.py` carves the slab, panel, cab, table and keepsakes. `tools/audio/basement_chamber.py` makes the sounds.
