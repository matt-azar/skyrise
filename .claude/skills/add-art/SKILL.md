---
name: add-art
description: Find, make and record textures, models, pictures, posters, fonts, sounds, music, films and voices. Use when adding or replacing any asset, choosing where to get one, or checking whether its licence allows it in this public repository.
---

# Adding art and sound

## What may go in

This repository is public, so everything in it must be free to pass on.

| Allowed | Not allowed |
|---|---|
| CC0, and our own work | Anything "free to use" that can't be redistributed: Fab, Megascans, Mixamo, most stock sites |
| Public domain. For films and recordings, check the exact print or recording, not only the work | Non-commercial (NC) and no-derivatives (ND) licences |
| Fonts under an open licence, such as SIL OFL | Real brands, logos, game characters and film stills under copyright |

Matt has left the choice of sources open, so pick without asking. If only a CC-BY asset will do, ask first: CLAUDE.md allows CC0.

**Add a line to `docs/assets.csv` in the same commit as every asset**: path, description, source, author, licence. The tools below do it for you. For our own work, write "Made for Skyrise,Skyrise,Own work" and name the script that makes it.

## Where to get it

| Need | How |
|---|---|
| Texture or model from Poly Haven or ambientCG | `tools/assets/get.py velvet=ph:velour_velvet croissant@512` |
| Any model | `tools/assets/find_model.py search WORDS` draws the free (CC0) ones from Poly Haven, BlenderKit and Sketchfab, and `fetch` makes one small. Skip uploads with real brands on them |
| A model nobody gives away | Sculpt it with Blender: `tools/assets/shape_kit.py`, or `tools/blender/kit.py`, which made the liminal floors' models. It must look better than boxes: rounded edges, seams, folds, wear |
| Smithsonian 3D scan | `tools/assets/scan.py NAME PACKAGE`, CC0 packages only |
| Museum paintings and prints | Copy how `tools/assets/hotel_paintings.py` fetches them |
| Posters | Real vintage ones, in the public domain, wherever one fits: `tools/assets/vintage_posters.py`. For the United States that means published before 1931 (the year moves on each January), or made by its government. Draw one only when it belongs to a floor's own story |
| Signs, labels | Draw them with a script. See `tools/assets/office80_posters.py` |
| Sounds that aren't recordings | A function in `tools/audio/sounds.py`, or a `tools/audio/<floor>_<area>.py` using `synth.py` |
| Voices | Lines in `data/voices/<file>.json`, then `tools/audio/voices.py <file>` |
| Piano rolls | `tools/music/rolls.py`, public domain works only |

Each script's opening comment says what it needs installed. Keep the script that made an asset in `tools/`, so it can be made again.

Look in `art/` first. A new material is a small `.tres` in `art/materials/`, copied from one like it. Plain paint such as `"#a03020 r0.3 m1"` needs no file.

## Before committing

1. Keep textures at 1K or less, and small props' textures at 512. Look in `docs/assets.csv` first: if another floor already has that texture, point your material at its copy.
2. Let Godot import the new files by running any script here, such as `scripts/generate`.
3. Run `tools/assets/compress.py FOLDER` on every folder with new pictures. Without it they take four to eight times the graphics memory.
   Then run `tools/assets/sizes.py`, which limits what is sharper than anyone can see and keeps the files whole. If a fabric or fine pattern looks different afterwards, list it in `KEEP` there.
4. Commit the `.import` files with the assets.
5. Look at it in the game, not only in the file.

Nobody can hear a sound through a test. If you couldn't listen to it, say so when you finish.

A file too big for the repository goes in a GitHub release instead, as the theater's feature film does (`data/theater/films.json`). Publishing one needs Matt's approval.
