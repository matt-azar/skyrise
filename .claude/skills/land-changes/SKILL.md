---
name: land-changes
description: Commit, merge and push work in this repository without breaking other floors or losing their baked light. Use before committing generated scenes, when merging master, resolving conflicts, pushing, or finishing a floor.
---

# Landing changes

Several agents often work here at once, on different floors. The default branch is `master`.

## Commit

- Commit data and the scenes generated from it together: `data/`, `floors/<id>/`, and the changed files in `game/props/generated/`.
- Add files by name. Check `git status --short` first. Changing another floor's `generated.tscn`, or a prop it uses, makes its baked light out of date, so be sure that you meant to.
- After changing how the generator, `Blocks` or `Shapes` build things, follow CLAUDE.md on raising `VERSION`.
- Include the `.uid` and `.import` files Godot makes beside new scripts and assets.
- Never commit `dev_notes/`, `out/` or restricted assets. This repository is public, so no personal details either.
- Write messages as a short sentence that says what changed for the player, such as "Add the grand hotel on levels 22 to 25".

## Merge master

```bash
git fetch origin master
git merge origin/master
```

Merge rather than rebase, since floor branches are long and share files.

| Conflict in | Do |
|---|---|
| `data/building.json`, `data/views.json`, `docs/design.md`, `CLAUDE.md`, `SOFT_FLOORS` in `ambience.gd` | Keep both sides. Stops stay in order of level |
| `floors/<id>/generated.tscn`, `game/props/generated/*` | Never merge by hand. Take either side, then run `scripts/generate`, once the data and scripts are merged |
| `floors/<id>/lit.tscn`, `light.*` | Take all of them from one side, the newer bake. If the game then warns about that floor, it needs baking again |
| A script or data file you both changed | Read both changes, and keep what each was for |

Git joins `docs/assets.csv` by itself. A merge without conflicts can still leave a scene that doesn't match its data. So afterwards, always:

1. Run `scripts/generate` and commit what it writes.
2. Run `scripts/test --changed`.
3. Check that JSON files both sides changed still have everything, such as both floors' stops and views.

## Push

- Push straight to `master` only if Matt approved that for this work. Otherwise push a branch and open a pull request.
- If the push is rejected, fetch, merge and check again. Never force-push `master`.
- Matt plays from `master`, so don't leave it with failing tests or a floor half built.

If you worked in a copy from `scripts/copy get NAME`, end it with `scripts/copy done NAME` as soon as its work is pushed.

When you finish, say what is still to do on dellpc: baking, speed, and sounds nobody has listened to.
