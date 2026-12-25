---
name: bake-and-bench
description: Bake a floor's lighting and measure frame rate and graphics memory on dellpc, the target computer. Use when the game warns that a floor changed since it was baked, a floor looks flat or unlit, a new floor lands from the cloud, or something runs slowly.
---

# Baking light and measuring speed

Both need dellpc's graphics card. In the cloud, don't try: list the floor as still to bake and finish the rest.

## Be careful with the card

- It is shared with other work, and dellpc overheats. Only one heavy job runs on the whole computer at a time. The scripts here wait for their turn, and until the computer is cool. A wait can be long, so run them in the background. Never end another job to get your turn. If the output says a job was paused for heat, measure again.
- Run heavy work that no script here does as `scripts/heavy COMMAND`. `SKYRISE_SKIP_TURN` is for Matt.
- While Matt is playing, keep off the card. Never stop the game or a program you didn't start.
- Bake in the checkout you are in, or in one copy from `scripts/copy`. Don't make a copy for each floor.

## Bake

1. Start from a clean, current `master` and run `scripts/generate`. The bake belongs to the exact scenes it was made from, so anything that changes them afterwards means baking again.
2. `scripts/bake FLOOR --draft` is a quick look. `scripts/bake FLOOR` is the final one.
3. **It worked only if the output says `baked FLOOR` and then `packed FLOOR`.** Packing compresses the light once, so nobody has to import it, and takes up to a few minutes. Check that `floors/FLOOR/light.res` isn't nearly empty.
4. Take pictures and look at them: `scripts/shots --only=FLOOR`. Look for black patches, light leaking under walls, blotches, and seams between pieces of wall.
5. Commit all three together: `lit.tscn`, `light.lmbake` and `light.res`. Never commit a `light.exr`. A floor merged from an older branch may still have one: run `scripts/pack_light`.
6. Baking makes Godot rewrite some `.import` files under `art/`. Undo those with `git checkout -- "art/*.import"` before you commit.

Don't bake a floor again without a reason. Baking the same data gives slightly different files, and every version stays in the repository for good.

A floor needs baking again after a change to its data, to `floor.tscn`, or to any prop scene it uses. The game warns "Floor X changed since it was baked" and shows it without baked light. After changing only a material's color there is no warning, but bake it anyway.

- A new floor's first bake often crashes or makes no lightmap, and leaves `light.lmbake` with under 1 KB. Run it again before looking further.
- A bake takes 1 to 7 minutes. Set `SKYRISE_TIMEOUT=2400` (seconds) for a floor of several storeys, or the time limit cuts it off.
- Unbaked floors get a faint light from the sky everywhere, which a bake leaves out. If a dark floor's corners go black, add `"faint_light": {"color": "#a9b0bf", "energy": 0.2}` to its data and bake again.
- Baked light stays in the public repository for good. If `light.res` is over about 15 MB, set `"light_detail"` below 1 in the floor's data and bake again. 0.7 cuts it to about half.

## Measure

`scripts/bench` flies every route in `data/views.json` at 1080p and writes `out/bench.json`. Give each floor a route through its busiest rooms.

- The target is High at 60 fps: `median_gpu_ms` and `slowest_1_percent_ms` under 16.7, with `graphics_memory_mb` under about 4500.
- Bake first, since an unbaked floor lights everything live and measures slower.
- The first run after new floors, or after a driver update, compiles shaders and shows single frames of seconds. Run it twice and use the second.
- Close other heavy programs. Check with `nvidia-smi` that nothing else is using the card.

`scripts/bench --parts=ROUTE` (with `--graphics=low` to try that choice) stands at each point of one route and times the card with lamps, reflections, props and lighting switched off in turn. Use it to find what a slow place spends its time on. A route with a `station`, and a `call` on its prop, measures something seen only from a seat, such as `julius_caesar_swim`.

Add `--lamps` after `--graphics=low` or `medium` to draw the baked lamps anyway, as High does. That shows what `LampLight` saves, and `scripts/shots` takes it too, to compare the look.

If a route is too slow, look at these first:

| Sign | Usual fix |
|---|---|
| Many draw calls | `"merge": true` on props with many parts, fewer separate pieces |
| Many triangles | `"lods": true` beside `"merge"`, which adds plainer versions for far away. Thin round rods need only 8 to 12 sides |
| Slow only near some lamps | Fewer `lamp`s and shadows, shorter reach. Move still light into the floor's data so it is baked |
| Too much memory | `tools/assets/compress.py` on new pictures, smaller textures |
| Slow everywhere on a floor of many rooms | `"walls_hide": true` in the floor's data |
| Slow with nobody using anything | Props working in `_process`, or screens that never stop drawing |
| One long frame, mostly drawing, on first entering a room | The room's reflection, drawn once. `game/core/room_reflections.gd` decides what is in it |

Measure again after each fix, and report the numbers before and after.
