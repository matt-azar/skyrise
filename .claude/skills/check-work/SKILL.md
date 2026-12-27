---
name: check-work
description: Test and look at a change before calling it done. Use after any change to the game, when writing tests, when a test fails, or when pictures of the game are needed.
---

# Checking a change

## Tests

```bash
scripts/test                 # everything
scripts/test bowling_lanes tv   # names containing either
scripts/test every_seat      # one test over all floors
scripts/test --changed       # what your changes since origin/master can break
```

Run the tests of what you changed while you work, and `scripts/test --changed` before landing. It chooses a floor's own tests when only that floor's files changed, and everything when something shared did.

Several copies of the game each run many tests, with floors kept in memory and the clock going as fast as the computer can. A test that fails there runs again in a game of its own at normal speed, and only that result counts. If yours is listed under "Again" but then passes, find out why, because it wastes a minute of every run:

- It depends on real time: a sound's position, `Time.get_ticks_msec()`, another thread, or something loading in the background. Prefer `get_tree().create_timer()` and `delta` in the game. If it has to be real, put `# At real speed: why.` on the line above the test's `func`.
- An earlier test left something behind, such as a `static var`.

`SKYRISE_TEST_LOGS=/tmp/logs scripts/test` keeps the logs, with how long each test took.

If a copy crashes, `propagate_notification()` on the wrong thread is only Godot's crash handler telling the scene from another thread. The cause is in the backtrace below it, so keep the log.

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

Files are `tests/test_<floor>_<area>.gd`. If a floor's files and tests go by another name than its id, add that name to `OTHER_NAMES` in `tools/changed_tests.py`, or `--changed` can miss them. They extend `TestSuite` (`tests/test_suite.gd`), and every `test_` method runs in a game of its own.

```gdscript
extends TestSuite
## The gym's scoreboard.


func test_gym_scoreboard_counts_and_remembers() -> void:
	await start_on(18)
	var board := game.floors.floor_root.get_node(^"Generated/Props/HallScoreboard") as Prop
	# Use it, check it, then capture() and restore() it.
```

- Ids become node names in PascalCase: `hall_scoreboard` is `HallScoreboard`.
- `start_on(level)` starts the game in the elevator at that level, facing out. `start_game()` starts in the lobby, and is for tests of the lobby, of saves and of rides.
- Wait with `wait_until(condition, seconds, what)`, not a fixed time. The seconds are on the game's clock, not the wall's. The exception is something another thread reads or works out: wait for that with `wait_for_work`, whose seconds are real.
- A test over every floor needs `parts()`, so that the floors run side by side.
- Use things through `use(thing, what)`, which looks at them and presses the key, at least once for each new kind of thing. That catches handles a player can't reach.

## Layout

`scripts/survey FLOOR` walks and measures a floor without a graphics card, and writes `out/survey/FLOOR/report.txt`: doorways nobody fits through, doors that hit things on both sides, props in walls or in the air, and surfaces in one plane, which flicker. `scripts/survey --rooms FLOOR` adds a plan of each storey and two pictures of every room. Take one floor at a time, because it needs about 4 GB. Doorways a script fills on purpose (hidden doors, tanks, belts) are listed too.

## Pictures

Tests don't see. For anything visible, take pictures and look at each one.

1. Add views to `shots` in `data/views.json`, named `<floor>_<what>`: `level`, `at` as `[x, y, z]` with eyes at y 1.67, `yaw` (0 looks north, 90 west, 180 south) and `pitch`. On a floor with several storeys, `level` picks the storey that y counts from.
2. Run `scripts/shots --only=<floor>_`, or `.claude/skills/cloud/picture.sh <floor>_` in the cloud. They go to `out/shots/`, which git ignores.
3. Look for: things floating or sunk in the floor, gaps between walls, flickering surfaces in the same place, words that are cut off or mirrored, checkerboards or plain gray where a texture is missing, and rooms that are empty or don't match the floor's look.

`scripts/gallery FLOOR` pictures every kind of prop on a floor by itself, on sheets with names, sizes and triangles. Use it to find props that look like stand-ins. `scripts/gallery --models NAME` pictures a model from `art/models`.

A view with `"station": "Generated/Props/<Node>/Station"` and `"use": true` shows what the player sees while using it.
