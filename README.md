# Skyrise

First-person exploration of a huge, empty Manhattan skyscraper at blue hour. Every floor has its own layout and something to do, and the windows look out over a silent city.

The game is in early development. So far you can walk a grey-box lobby, ride the elevator and explore an office on level 30, with the real Midtown Manhattan outside.

## Play

You need [Godot 4.7](https://godotengine.org/download) on your PATH as `godot`, or set `GODOT` to its path.

```bash
./play
```

`./play --new` ignores the save and starts in the lobby. `./play --level=30` starts at an elevator stop.

| Action | Keyboard and mouse | Gamepad |
|---|---|---|
| Walk, look | WASD, mouse | Sticks |
| Use | E or left click | A |
| Sprint, crouch | Shift, Ctrl or C | Press left, right stick |
| Leave a computer or board | Esc | B |
| Pause | Esc | Start |
| Leave a note (dev mode) | N, or F1 at a computer | |

The game saves by itself on arrival at a floor, every 30 seconds and when you quit.

## Dev mode

`./play` starts in dev mode, which is the same game plus a way to leave notes. `./play --release` leaves it out, and an exported game never has it.

1. Press **N** and look at anything: furniture, a wall, a light, the elevator, a building outside. It is outlined and named. The mouse wheel reaches things behind it, such as the city through a window.
2. Click, type what should change and press Enter.
3. Press N again to see your open notes pinned in place. Click one to edit or delete it.

At a computer, press **F1** instead and point with the mouse. Notes are saved in `dev_notes/` with pictures, and git ignores that folder because this repository is public. They sync between computers by themselves through a private repository, which needs [gh](https://cli.github.com) signed in.

## Work on it

| Command | What it does |
|---|---|
| `scripts/generate` | Rebuilds floors and props from `data/` |
| `scripts/test` | Runs the tests without a window |
| `scripts/test --changed` | Runs only the tests that your changes can break |
| `scripts/notes` | Lists open dev notes, and closes them |
| `scripts/shots` | Saves pictures of fixed views to `out/shots` |
| `scripts/bench` | Measures speed and graphics memory on fixed routes |
| `scripts/bake FLOOR` | Bakes a floor's lighting, which the game then uses |
| `scripts/city` | Rebuilds the city from `data/city/` |

`shots`, `bench` and `bake` draw on an invisible display and need `sway` and Xwayland.

See [docs/design.md](docs/design.md) for the design and [CLAUDE.md](CLAUDE.md) for the working rules. Every asset's source and licence is in [docs/assets.csv](docs/assets.csv).
