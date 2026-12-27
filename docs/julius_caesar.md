# Julius Caesar

Levels 31 to 34, floor id `julius_caesar`: the Rome of Shakespeare's play, built inside the tower with nobody in it. The play goes on in voices, and the player does what each scene leaves to be done. All **eighteen scenes** have something to do, in any order. Nothing is ever locked behind another.

## Look

Rome in a stormy dusk. Weathered stone, basalt paving, plaster walls red below and lime or ochre above, terra-cotta, bronze, rough linen. Warm small flames against a cold blue-gray sky. **Crimson cloth is the accent**: Caesar's color, used sparingly, one or two pieces in a room.

- **Every statue is veiled**, its face hidden under marble cloth, because Caesar died "in his mantle muffling up his face". Caesar's bust (`rome_caesar_bust`) is the only face on the floor. Never show another one: no portraits, no masks with features, no reflections of people.
- **No people and no gore.** The murder is shown by what it left: a mantle with holes, daggers laid in a row, a stain that washes off. Keep it quiet. The play's own omens stay as the play has them, with no extra effects.
- The dead at Philippi are **lay figures**: from the edge of the field two armies lie there, and up close they have a ball at each joint, no face, a socket for a stand and a maker's brand. No blood, and nothing says it in words.
- Shakespeare's Rome, not the real one. The play has a striking clock, hats, chimneys, books with pages and a doublet, and so do we. They are noted in the tiring house’s inventory of errors.
- Materials, colors and stonework come from `tools/floors/rome_kit.py`. Add wear by hand: a chipped corner, a crooked shutter, ivy.
- The materials of walls and floors, and `rome_marble`, `rome_blocks`, `rome_roof` and `rome_timber`, are fixed to the world. Small and moving parts use `rome_marble_carved`, `rome_timber_moving`, `rome_bark`, `rome_canvas`, `rome_crimson` or flat paint.
- Fonts: `serif_bold` for carved letters (all capitals, V for U on public buildings), `serif` for books, `hand` for handwriting.
- Lights: torches and lamps are lit by baked lights in the floor's data (`glow`). A prop's own `lamp` costs speed, so at most two or three in a room, small. Matt also plays on a laptop with built-in Intel graphics: merge still parts, keep an area under about 250,000 triangles, and add no 3D `SubViewport`.

## The conceit (never explained)

The top level is the Heavens: the loft over a playhouse stage, where the thunder is rolled, the lightning is lit and the stars are wound along by hand. The weather of the Rome below is made there. A prompt-book lies open and the company is away. Other floors of the building know an **Ivy**. Here there is one trace of her: she is named for the wardrobe in the cast list, among the others. Add no more.

## Words

- The play is in `data/julius_caesar/play.json`, from Project Gutenberg's text, public domain. `Rome.speeches("3.2")` gives a scene. **Quote exactly**, from that file. Never quote from memory, and never use a modern edition's notes, a translation or a film.
- Our own words (labels, notes, prompts) are short, plain American English, in whole sentences, as `docs/writing.md` says: no jokes, no closing lines, and nobody remarks on anything strange. Quotations keep their own spelling. The text spells her Calphurnia. Our own labels say Calpurnia.
- Voices are in `data/voices/rome_<area>.json`, and in further files such as `rome_camp_quarrel.json` where an area has many. `tools/audio/voices.py rome_<area>` records them. Lines can be shortened to one or two verses but not reworded. Keep a file to 25 lines.

| Who | Voice | Who | Voice |
|---|---|---|---|
| Caesar | `bm_george` | Antony | `bm_fable` |
| Brutus | `bm_lewis` | Octavius | `am_michael` |
| Cassius | `bm_daniel` | Calpurnia | `bf_isabella` |
| Casca | `am_fenrir` | Portia | `bf_emma` |
| Soothsayer | `am_onyx`, speed 0.85 | Lucius | `am_liam` |
| Decius, Artemidorus | `am_eric` | Cinna the poet | `am_puck` |
| Citizens | `am_adam`, `af_nova`, `am_echo`, `af_kore` | The prompter | `bf_lily`, quiet |
| Messala, Titinius, Pindarus, Lucilius | `am_adam`, `am_eric`, `am_liam`, `am_michael` | Caesar's ghost | `bm_george`, effect `slow` |

## Sharing

`Rome.of(self)` is the floor (`game/props/rome/rome.gd`), and null when a prop is tested alone.

- `Rome.play(self, "3.2")` when the player has finished a scene's activity. A playbill beside the elevator on every level keeps count.
- `rome.tell(&"speech", {"side": "antony"})` sends news, and `rome.news` hears it. `rome.memory` is saved. After a `speech`, the pegs in the model Forum under the trap of the Heavens stand round the rostra.
- `rome.storm`, `rome.set_storm(x)`, `rome.strike(strength)` are the weather. `rome.lightning` lets a prop answer a flash.
- `rome.when_unseen(self, at, action)`: things change by themselves only while nobody is looking.
- `RomeFlame.add(parent, at, height)` puts a flame anywhere. `rome_flame.gd` and its small children (`rome_oil_lamp`, `rome_lamp_stand`, `rome_torch`, `rome_brazier`) are ready-made.
- Pots, bread, fruit and baskets are scans, packed by `tools/rome/finds.py` into `rome_pots` and `rome_food`. In a layout, `find("jug_clay", x, y, z)` places one among a prop's boxes and `heap([...], count, ...)` piles them up. In a script, `RomeFinds.mesh("jug_clay")` gives the mesh. A kit has one picture, so all its finds in a prop are drawn as one thing. Don't build food or pots from code.
- Wood is `WOOD` (planks), `DARKWOOD` (oak) or `LOG` (bark). The guests in Caesar's dining room are carved and draped by `tools/rome/caesar_guests.py`.
- Ready props, in `tools/floors/julius_caesar.py`: `rome_column`, `rome_column_painted`, `rome_column_tall` (7.75 m), `rome_standing`, `rome_orator`, `rome_grieving`, `rome_seated`, `rome_bust`, `rome_caesar_bust`, `rome_bench`, `rome_stool`, `rome_table`, `rome_amphora`, `rome_brazier`, `rome_torch`, `rome_oil_lamp`, `rome_lamp_stand`, `rome_letters`. Bare models: `rome_bier` (a body under a crimson cloth) and the other `rome_<figure>`, plus `lion_head`, `bull_head`, `ornate_medieval_dagger`, `brass_goblets`, `brass_vase_02`, `ceramic_vase_02`, `ceramic_vase_04`, `folding_wooden_stool`, `wooden_bowl_01`, `treasure_chest`, `stone_fire_pit`.

## Plan

Coordinates are `[x, z]`, storeys are 4 m apart and the plan repeats. Ceilings are 3.75 m on 31 to 33 and 5.2 m on 34. The painted sky (`rome_sky`) is the ceiling out of doors, and `rome_horizon` is a wall painted as far hills.

| Place | Rectangle [west, north, east, south] |
|---|---|
| Elevator core | -8, -5, 8, 1.3 (opening at x 0, z 1.3) |
| Stairs | 8.15, -4.9, 10.65, 1.3 (feet at z 1.3, arriving at z -4.9) |
| Forum well | -6.2, 4.4, 6.2, 14.84, open from 31 to 32's sky |
| Openings in the walls at x -8 and x 8 | z 3.0, z 11.5 and z -8.4 (into the north room), each 2.2 m wide and 2.9 high |

Keep clear: 1.5 m in front of every opening and of the elevator, x 10.8 to 12.4 beside the stairs from z -6.5 to 3, and 1.2 m along every walk.

| Area | Where | Scenes | What there is to do |
|---|---|---|---|
| `forum` | 31, 32: -8, 1.3, 8, 15 | 3.2, 2.3 | Speak to the people from the rostra, look at the bier and the mantle, count out Caesar's bequest, wait with Artemidorus, read the sundial, set back the water clock |
| `street` | 31: -20, -15, -8, 15 | 1.1, 3.3 | Mend shoes, take the scarves off the images, finish Cinna's verse and answer the crowd, bake a loaf, stir the stew, sit for a haircut, play knucklebones |
| `tiber` | 31: -8, -15, 8, -5 and 8, -15, 20, 15 | 1.2 | Offer the crown, ask the soothsayer, swim the river with Cassius, race a chariot, fish, skip pebbles |
| `brutus` | 32: -20, -15, -8, 15 | 2.1, 2.4 | Compare the letters, take the conspirators' vote, point the sword to the east, answer Portia, weave, take honeycomb |
| `capitol` | 32: -8, -15, 8, -5, 7.75 m high | 1.3, 3.1 | Hear the motions from Caesar's chair, vote with a pebble, meet the portents of the night before, count the daggers, scrub the stain |
| `caesar` | 32: 8, -15, 20, 15 | 2.2 | Piece Calpurnia's dream together, read the birds and the sacred chickens, go to the Senate or stay at home, turn the cipher wheel, open the strongbox |
| `camp` | 33: -20, -15, -8, 15 | 4.2, 4.3 | Take a side in the quarrel, argue over the map, read by the taper until the ghost comes, play the lute, drill the guard, choose the password, pay the army, play dice |
| `field` | 33: -8, 1.3, 8, 15 and 8, -15, 20, 15 (the Capitol is behind the wall) | 4.1, 5.1 to 5.5 | Go through the list of those to die, trade words before the battle, fight it on the table, look out for Pindarus, say you are Brutus, lay the sword on the rock |
| `heavens` | 34: -20, -15, -8, 15 and -8, 1.3, 8, 15 | the weather and the stars | Work the storm from a cue sheet, roll the thunder, throw resin for lightning, turn the stars and the moon, hang Caesar's comet, make the sun rise |
| `tiring` | 34: -8, -15, 8, -5 and 8, -15, 20, 15 | the company's rooms | Play any scene in the toy theater, read the prompt-book, print a playbill, dress the wooden actor, try on costumes, open the chest of errors |

## Changing an area

- `tools/floors/rome_<area>.py` has `PROPS`, `place()` and `VIEWS`, as `julius_caesar.py` explains, and `tools/floors/julius_caesar.py` puts the floor together. Edit the Python, not the JSON.
- Ids on the floor start with the area's name, and kinds of prop with `rome_<area>_`. Scripts are `game/props/rome/<area>_*.gd` with classes `Rome<Area>...`. Words are in `data/documents/rome_<area>.json` and `data/voices/rome_<area>.json`, sounds in `tools/audio/rome_<area>.py`, pictures drawn by `tools/rome/<area>_*.py`, tests in `tests/test_rome_<area>.gd`, based on `RomeSuite`.
- An area that gives `rooms` for a storey replaces the bare room there, so give rooms that cover its whole rectangle. It may add its own inner walls. The outside walls belong to the shell.
- The fallen on the field are one prop, `rome_field_fallen`. `tools/rome/field_fallen.py` carves ten poses and what they dropped (`--look` draws them), and `field_fallen_places.py` lays out 57 of them from `FIGHTS`, `HEAPS` and `LONE`. It reads the ways and what else stands on the field and keeps them free, so run it again after moving anything there. Only the heaps are solid. Each pose has a plainer `_far` model for beyond 5.5 m, and equal ones are drawn together: they add 30 to 40 draws and 110,000 to 160,000 triangles to a view. They are lit like loose things and not baked. The views are `rome_field_fallen_*`.
