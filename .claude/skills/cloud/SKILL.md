---
name: cloud
description: Set up and work in a cloud container, or any machine without Godot or a graphics card. Use at the start of a cloud session, and when godot is missing, or tests and pictures are very slow or time out.
---

# Working on Skyrise in the cloud

## Set up

Run this once, in the background, while you read the code. The first import takes two to three minutes.

```bash
.claude/skills/cloud/setup.sh
```

## What is different here

| Job | In the cloud |
|---|---|
| `scripts/test` | The whole suite takes about 16 minutes on 4 cores. Test by name while you work, and run `scripts/test --changed >/tmp/test.log 2>&1` in the background before you push |
| `scripts/shots` | Needs sway and a graphics card. Use `.claude/skills/cloud/picture.sh TEXT` instead |
| `scripts/bake`, `scripts/bench` | Not possible. Leave them for dellpc and say so when you finish |
| `scripts/notes` | Usually can't reach the private notes, and then says "No open notes." even when there are some. See the `dev-notes` skill |

Run one Godot job at a time when a floor is large. A picture of the hotel can need 10 GB of memory. The Pequod with baked light needs over 13 GB: ask for about 8 views at a time, or the job is killed partway.

`picture.sh` ends a game that is still open 90 seconds after its last picture, or after an hour (`SKYRISE_PICTURE_LIMIT`, in seconds), and closes its Xvfb. "Aborted" after the pictures are saved comes from the software driver. The pictures are fine.

If `picture.sh` ends with "Illegal instruction" before any picture, the driver kept shaders made for another processor. Run it with `MESA_SHADER_CACHE_DIR=/tmp/mesa`, a new empty folder.

Shaders that read the depth picture (`hint_depth_texture`) get a blank one here, so thin water looks deep and solid black. Judge such water on dellpc, or hide it to see what is under it.

## Tests that fail only here

Tests wait on the game's own clock, so a slow machine no longer makes them time out. Treat every failure as real. If it isn't from your work, check that it fails the same way on `master` and mention it when you finish.

`scripts/generate` works the same here as on dellpc. If it rewrites scenes of floors you didn't touch, don't commit them. Merge master first, since your copy of the generator is probably older than the scenes.

## Pictures

`picture.sh TEXT` renders each view in `data/views.json` whose name contains TEXT into `out/shots/`, at 960 by 540. Set `SKYRISE_SIZE=1920x1080` for one to show Matt. It takes about a minute for the first view and little more for each further one on the same floor, so take several at once. Add views for the thing you are building.

Shaders that read the depth texture (`hint_depth_texture`) find it empty here, because lavapipe loses it with antialiasing on. To check one, change High's `MSAA_2X` to `MSAA_DISABLED` in `Settings.GRAPHICS` (`game/core/settings.gd`) for that picture, and don't commit it. `project.godot` doesn't help, because `Settings` sets it again at the start.

Cloud pictures are right about shapes, layout, words and missing textures. They are wrong about light on a floor that isn't baked yet, and say nothing about speed.
