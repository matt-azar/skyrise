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
| `scripts/test` | The whole suite takes half an hour or more, not the 20 seconds in CLAUDE.md. Test by name while you work, and run everything once in the background before you push: `scripts/test >/tmp/test.log 2>&1` |
| `scripts/shots` | Needs sway and a graphics card. Use `.claude/skills/cloud/picture.sh TEXT` instead |
| `scripts/bake`, `scripts/bench` | Not possible. Leave them for dellpc and say so when you finish |
| `scripts/notes` | Usually can't reach the private notes, and then says "No open notes." even when there are some. See the `dev-notes` skill |

Run one Godot job at a time when a floor is large. A picture of the hotel can need 10 GB of memory.

## Tests that fail only here

- "Timed out waiting" can mean the machine was too slow, because tests wait in real seconds. Run that test again by itself with nothing else going.
- The ride to a very large floor can still take longer than the 30 seconds it is given. The penthouse's has. If the floor isn't yours, check that it fails the same way on `master` and mention it when you finish. If it is yours, find out why it loads slowly.
- Any other failure is real.

`scripts/generate` works the same here as on dellpc. If it rewrites scenes of floors you didn't touch, don't commit them. Merge master first, since your copy of the generator is probably older than the scenes.

## Pictures

`picture.sh TEXT` renders each view in `data/views.json` whose name contains TEXT into `out/shots/`, at 960 by 540. Set `SKYRISE_SIZE=1920x1080` for one to show Matt. It takes about a minute for the first view and little more for each further one on the same floor, so take several at once. Add views for the thing you are building.

Shaders that read the depth texture (`hint_depth_texture`) find it empty here, because lavapipe loses it with antialiasing on. To check one, set `anti_aliasing/quality/msaa_3d=0` in `project.godot` for that picture, and don't commit it.

Cloud pictures are right about shapes, layout, words and missing textures. They are wrong about light on a floor that isn't baked yet, and say nothing about speed.
