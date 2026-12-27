# The Divine Comedy

The end of the game: nine levels down, seven up, nine more up. **Inferno** is B10 to B18 (levels -10 to -18), **Purgatorio** 80 to 86 and **Paradiso** 87 to 95. Each level is a floor of its own: `inferno_1` to `inferno_9`, `purgatorio_1` to `purgatorio_7`, `paradiso_1` to `paradiso_9`.

It took the place of the penthouse. `./play --finale` tries it out at once: it has its own save, starts on B10 and borrows the visits of the real one. In dev mode, **Page Down** finishes a level's act and goes on, and **Page Up** goes back. The penthouse's floor stays in the repository for its props, which Limbo's castle and other floors use, and for their tests. Saves from before forget its two levels (`"closed"` in `data/building.json`).

`tests/test_finale_route.gd` plays the whole way, each level by its own test, closing the game and starting it again on the way. It comes in three parts, one for each set, or in one game with `SKYRISE_WHOLE_ROUTE=1`. Run it after any change to `game/finale/`.

## What Matt asked for

- "These floors are going to represent a sort of conclusion to the game (though the player can continue exploring after)."
- "Unlike the other floors, I want the finale sequence to require some participation from the player. I want it to be impactful and not tedious."
- "I want these floors to be the most aesthetically rich in the entire game. Make sure they look as good as possible." About 600 MB for all of it is fine, and more if needed.
- "If you realize something doesn't seem like a good idea while building it, use your judgement to change course."

## How it runs

- It opens when every other floor has been visited, on any of its storeys. Then the question mark in the main elevator goes to B10. The button for B10 works once the player has been there. All 25 levels are on the elevator's panel and diagram from the start, dim.
- The player can't leave the Inferno before its bottom, or Purgatorio and Paradiso before their tops. At the bottom of the Inferno an elevator waits with one button, 80. At the top of Paradiso one waits with the lobby.
- Within a set the player may walk back, but for the ferry on B10, which goes back only once the whole journey is done. Nobody goes back from one set to another.
- Afterward everything stays, and the main elevator stops at B10, 80 and 87.

`game/finale/` holds the rules. `Finale.of(node)` has them: `finish(level)`, `cross(level)`, `focus()`, `marks()`, `news`. It works the elevator. Nothing else should.

## Rules for a level

1. **One act**, a minute or two, once. It means something: the player does with their body what the circle, terrace or sphere is about.
2. **Nobody fails or dies.** Nothing repeats, nothing is timed, nothing asks for exact aim. A mistake costs a few seconds.
3. **Nobody is told what to do.** The place shows it: one light, one open way, one thing within reach. The lamp's flame leans toward `focus()`, and after the lamp is gone the light of the place does the same. A prompt says what the key does. Q puts the lamp down where the player stands and E picks it up (`FinaleLamp`). The player has it again on every new level, and once an act is done far from it.
4. **Never by sound alone**, and nothing has to be carried from another level.
5. The way on opens as part of the act and can be seen from it.
6. Everything but the way out can be passed by, and there is enough to look at to stay a while. Every level has small things to find that work, and none of them is needed.
7. The player's own hands are never shown. What they carry or move is seen by itself (Matt asked for this).
8. Coming back, the act is done and stays done. The place still works and still looks its best.

An act extends `FinaleAct`: `_build()` makes it, `finish()` when it is done, `focus()` where to turn, `_show_done()` for a player who returns. The prop's id on the floor is `act`. Ways between levels are `finale_gate` (ids `on` and `back`), placed with `gate()` in `tools/floors/finale_kit.py`. A gate is a carved stone doorway with a hooded or robed figure on each side (`guards=False` leaves them out where there is no room). Where the ground slopes away under one, write `*footed(gate(...))`, which puts worn stones under both sides (`finale_footing`). Give it rock to stand in with `gate_rock()` in `tools/finale/rock.py`, or a wall. It can be hidden in something larger with `bare`, or worked by a script with `go()`. The player comes out of the gate that leads back to where they were, facing its +Z, so keep 2.5 m in front of it clear. The doorway shows a stair in the Inferno and Purgatorio, and bright smoke in Paradiso.

Only one level is loaded at a time, behind a veil, so a hall may be as wide and as high as it needs, below ground or above. The tower and city are not seen from any of them until 95. Levels with an elevator (B10, B18, 80, 87, 95) keep its opening at z = 1.3 and the cab at `[0, 0]`.

## Look

One idea of light for each set, and one picture for each level that somebody would remember years later. Fill the frame: every wall, floor and ceiling is carved, worn, painted or lit. No bare boxes, no gray plaster, no flat colored planes. Something large, something at hand, and something far off, on every level.

**Inferno: Doré.** Black and ash, and one source of light. Engraved: strong rims, deep black, haze that separates near from far. Rock is cut and climbed over, never a box. Each circle has one color, and only one: B10 pale green daylight without a sun; B11 violet storm; B12 brown rain; B13 dull gold; B14 marsh green and two red flames; B15 red iron; B16 orange falling fire; B17 lead and gilding; B18 blue ice. The rooms get lower, narrower and colder, and the last is vast.

**Purgatorio: marble and dawn.** A white mountain in an open sea under a real sky. Every terrace has a cliff on one side and the sky on the other. The hour moves on by one step a level: 80 before sunrise, 81 gray morning, 82 smoke, 83 noon to moonrise in one lap, 84 dusk, 85 golden evening, 86 night with fire and then the sunrise in the garden. Warm stone, grass, mosaic and water.

All seven terraces are one mountain. East is +x on each. Going on, the mountain is on the left and the open sea on the right. On 80 and 83 the marble is `purgatorio_marble.gdshader` with the rock `hotel_marble_cream`, the second texture `reststop_grass` and a tint such as `#f3ebdf`. 82 has a version of it that knows the smoke, and the other terraces have shaders of their own. `purgatorio_low.gdshaderinc` has what makes the marble cheaper on Low. Sky and sea are the prop `heavens()`, which comes right after the ground, with `look(..., heavens={...})`: its values are at the top of `purgatorio_sky.gdshaderinc` and `purgatorio_sea.gdshader`, and `PurgatorioHeavens.of(self).blend(...)` moves the hour. The sea lies at 0 on 80, whose terrace is about 12 m up, then 60 m lower on each level, down to -360 on 86. 83 ends with a full, cream white moon low in the east and the last red in the west, and 84 opens with it.

**Paradiso: Giovanni di Paolo and Blake.** Lapis, gold leaf and light with no lamp to be seen. Circles inside circles. Each sphere has a color and a metal, and is lighter, larger and emptier than the one before. Curved floors, gilded ribs, painted stars. On 95 there is no more architecture, only light, and then a real window.

Pictures by Gustave Doré, William Blake and Giovanni di Paolo may hang or be carved where they belong. Check the rights of each scan: CC0 or public domain from a museum that says so, with a line in `docs/assets.csv`.

**No living people.** The dead are carved stone or metal in the Inferno, which move only as stone would: driven by wind, frozen, rolling. In Purgatorio they are carvings and voices. In Paradiso they are lights.

`tools/finale/figures.py` sculpts people in any pose, with cloth that falls by itself. Those of a level are in `tools/finale/figures/<level>.py`, and `--look` makes a picture of them. Whoever is left without an age, build, face, hair or beard gets their own from their name, so give only what matters: `"face": "grief"` (also `calm`, `stern`, `weeping`, `anger`, `fear`, `pain`, `sleep`), `"hair": "long"`, `"beard": 0.06`, or another `"seed"` for another person. `FinaleFigures` puts one or a crowd in the game, and each of a crowd differs a little. `tools/finale/plate.py` makes armor, helmets, crowns and shields for them. `FinaleFigures.look("bronze")` is their material: `ash`, `marble`, `limestone`, `bronze`, `gilt` or `ice`. A level with a shader of its own for its people should include `figure_carving.gdshaderinc`, which has the tool marks, dirt and shadows. They are good enough to stand in front of.

## The poem

The words are Longfellow's, exactly. `data/finale/poem.json` has all of it by part, canto and line (`tools/finale/poem.py`). Each level has stones with the cantos that take place there. Only cantos 3 to 8 of Purgatorio have none. The lines shown between two levels are in `crossings.json`. The whole poem is a book in the last room. Our own words are only prompts. Nothing explains the poem.

**As a book.** `FinalePoem.open(player, "inferno", 5, 31)` opens it in the library's reader at a canto and a line, and without them where the reader stopped. `FinalePoem.lines("inferno", 5)` gives the words of a canto. After changing `poem.json`, run `tools/finale/poem_book.py` and then `tools/finale/poem_pages.gd`. An export needs `data/finale/*.json.gz` in its include filter.

**As stones.** `P("canto_5", "finale_canto", x, z, yaw, y, part="inferno", canto=5)` stands a stone with a canto's first nine lines, about 1.2 m wide and 1.8 m tall, facing +Z like a gate. "Read" brings the eyes close to it, and the next lines of the canto are cut into it page by page, to its end. No book opens where there is none to be seen: only a real one in the room opens the reader. The Inferno has a leaning slab, Purgatorio a marble stele with a vine and a shell, Paradiso gold on lapis. Keep 1.5 m in front of it clear, and put it beside the way, where the light falls. `lines` sets how many it shows. `bare` leaves only the letters, for a wall of the level's own: give it the place of the wall and `y` for their lower edge. `stone` and `ink` change the colors, and `key_a` and `key_b` (0 to 1) dim the level's two lights on one that stands in shadow. `tools/finale/land/cantos.py` carves them. `finale_letters.gdshader`, which cuts or gilds any picture of letters, and `finale_lapis.gdshader` can be used for other things.

## Sound

`tools/audio/finale.py` makes what all levels share. The gate's slab, the veil between levels, taking the lamp, its going out and a mark leaving play by themselves. `loop_finale_inferno`, `loop_finale_purgatorio` and `loop_finale_paradiso` are quiet beds to lie under a level's own sounds, at -14 dB or less. Leave one out where the level is loud by itself, and on 93, which is nearly silent.

## Being light enough

It must hold 60 fps at 1080p on a GTX 1660 Ti, and still run on built-in Intel graphics. A view should stay under about 400 draw calls and 700,000 triangles, which `scripts/shots` prints for each picture. Crowds are `MultiMesh`, far things have simpler versions or are painted, and at most two live lamps cast shadows. No level has a `SubViewport` with 3D in it. Fire, water, rain, wind and sky are shaders in `.gdshader` files. Reuse a material before making one. Nothing runs in `_process` while nobody is near. `finale_detail` is 1 on High, 0.5 on Medium and 0 on Low, and shaders use it to leave work out. `scripts/bench --finale --route=inferno_1` measures a level.

## Changing a level

B11 is a good example to read first: `tools/finale/land/b11.py`, `tools/finale/figures/b11.py`, `tools/floors/inferno_b11.py` and `game/props/finale/inferno/b11_*`. Files are named after their level: `b11` in the Inferno, `p80` in Purgatorio and `d87` in Paradiso, but `p92` for 92 and, in the tools, also `p94` and `p95`.

1. **Land.** `tools/finale/land/<level>.py` describes the place as a distance function and calls `carve()` from `tools/finale/rock.py`. It takes some seconds, so try things. Rock, cliffs, ice, dunes, water beds, shells of marble and gold can all be made this way. A large level has up to about 150,000 `faces` and a `cell` of 0.2 to 0.35, with a second, finer model for what is near. Halls with straight lines, columns and carving are better built with `tools/cathedral/mesh.py`.
2. **Light.** It is painted into the land by `carve()`, so only B10 is baked, for the lamps in the castle's rooms. A level has two key lights with soft shadows and light from above and below, set by `look()` in `tools/floors/finale_kit.py`, which also sets the fog, the air and the sky. The `keys` of `carve()` must be at the same places as `key_a` and `key_b` there. `FinaleGround.of(self).shine("key_a", color, energy)` changes them while the player is there. A shader is lit by them only if it includes `game/finale/finale_light.gdshaderinc` and calls `finale_light()`. Ordinary materials get the light from above only, and live lamps, so carved things use `FinaleFigures.stone(...)`.
3. **People.** `tools/finale/figures/<level>.py`, then `figures.py NAME --look`. `FinaleFigures.look(...)` or `stone(...)` is their material.
4. **Floor.** A file for the level beside `tools/floors/<set>.py`, such as `inferno_b12.py`, `purgatorio_80.py` or `paradiso_87.py`, with a `build()`: `look()`, the gates, the act, other props, `looks()` for its views, then `level()`. Rooms and walls can be left out where the land is the place. `python3 tools/floors/inferno.py 12` writes that level alone. Its views go to `data/finale/views/`. Then run `scripts/generate`.
5. **Act**, in `game/props/finale/<set>/`.
6. **Sound**, in `tools/audio/finale_<level>.py`.
7. **Pictures.** `scripts/shots --finale --only=inferno_2_` takes the level's views, or `.claude/skills/cloud/picture.sh inferno_2_` without a graphics card. Look at each one as a painter would, and go round again until it is as good as this can be. Compare it with Doré, Blake or di Paolo. `"done": True` in a view shows the level after its act. After changing shaders, `tools/finale/shaders.gd` names those that don't compile.
8. **Test** the act the way a player does it, also falling, coming back and the things to find. Run `scripts/test inferno_b11` and `scripts/test finale`.

A player who falls out of the land is put back by the act, gently.

## Inferno

`tools/floors/inferno.py` writes the levels. Scripts are in `game/props/finale/inferno/` and start with their level, such as `b10_ferry.gd`. Tests are `tests/test_inferno_b10.gd` and so on.

| Level | Circle | The place | The act |
|---|---|---|---|
| B10 | Limbo. Cantos 1 to 4 | A dark wood of stone trees, a gate with the words over it, the river, and on the far shore a castle with seven walls and a green lawn under a light with no source. Cypresses, asphodels and ivy grow there (`land/b10.py places ivy` puts them down again after the walls change). Inside are the best rooms of the penthouse: library, study, listening room, model room and piano, all usable | **Commitment.** A guide in the wood holds out the lamp. Behind the gate a ferry waits. Whoever takes the pole and pushes off crosses by their own strokes, and it does not come back. For somebody who comes again by the elevator, it waits once more |
| B11 | Lust. 5 | A high black shaft with a ledge winding round it, past the ruins of a hall. In the middle stands a bright column of mist, and round it two rivers of souls rise into the light. Minos sits at the entrance. The two lovers pass close, and answer whoever calls to them. A book lies open, and torn cloth on the ruins can be let go | **Resistance.** Cross three gaps where the wind blows. It comes in gusts that can be seen far off, the cloth on the ruins stirs before them, and arches and pillars give shelter. A gust only pushes the player back to the last pillar |
| B12 | Gluttony. 6 | A low field of mud under an everlasting rain. Figures lie face down in it. At the end stands a hound of black stone with three heads, larger than a house | **Appetite.** Take up earth and throw it into each of the three jaws. Each closes as it is fed, and when all three do the beast lies down and the way is over its back |
| B13 | Greed. 7 | Two half circles of a ring, one side hoarders and one side wasters, in dull gold: coins trodden into the floor, stopped scales, purses of stone. A great wheel of Fortune turns overhead, with kings who rise and fall on it | **Futility.** Push a boulder all the way round until it meets another, pushed by nobody that can be seen. They strike, and the floor opens where they do |
| B14 | Wrath. 8 | A marsh at night, a tower, and across the water the iron walls of a city glowing red. Faces under the surface, bubbles | **Patience.** Light two flames in the tower. A third answers from across the water, and a boat comes. It comes only while the player stands still, and stops when they pace |
| B15 | Heresy. 9 to 11 | A cemetery of open stone tombs inside the walls, each with fire in it and its lid leaning. One is dark | **Burial.** Climb into the one tomb without fire, lie down, and the lid closes. Below is the stair |
| B16 | Violence. 12 to 17 | Three rings in one view: the red river, the wood of thorn trees that were people, and a desert under slow flakes of fire. It ends at a cliff | **Surrender.** Step off the edge. Something with a painted back comes up out of the dark and carries the player down in wide circles |
| B17 | Fraud. 18 to 30 | Eight ditches round a well, seen from above first as rings of light, like Doré's and Botticelli's. The last two of the ten are single people on the bank by the well. Flames that speak, people with their heads turned back, gilded monks | **Weight.** Five bridges are whole. The sixth is broken, and the way leads down among the hypocrites, who let nobody through but their own. Put on a gilded cloak of lead. Every step is slow, along their road and over a fallen bridge, until the well with the giants, where it falls off |
| B18 | Treachery. 31 to 34 | Giants stand round a well. Below is a lake of ice with faces under it, and a wind. In the middle, too large to see at once, the one with three faces | **Reversal.** Climb down his flank through the ice. Halfway, down becomes up, and the player climbs out at his feet, under stars seen through a small round hole. The elevator is there |

On B18 broken ice lies by the way (`b18_shards.gd`). A piece can be thrown over the lake, which sings where it is struck.

The lamp weakens with each circle. By B18 it has less than half its light.

## Purgatorio

`tools/floors/purgatorio.py`, `game/props/finale/purgatorio/` (`p80_pride.gd`), `tests/test_purgatorio_80.gd`.

An angel's sword has cut seven marks, seen as seven lines of light in the air before the player. The first steps are heavy (`Player.pace`), and each act takes one mark away, so walking gets quicker and Space jumps higher. `Finale` does that. `PurgatorioMark` shows them and how each one leaves.

| Level | Terrace | The place | The act |
|---|---|---|---|
| 80 | Pride. Cantos 1 to 12 | The elevator opens on a beach before dawn: reeds, a still sea, four stars, the mountain. A path doubles back up to three steps of white, black and red stone and Peter's gate, where a stone angel cuts the marks and two keys turn. Then the terrace, with a wall of white marble reliefs so good that they seem to move, and more under foot | **Humility.** Take a stone on the back. The view is bent down to the floor, where the carvings of the proud lead the way. At the end it fits an empty place in the wall, the back straightens, the sun comes up out of the sea and gold runs along the reliefs |
| 81 | Envy. 13 to 15 | A bare terrace of livid stone under high gray cloud. Sixty figures in cloaks of the same color lean on one another against the cliff, eyes sewn shut with wire. In the middle the terrace has broken into slabs that stand on stumps over the mist | **Trust.** Hold a key to shut your eyes, or tap it. Only then a thread of light shows which slabs hold. The others tilt and fall, and a hand of light brings the player back. On the far side the eyes open on the sun, and the wires fall |
| 82 | Wrath. 15 to 17 | A flagged terrace over the sea, and a bank of black smoke across it. Stone people walk into it in a row, each with a hand on the shoulder before | **Release.** A knot of seven tarred ropes hangs glowing at the heart of it, over a mosaic. Take each loose end and haul: hold E or walk backward. Each rope clears one side of the smoke, and between two of them one of the six visions stands in a bubble. With the last there is the whole mountain across a bay. A bell pushes the smoke back, Marco speaks, and later there are a brazier to blow on, olive trees and cypresses, a bench and a lark's nest |
| 83 | Sloth. 17 to 19 | A white track right round the mountain under an open sky, 210 m to a lap: a bridge over a waterfall, steps, pines, a colonnade, a cliff that leans over. In its wall runs a relief of people larger than life. They move only as the player moves, keep abreast, and come out of the wall until some run on the track | **Effort.** Run one lap. The hour goes with the runner: noon, the sun setting in the west, and a moon that rises and keeps pace until it is full over the sea in the east. The sun stands in the north at noon, as it does for Dante. Stopping stops it, and nothing is lost |
| 84 | Avarice. 19 to 21 | Dusk, under a full moon. Figures lie face down in the dust. In the dust is the building, drawn 26 m long by its lit windows, each floor the player knows in its place, the basement below the street. Three reliefs in the cliff show Midas, Crassus and Saint Nicholas. Pope Adrian lies apart, with his crown and keys | **Sacrifice.** Give up a favorite. The floors where the player has spent the most time are brightest and have a flame (`Finale.favorites`). Holding the key puts one out, and `Finale.give_up`. Letting go brings it back. What is left of it flies to the stair and lights the way on. The mountain shakes, and Statius gets up. The floor itself is not lost and can still be visited. Its window stays dark on 94 |
| 85 | Gluttony. 22 to 24 | An orchard on a wide terrace over the sea at golden evening. In its middle stands a tree that tapers downward, in a pool whose water rises through the leaves to the rock above. The starved reach for its fruit | **Restraint.** A bough bends down and offers a ripe fruit. It may be eaten, which does nothing but let another ripen. Laid in the ring of open earth, covered and watered, it grows in 20 seconds into a tree whose boughs wind up as a stair to the next doorway |
| 86 | Lust, and the garden. 25 to 33 | A narrow terrace at night over a dark sea, and a wall of fire across it, 11 m deep, with people walking in it. An angel, Dante and Virgil stand before it in white marble. Behind it a stair climbs through the rock to the garden: a forest in mist with seven flames, a stream that is clear to the bottom, and the procession in marble, gold and enamel, with the griffin, the car and Beatrice. The bare tree flowers when the car is touched, and both rivers can be drunk from. Past the last steps the garden breaks off over the sea, and the arch to 87 stands there with the moon in it | **Courage.** Walk into the fire. The view shakes, and within it is a white, quiet hall that does not burn. There the last mark leaves. On the far side the lamp goes out for good (`put_out_lamp`), and in the garden the sun comes up out of the sea (`P86Scene.hour`) |

## Paradiso

`tools/floors/paradiso.py`, `game/props/finale/paradiso/` (`d87_moon.gd`), `tests/test_paradiso_87.gd`.

Each act asks for less than the one before. The light of the place leans toward what matters, as the lamp's flame did.

**What its levels share.** The gate between them is gold rings round a slab with the nine heavens on it, without guards. Its `finale_gilt.gdshader` is lapis with gold leaf. It can also be the `"shader"` of a model in `look()`: a stone (`rock`, `tint`) with metal leaf (`second_tint`, such as `#f29a2e` for gold or `#c9d4e6` for silver) where `paint` is 1. `FinaleSouls.crowd(places, color, size)` are the blessed, who are lights. A script can move, color and dim each one. `FinaleMotes` are specks in the air that drift toward `focus()`, which is how the place leans. Every level has them.

**How the light grows.** The average brightness of a level's main picture (0 to 1), and how wide it is. Lapis `#16244d` is the shadow everywhere, never black. Gold thins out going up.

| 87 | 88 | 89 | 90 | 91 | 92 | 93 | 94 | 95 |
|---|---|---|---|---|---|---|---|---|
| 0.30 | 0.35 | 0.40 | 0.48 | 0.45 | 0.58 | 0.65 | dark | a point, then white |
| 45 m | 55 m | 65 m | 80 m | 100 m | 130 m | 52 m, 230 m high | | |

| Level | Sphere | The place | The act |
|---|---|---|---|
| 87 | Moon. Cantos 1 to 5 | The last piece of the garden, with a laurel and a stream that falls upward, hangs inside a leaning pearl. Dim veiled faces lie under its nacre and turn after the player. Below is a painted lapis well, and above a gallery round the opening, with the cantos, three mirrors and the way on | **Letting go.** Step off the edge. The fall slows, stops before a face and becomes a rise, through a cloud to the gallery. Afterward the gallery's edge lets the player down again |
| 88 | Mercury. 5 to 7 | A round hall 55 m across: a black pond under a silver dome engraved with Mercury's path, forty-eight niches, and the eagle's flight from Troy to Justinian as a frieze. The pond's reflection is a copy of the hall, upside down below the water (`d88_mirror.gdshaderinc`), so anything added to the hall needs its copy: see `mirror()` in `d88_pond.gd` | **Attention.** Kneel (crouch) anywhere on the rim. Lights gather like fish and lay a path of stones to the island. Rising only pauses it. The bowl, the armillary, the feather and the book of laws can be used |
| 89 | Venus. 8, 9 | A rose from within: four rings of alabaster petals with gilded edges, open to a lapis sky with the morning star. The shadow of the earth lies on the floor and ends in a point at the dais. Lovers and troubadours in low relief stand round it. Souls wheel in rings over a winged instrument with thirteen strings | **Creation.** Play anything. Each note is a color and calls a ring of lights into one petal of a great rose in the air. After twelve the rose sings them back, the hall opens, and the player's own figure stays (`d89:notes`) |
| 90 | Sun. 10 to 14 | Twenty-four lamps in two rings, and round them a clock of gold as large as the hall | **Sharing.** Light one lamp. The other twenty-three take the flame from it, and the clock starts |
| 91 | Mars. 14 to 18 | A crater in red dusk, ringed by eight kneeling warriors, with a stair up a crag to where two colossal beams of white dust cross in a gold circle | **Joining.** Stand still where the beams meet. The player's own light becomes one of the sparks, and the upright beam lifts the player to the way on |
| 92 | Jupiter. 18 to 20 | White silver. Birds of light over a page as large as a field | **Speech.** At the well of ink, write any word on the empty line. The lights form it in the sky, and its last letter becomes an M, and the M an eagle, on whose wing the way leads up. The word stays (`finale:word`) |
| 93 | Saturn. 21, 22 | A round cloister of 36 bays, 52 m wide, in pale gold and lapis. Its floor is the seven heavens so far, and outside it Saturn's rings tilt off into the light. A golden ladder in the middle goes up 230 m to a crown with the gate. No music, and hardly a sound but the player's own | **Silence.** Climb with forward. With each rung the body weighs less and the rungs lie further apart, until the player only has to look up. "Go down" at the crown's opening floats back to the floor |
| 94 | Fixed stars. 22 to 27 | The whole sky, the seven spheres far below, and at the rail of a gilded ring the building, small enough to hold, with a window for every floor visited | **Recognition.** Reach for it, and the windows light one after another in the order they were visited. The one given up stays dark |
| 95 | The point, and the rose. 28 to 33 | A point of light with nine rings of fire. Then a white rose the size of an arena, with one empty seat. Then a real window, over the real city at night | **Return.** Touch the point, and the nine rings begin to move. Sit in the empty seat. The dark window comes back, and then the windows of the city, and they stay on for good. The book lies there, and the elevator to the lobby is open (`Finale.end`) |

## Checking

`tests/finale_suite.gd` starts a game with the finale. `tests/test_finale.gd` has the route, the locks and the saves. Each level's own test does its act the way a player would, from the gate, and must not call `finish()` itself.
