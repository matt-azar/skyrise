# Skyrise

First-person exploration of a huge, empty Manhattan skyscraper at blue hour. Every floor has its own layout and something to do, and the windows look out over a silent city.

There are 113 levels, from B18 to 95, and every one is open. They hold a grand hotel, a working pipe organ in a Gothic cathedral, a casino, a shopping mall, an amusement park, a hospital, a base on the Moon, a subway that never opened and many more places. You can use most of what you find. There are no enemies, and nothing can be failed. When you have visited every other floor, the elevator's question mark leads to the ending.

The game is still being tested and tuned. There is no download to install yet, so it runs from this repository. It is made for a GTX 1660 Ti or better at 1080p. **Medium** and **Low** in the pause menu are for computers with built-in graphics.

## Play

You need [Godot 4.7](https://godotengine.org/download) on your PATH as `godot`, or set `GODOT` to its path.

```bash
git clone --depth 1 https://github.com/matt-azar/skyrise
cd skyrise
./play
```

The files take about 4 GB, and what Godot makes from them takes several more. The first start imports everything, which takes a while. `./play` is a Bash script for Linux.

| Option | What it does |
|---|---|
| `--new` | Ignores the save and starts in the lobby |
| `--level=30` | Starts at an elevator stop. Basement levels are negative |
| `--finale` | Tries the ending at once, with a save of its own |
| `--warm` | Gets every floor's shaders ready first, which can take minutes after an update |
| `--release` | Leaves out dev mode |

| Action | Keyboard and mouse | Gamepad |
|---|---|---|
| Walk, look | WASD, mouse | Sticks |
| Use | E or left click | A |
| Use what you carry | F or right click | Y |
| Put it down, or hold to throw it | Q | X |
| Turn it before your eyes | Hold R | Hold D-pad up |
| Sprint, crouch | Shift, Ctrl or C | Press left, right stick |
| Swim up | Space | Right shoulder |
| Choose a floor in the elevator | Number keys, with - for B | |
| Leave a computer or board | Esc | B |
| Pause | Esc | Start |
| Leave a note (dev mode) | N, or F1 at a computer | |

In the elevator, **?** goes to a floor you haven't visited, and the numbers go back to floors you have.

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
| `scripts/gallery FLOOR` | Pictures every prop of a floor alone |
| `scripts/bench` | Measures speed and graphics memory on fixed routes |
| `scripts/bake FLOOR` | Bakes a floor's lighting, which the game then uses |
| `scripts/reflections` | Looks for reflections that would paint a room black |
| `scripts/cctv` | Places a floor's security cameras and records their stills |
| `scripts/copy` | Gives a job its own working copy, and ends it |
| `scripts/city` | Rebuilds the city from `data/city/` |

`shots`, `bench`, `bake`, `reflections` and `cctv` draw on an invisible display and need `sway` and Xwayland.

A machine without a graphics card can run the tests and take pictures too. `.claude/skills/cloud` sets one up.

- [docs/design.md](docs/design.md) is the design, with a list of every floor. It gives away what is on them.
- [docs/writing.md](docs/writing.md) has the rules for words and for anything strange.
- The larger floors have a document of their own in [docs/](docs).
- [CLAUDE.md](CLAUDE.md) has the working rules. Every asset's source and licence is in [docs/assets.csv](docs/assets.csv).
