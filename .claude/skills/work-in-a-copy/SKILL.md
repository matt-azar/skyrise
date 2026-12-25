---
name: work-in-a-copy
description: Get a separate working copy of the repository for a job or a subagent, and give it back afterwards without filling the disk. Use before making any clone, worktree or folder copy of Skyrise, before starting several agents at once, when a script says the disk is too full, and when a job in a copy is finished.
---

# Working in a copy

Copies of this repository once filled a computer's disk until every write failed. Each takes about 7 GB. So copies come from one place, are few, and go when their job is done.

## Rules

- Make copies only with `scripts/copy`. Never use `git clone`, `git worktree add` or `cp` on the whole project, also not inside `out/`.
- One copy per job. Work without one when nobody else is using the checkout.
- There are at most four. If there is no room, finish one of your own or do the jobs one after another. Never raise the limit yourself.
- Whoever gets a copy ends it. If you start subagents, get their copies for them, and end each one when you have its work.

## Steps

1. `scripts/copy get NAME` prints the path. NAME becomes the new branch. `--from=REF` starts from something other than `origin/master`.
2. Run the `export SKYRISE_CACHE=...` line it prints in every shell that runs the game there. It keeps saves apart, and goes away with the copy.
3. Work, commit and push the branch.
4. Move anything you want to keep out of the copy's `out/`. It is deleted with the copy.
5. Leave the folder and run `scripts/copy done NAME` from the main checkout. Do this in the same session that pushed.

`done` refuses while the copy has uncommitted files, commits that aren't on GitHub, ignored files such as `dev_notes/`, or a program running in it. It names the reason. Fix that, and never delete the folder by hand instead.

One finished copy is kept as the spare. The next `get` takes it over with everything Godot has already imported, so it is ready sooner.

`scripts/copy list` shows every copy and what holds it. A copy left untouched for three days is cleared up by the next `get`, by the same rules. If its `out/` holds files, only its `.godot` goes.

## When the disk is too full

`scripts/generate`, `test`, `shots`, `bench`, `bake` and the others check the disk first and stop with the reason. `scripts/disk` shows the numbers.

- `df` can show plenty of room on a btrfs disk that is about to fail. The number that matters is what isn't reserved yet.
- End copies of your own that are finished. Then try again.
- Never delete another session's files, and never set `SKYRISE_SKIP_DISK_CHECK` yourself. It is for Matt.
- If it is still too full, stop and tell Matt what `scripts/disk` says. The balance it may suggest needs Matt's password.

Before a big job of your own that no script here checks, such as a download, run `scripts/disk --need=GB`.
