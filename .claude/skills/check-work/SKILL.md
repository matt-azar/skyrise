---
name: check-work
description: Test and look at a change before calling it done. Use after any change to the game, when writing tests, when a test fails, or when pictures of the game are needed.
---

# Checking a change

## Tests

```bash
scripts/test                 # everything
scripts/test bowling_lanes   # names containing "bowling_lanes"
scripts/test every_seat      # one test over all floors
```

Run the tests of what you changed while you work, and everything once before landing. In the cloud the whole suite is slow, so see the `cloud` skill.

A test also fails if Godot prints an error while it runs, even when every check passed. Read the log above the summary for the first `ERROR` line.

Tests over the whole building that new work often breaks:

| Test | Usual cause |
|---|---|
| `test_building` | A room too full to walk in, a station behind something, a blocked doorway, a hole to the outside |
| `test_seats` | Something solid where the sitter's head goes |
| `test_shared`: documents fit | Too many words for the paper's size |
| `test_shared`: voice lines | `tools/audio/voices.py` hasn't recorded a line |
| `test_data`: scenes match data | `scripts/generate` wasn't run after a change or a merge |
| `test_sound` | A sound named in code has no file |

Fix the cause. Never loosen or skip a test to make it pass.

## Writing a test

Files are `tests/test_<floor>_<area>.gd`. They extend `TestSuite` (`tests/test_suite.gd`), and every `test_` method runs in a game of its own.

```gdscript
extends TestSuite
## The gym's scoreboard.


func test_gym_scoreboard_counts_and_remembers() -> void:
	await start_game()
	await game.floors.load_floor(18)
	game.elevator.place_at(18)
	var board := game.floors.floor_root.get_node(^"Generated/Props/HallScoreboard") as Prop
	# Use it, check it, then capture() and restore() it.
```

- Ids become node names in PascalCase: `hall_scoreboard` is `HallScoreboard`.
- Loading a floor directly is much faster than `ride_to`.
- Wait with `wait_until(condition, seconds, what)`, not a fixed time.
- Use things through `use(thing, what)`, which looks at them and presses the key, at least once for each new kind of thing. That catches handles a player can't reach.

## Pictures

Tests don't see. For anything visible, take pictures and look at each one.

1. Add views to `shots` in `data/views.json`, named `<floor>_<what>`: `level`, `at` as `[x, y, z]` with eyes at y 1.67, `yaw` (0 looks north, 90 west, 180 south) and `pitch`. On a floor with several storeys, `level` picks the storey that y counts from.
2. Run `scripts/shots --only=<floor>_`, or `.claude/skills/cloud/picture.sh <floor>_` in the cloud. They go to `out/shots/`, which git ignores.
3. Look for: things floating or sunk in the floor, gaps between walls, flickering surfaces in the same place, words that are cut off or mirrored, checkerboards or plain gray where a texture is missing, and rooms that are empty or don't match the floor's look.

A view with `"station": "Generated/Props/<Node>/Station"` and `"use": true` shows what the player sees while using it.
