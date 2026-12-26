# Full Fathom, the aquarium on levels 4 and 5

It fills two storeys, levels 5 and 4, and a visit goes down. You step out at the surface on level 5, and each room is deeper than the last. Stairs along the glass of the Ocean tank lead to level 4 and the dark rooms, and the last stairs bring you back up into the shop, daylight and the city. The Well is an open shaft with a diving bell on 43 m of cable.

The name is from *The Tempest*: "Full fathom five thy father lies." The floor is the fifth, and the song runs through the rooms, with a line on the wall in six of them.

## Look

A civic aquarium opened in 1962 and polished every day since. Every room uses the same few things:

- **Brass** for rails, porthole rims, tank frames, letters and the depth line. `aq_brass`.
- **Glazed tile** to chest height, plain painted wall above. The tile goes from sea green to navy to black with depth: `aq_tile_green`, `aq_tile_teal`, `aq_tile_navy`, `aq_tile_black`.
- **Terrazzo** floors, `aq_terrazzo`, dark in the deep rooms, `aq_terrazzo_dark`.
- **Round corners and circles**: portholes, columns, curved benches.
- **Lit signs**: white letters on dark sea green, in short plain sentences.
- The tanks are the lamps. Rooms are dim and lit by what is in the water.
- **Framed plates and posters**: `aq_print` shows one picture from `art/textures/aq_prints.webp`. The plates are Haeckel's, from 1904, and `tools/aquarium/prints.py` draws the posters.

Notes and signs are plain, as `docs/writing.md` says. The few oddities are facts to be found, and nothing points at them: the board that counts 25 animals where 24 are on show, the lights below the Well, and the octopus who gets out of her tank.

## Rooms

Plan coordinates are `[x, z]`. Level 4 is storey 0 with its floor at y 0. Level 5 is storey 1 with its floor at y 4. The core is x -8 to 8, z -5 to 1.3. Ceilings are 3.5 m up.

| Room | Wall says | Storey | Where | What is there |
|---|---|---|---|---|
| Surface (`hall`) | "Full Fathom" | 1 | x -8..8, z 1.3..6.8 | Ticket desk, the top of the Ocean tank, stairs down along the glass |
| Harbor (`harbor`) | 5 m, "Full fathom five thy father lies" | 1 | x -20..-8, z 1.6..15 | Harbor tank with the city behind it, Exhibit 9 behind dirty glass |
| Reef (`reef`) | 10 m | 1 | x -20..-8, z -5..1.6 | Reef tank, the top of the kelp |
| Shallows (`shallows`) | 1 m | 1 | x -20..-8, z -15..-5 | Touch pool, windows |
| Bone Room (`bones`) | "Of his bones are coral made" | 1 | x -8..8, z -15..-5 | Hanging whale skeleton, specimen jars, microscope, diving suit |
| The Well (`well`) | "The Well", no depth | 1 | x 8..20, z -15..-5 | An open pool and a diving bell |
| Keepers (`keepers`) | staff | 1 | x 8..20, z -5..1.6 | Kitchen, lighting desk, the octopus |
| Shop (`shop`) | 0 m, "Into something rich and strange" | 1 | x 8..20, z 1.6..15 | Gift shop, cafe, windows |
| Blue Hour (`blue_hour`) | 30 m | 0 | x -8..8, z 1.3..6.8 | Benches before the whole height of the Ocean tank, and the school lamp (`play_lamp`), which the sardines follow |
| Holdfast (`holdfast`) | 30 m | 0 | x -20..-8, z -5..1.6 | The foot of the kelp, and six garibaldi that come to a hand on the glass (`play_hand`) |
| Twilight (`twilight`) | 200 m, "Those are pearls that were his eyes" | 0 | x -20..-8, z 1.6..15 | Jellyfish columns that are also an instrument, west end of the tunnel |
| Midnight (`midnight`) | 1,000 m, "Nothing of him that doth fade" | 0 | x -8..8, z -15..-5 | Four portholes |
| Undertow (`undertow`) | "But doth suffer a sea-change" | 0 | x 8..20, z -15..-5 | Round windows into the Well |
| Listening Room (`listening`) | - | 0 | x 8..20, z -5..1.6 | Hydrophones |
| Tide Room (`tide`) | rising | 0 | x 8..20, z 1.6..15 | Tide table, east end of the tunnel, stairs up to the shop |
| Passage (`descent`) | - | 0 | x -11.5..-8, z -15..-5 | The way from Holdfast to Midnight, and the door of the pump room |
| Pump room (`pumps`) | staff | 0 | x -20..-11.5, z -15..-5 | Pipes, valves and gauges |

The tunnel runs through the foot of the Ocean tank from Twilight to the Tide Room at z 10.6 to 13.

## Tanks

`data/aquarium/tanks.json` lists the tanks and `data/aquarium/species.json` the 25 animals. A prop whose script is `game/props/aquarium/tank.gd` with `"set": {"tank_id": "reef"}` becomes that tank.

Water is not drawn. Everything in a tank uses a material from `tank.wet()`, whose shader works out how much water lies between it and the camera and fades it to match. So only the glass is see-through, and a tank costs little more than its contents. Things in water take no light from the room, and the room gets none from them: each tank has one small light without shadows for that.

`blinds.gd` keeps the rooms behind the dark boxes around the tanks from being drawn. Change it with `aq_shells`.

- `tank.water` is the box of water in the tank's own space, and `tank.hollows` are boxes inside it that are dry.
- `tank.wet(shader, values)` makes a material that follows the tank's water and lights. `tank.paint(color, values)` does it with the ordinary shader, `game/props/aquarium/wet.gdshader`. Write new underwater shaders by including `water.gdshaderinc` and ending with `EMISSION = underwater(...)`.
- What stands in a tank is sculpted by `game/props/aquarium/scenery_sculptor.gd` and saved in `generated/`. After changing it, run `scripts/scenery` or `scripts/scenery reef` and commit both. `scenery.gd` only gives the shapes their materials and adds snow, bubbles, kelp and light beams.
- The far walls use `scenery_backdrop.gdshader`, which draws open water, sand and far rocks past the wall. `Tank.BACKDROPS` sets how each looks.
- `tank.set_lights(&"moon")` takes `day`, `dusk`, `moon`, `black` (ultraviolet) or `off`. Listen to `lights_changed`. `tank.glow` runs from 0 to 1 under black light or in the dark, for things that shine by themselves.
- `tank.set_lamp(at, reach, color)` moves the one lamp a tank can have under its water, in world space, such as the diving bell's. A reach of 0 puts it out. `tank.set_waves(on)` starts or stops the wave machine, which makes the moving light.
- `tank.feed(&"shrimp", at)` drops food, which sinks. Animals call `tank.nearest_morsel(at, diet)` and `morsel.eat()`. `fed` says when.
- `tank.startle(at)` is a tap on the glass, sent on as `startled`.
- `tank.awake` is false when nobody can see the tank. Do no work then.
- `Tank.find(node, "reef")` finds one from anywhere on the floor.
