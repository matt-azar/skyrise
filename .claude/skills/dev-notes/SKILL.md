---
name: dev-notes
description: Read, act on and close the notes Matt leaves while playing in dev mode. Use at the start of work in this repository, when Matt mentions a note or something seen in the game, and now and then during long work.
---

# Matt's notes from the game

```bash
scripts/notes                       # open notes
scripts/notes show ID               # one note with its raw data
scripts/shots --note=ID             # the same view, as the game is now
scripts/notes done ID "What changed"
```

**Look for "Notes were not synced" in the output.** It goes to stderr, and "No open notes." below it then only means that this computer has none. The notes are in a private repository, which most cloud sessions can't reach. Say that you couldn't read them, and don't report that there are none.

## For each note

1. Read Matt's words, then look at both pictures. `marked.jpg` outlines what Matt pointed at, and `clean.jpg` is the same view without the outline.
2. The words may be about something beside the outline. If they don't fit the outlined thing, look around it.
3. `Source` gives the line of data or the script. Fix it there, never in a generated scene.
4. Ask whether the same problem exists elsewhere. "Make every item with an obvious use usable" came as a note on one thing and holds for every floor.
5. Generate, test, and take the picture again with `scripts/shots --note=ID`. Compare it with `clean.jpg`.
6. Close it with one sentence on what changed. If you only did part of it, leave it open and say so.

`Version` is the commit Matt was playing, so check that the problem is still there. If a note asks for something big or could mean two things, start on the likelier meaning and tell Matt which.

## Keep them private

Notes, their pictures and their wording stay out of this public repository: no copies in commits, commit messages, pull requests or docs. Describe the change instead.
