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
