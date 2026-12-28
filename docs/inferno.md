# The new Inferno

Floor `inferno`, levels B10 to B18: one floor of nine stories round an open shaft, 36 by 34 m. It will replace the nine floors `inferno_1` to `inferno_9` once Purgatorio and Paradiso are rebuilt in the same way. Until then `./play --finale --next` plays it, with a save of its own.

Matt asked for "one large floor", an experience that will "revolve around the atmosphere rather than active participation", and levels that "look like they're inside the skyrise building". So nothing here has to be done or worked out. The player walks half round each gallery and takes the next flight down. The elevator waits at the bottom.

## The idea

Each circle is a kind of room the player knows from this tower, and Dante's scene happens to that room.

| Level | Circle | Room | Light |
| --- | --- | --- | --- |
| B10 | Limbo | The lobby at night, with a library and a music corner | Amber |
| B11 | Lust | A hotel corridor with an endless wind | Violet dusk |
| B12 | Gluttony | A dining room where it rains | Candles |
| B13 | Greed | A casino under drifts of coins, and its vault | Green lamps on gold |
| B14 | Anger | A flooded swimming hall | Red over green tile |
| B15 | Heresy | Rooms of filing drawers that burn inside | Red |
| B16 | Violence | A boiler hall whose pipes have grown into a wood | Orange |
| B17 | Fraud | Offices in rings under a gilded ceiling, with lead under the gilding | Pale gold |
| B18 | Treachery | The lobby again, frozen, with the giant in the ice | Blue |

- Each level has one kind of light and one sight to remember. The levels above and below can be seen through the shaft, so neighbors differ in color.
- The best lit way is always the way to the next flight. There are no hints and no words that explain.
- Sculpture is scanned from real works. There are no crowds.

## Changing it

- `python3 tools/floors/inferno/build.py` puts it together from `shell.py` (shaft, stairs, outer walls, pillars) and a file for each level, `b10.py` to `b18.py`. Edit those, not the JSON.
- Scripts and shaders are in `game/props/inferno/` and start with their level. Models are made by `tools/inferno/` and `tools/inferno_models/`, sounds by `tools/audio/inferno_*.py`.
- The flights go down by turns on the west side (from even levels) and the east side. Keep 1.6 m free all round the shaft and 2.5 m at the landings.
- The player can't climb a step alone. A raised floor needs an unseen slope in front of it.
- `ShaftSight` leaves undrawn what can't be seen on other levels. It goes by how far behind the edge of the shaft a thing stands, so split a prop that is both at the shaft and far behind it.
- Water falls down the shaft from B14 at about (-2, 8) and (1.8, 22), and slag from B16 at (-2.1, 22). Keep those places free on the levels below.
- `game/props/inferno/b18_lift.gd` keeps the elevator open on B18.
- `tests/test_inferno.gd` walks the whole way. `test_inferno_<room>.gd` checks each level. The tests named `test_inferno_b10.gd` and so on belong to the floors it replaces.
