# Skyrise

First-person exploration of a huge, empty Manhattan skyscraper at blue hour. Every floor has its own layout and something to do, and the windows look out over a silent city.

The game is in early development. So far you can walk a grey-box lobby, ride the elevator and explore a grey-box office on level 30.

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

The game saves by itself on arrival at a floor, every 30 seconds and when you quit.

## Work on it

| Command | What it does |
|---|---|
| `scripts/generate` | Rebuilds floors and props from `data/` |
| `scripts/test` | Runs the tests without a window |
| `scripts/shots` | Saves pictures of fixed views to `out/shots` |
| `scripts/bench` | Measures speed and graphics memory on fixed routes |
| `scripts/bake FLOOR` | Bakes a floor's lighting (the game does not use the result yet) |

The last three draw on an invisible display and need `sway` and Xwayland.

See [docs/design.md](docs/design.md) for the design and [CLAUDE.md](CLAUDE.md) for the working rules. Every asset's source and licence is in [docs/assets.csv](docs/assets.csv).
