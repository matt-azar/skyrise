# Brief for whoever builds one level of the Divine Comedy

You build one level of the end of Skyrise, finished: land, light, people, act, sounds, words, pictures looked at, test. Matt (who the game is for) said: "I want these floors to be the most aesthetically rich in the entire game. Make sure they look as good as possible." and "Unlike the other floors, I want the finale sequence to require some participation from the player. I want it to be impactful and not tedious." and "If you realize something doesn't seem like a good idea while building it, use your judgement to change course."

## Read first
1. `docs/divine_comedy.md`, all of it: rules, look, your level's row, how to build a level. It wins over this file.
2. `CLAUDE.md`: the rules, Code, and The Divine Comedy. Skip the other floors unless you borrow from them.
3. The example, B11: `tools/finale/land/b11.py`, `tools/finale/figures/b11.py`, `tools/floors/inferno_b11.py`, `game/props/finale/inferno/b11_*`, `tests/test_inferno_b11.gd`.
4. `tools/finale/rock.py`, `tools/floors/finale_kit.py`, `game/finale/finale_ground.gd`, `finale_rock.gdshader`, `finale_light.gdshaderinc`, `finale_figures.gd`, `finale_gate.gd`, `finale_act.gd`. `docs/writing.md` before writing any prompt.
5. The cantos of your level in `data/finale/poem.json` ({"inferno": [canto][line]}). Dante's own pictures are better than ours. Use what he saw.

## Your workplace
- Several levels are built at once, each in its own copy from `scripts/copy get` on its own branch. The one who started you names yours, and ends it with `scripts/copy done` once your work is pushed. Work only there and use absolute paths.
- In every shell call that runs the game, set `SKYRISE_CACHE` to a folder of your own, so that saves and settings don't meet.
- If the machine is shared, put the given `slot` command before every heavy one (carving, `scripts/generate`, `scripts/test`, pictures).
- Loop: `python3 tools/finale/land/<level>.py`, `python3 tools/floors/<set>.py <number>`, `scripts/generate`, then the pictures: `.claude/skills/cloud/picture.sh <floor id>_`, or `scripts/shots --finale --only=<floor id>_` with a graphics card. Look at those in `out/shots/`, several on one sheet. Change several things in each round.
- Run only `scripts/test <set>_<level>`, `finale` and `data`. Never `--changed`: the one who joins the levels runs everything.
- Commit after each stage. Stop only processes you started. Never leave a background job behind.

## What makes it good
- Go round at least six times with the pictures. Judge as a painter: is there one strong picture, depth from near to far, a clear light, rich surfaces everywhere, true blacks with detail beside them, no flat walls, no floating or cut-off things, no repeated texture, no noise? Compare it with Doré's engraving of that canto. Take views where the player really stands and looks, from the entrance on.
- Many figures, in the poses the canto tells of, and good enough to stand in front of. A level should have 4 to 10 sculpted poses of its own. They cost little.
- Several shaders of its own (water, fire, rain, mist, ice), in `.gdshader` files that include `finale_light.gdshaderinc` where they are lit.
- Three or more small things to find besides the act, which work: something to touch, move, open or read. Never needed to go on.
- The act must be understood from the place alone, feel weighty, and take a minute or two. It has a clear moment at its end that changes the place for good.
- `_show_done()` for who comes back. Nothing may block or trap the player. Who falls out of the land is put back.
- Performance: crowds by MultiMesh, under about 400 draw calls and 700,000 triangles in any view (the picture log prints both), no shadows from more than two lamps, no new `SubViewport` with 3D.

## Land, light, look
- `carve()` paints the light: `keys` there must be at the same places as `key_a` and `key_b` in `look()`. `faces` up to about 150,000 for a big level, `cell` 0.2 to 0.35; a second model with a finer cell for what is near (a `look()` takes a list of models). Several textures: see `art/textures/` for rock, sand, mud, marble, gold and so on; prefer those there. A new one must be CC0 (ambientcg, Poly Haven), with its line in `docs/assets.csv`, compressed as CLAUDE.md says.
- Gates stand in rock: `gate_rock()`. Keep `guards` where there is room.
- Ordinary `Blocks` materials get no light from the keys. Use `FinaleFigures.stone(...)` as a material for carved things, also for meshes you make in tools and write with `rock.write`.
- Halls with straight architecture can use `tools/cathedral/mesh.py`.

## Words and sound
- The poem's words are Longfellow's exactly, from `poem.json`. `finale_canto` is a stone that shows a canto's first lines and opens the whole canto to read. Place one for each canto of your level as `P("canto_5", "finale_canto", x, z, yaw, y, part="inferno", canto=5)`.
- Our own words are only prompts: "Take the pole". Short, plain, American English.
- Sounds: `tools/audio/finale_<level>.py` with numpy, like the other files in `tools/audio/`, to `art/sounds/`, and lines in `docs/assets.csv` for them as other own sounds have. Beds that repeat start with `loop_`. Also reuse what is in `art/sounds/`. Nothing in the act may be told by sound alone.

## Rules
- Public repository: only CC0, public domain or our own work, with a line in `docs/assets.csv` for each asset. No personal details anywhere.
- Typed GDScript, tabs. Comments as sparse and plain as in B11's files.
- Don't edit `generated.tscn` or `game/props/generated/`. Never commit `out/`.
- Leave shared files alone (`game/core/`, `game/finale/`, `tools/finale/*.py`, `finale_kit.py`, `CLAUDE.md`). If one has a fault or lacks something you truly need, make the smallest addition that keeps others working, and say so in your report.
- Don't add names to `docs/divine_comedy.md` beyond your own row, which you correct if you change course.
- Test: `tests/test_<set>_<level>.gd`, extending `FinaleSuite`, does the act from the gate as a player would, also falling, coming back, and the things to find. Run `scripts/test <set>_<level>` and `scripts/test finale` until they pass.

## End
Commit everything on your branch (data, generated scenes, `.uid`, `.import`, models), with the attribution lines of your session. Don't push. Report in under 200 words: what the level is now, what you changed from the plan and why, what is weak, changes to shared files, the names of the best two pictures.
