# The Pequod

Levels 53 to 56, floor id `moby_dick`: the whaleship from Herman Melville's *Moby-Dick* (1851), nearly full size, moored inside the tower with Manhattan behind her masts. The book begins in Manhattan, so she has come home. Land is on one side of her, the sea floor is underneath, and nobody is aboard.

## Look

New Bedford, December, about 1841. **Salt-bleached and tarred planks, whale ivory, sperm-oil lamps, snow, and black-green water.** Everything was made by hand, mended at sea and worn smooth. The accent is **ivory white**, which belongs to the whale: use it for teeth, bone, scrimshaw, candles and pins, and hardly anything else.

- Take materials, paint and light colors from `tools/floors/moby_kit.py`. The textured ones are fixed to the world, so anything that moves uses the same name with `_loose`. Nothing bright, glossy or new.
- Below decks (54) she must look like an old whaler all the way aft, because Matt asked for it. Along her sides the planks run fore and aft (`TIMBER`) behind ribs, with a clamp under the beams and a knee at each beam. `ship_side` in `moby_cabin.py` and `side` in `moby_hold.py` make them. Bulkheads across her are upright boards (`BOARD`) between posts (`bulkhead`), floors are `SOLE`, and overhead are beams, carlings and slung gear. No white paint and no paneled walls there. The captain has a dark dado and mahogany.
- Lamps burn whale oil: small, warm (`OIL`) and low, with dark between them. Outdoors is blue dusk and snow light (`DUSK`). Under the sea is `BENEATH`.
- Fonts: `serif` and `serif_bold` for print and painted signs, `hand` for ink, `script` for a flourish. Never the typewriter or neon ones.
- Real lamps (`lamp`) cost speed: at most two or three small ones an area, without shadows. All other light goes in the floor's data (`lights`), which is baked. Glowing flames cost nothing.
- Matt also plays on a laptop with integrated graphics (Intel UHD). No `SubViewport` that draws the scene again, no screen or depth texture tricks, no full-screen transparent layers, few see-through sheets. Merge small parts (`"merge": true`), share meshes, use `MultiMesh` for many of one thing, and do nothing in `_process` while nobody is near or using it.

## Tone and story

- Follow `docs/writing.md`. The mood is quiet. The crew is out: lamps are lit, the soup is hot, a pipe is still warm, and no text remarks on it. No people, no enemies, no way to fail, no gore.
- **The whale always gets away.** Nothing the player does kills or hurts an animal. Blubber, oil and spermaceti are already in the ship's stores.
- **Something white.** Some areas have one small white thing that is seldom there: outside a bedroom window of the inn, beyond the stern windows of the cabin, in the painting in the chapel, under the ice by the wharf, in the bilge of the hold. It is rare enough that most visits miss it. It makes no sound, no text mentions it, and it changes only while unwatched (`Pequod.is_watched`). An area doesn't need one.
- **Ivy.** Her one trace on this floor is a line in the crew list of the ship's articles, "Ivy, ship's boy", for the 777th lay, between two others. Add no more.
- The time is always the evening before Christmas, when the *Pequod* sails in the book.
- The book is in the public domain, so its names, places and words may be used freely, and quotations must be exact: copy them from the text in `data/moby_dick/book.json` (every chapter of Project Gutenberg's edition), never from memory. Use nothing from any film, comic, abridgement, or illustrated edition later than 1930.
- Leave out the book's slurs and period insults about people. Queequeg, Tashtego, Daggoo, Pip and Fedallah are written about as the skilled, particular people they are. Queequeg is the best harpooneer afloat and a good friend.
- New writing is short, plain American English in whole sentences. A quotation stands by itself, without a remark after it.

## The log

What the player does is entered once in the ship's log, which lies open in the captain's cabin: `Pequod.enter(self, "scrimshaw")`. The ids are in `Pequod.LOG`. Nothing is scored. `Pequod.of(node)` also has `memory` for shared state that is saved, and `tell` / `news` for word between areas. News that areas share:

| News | From | About |
|---|---|---|
| `logged` | shell | `{"id"}`, after an entry |
| `rang` | ship, chapel | `{"bell": "ship"}` `"chapel"` or `"deep"` |
| `hailed` | masthead | `{"kind"}`, "There she blows" was called for a whale of that kind |
| `fires` | works | `{"lit": bool}`, the try-works |
| `sails` | masthead | `{"set": bool}`. The ship area shows or furls them |
| `lowered`, `returned` | chase | the whaleboat leaves and comes back |
| `chase_day` | chase | `{"day": 1}` to 3, as each day begins |
| `chain` | deep | `{"hauls"}`, someone hauled on the anchor chain |
| `line_hauled` | deep | `{"times"}`, someone hauled on the harpoon line |
| `leak_stopped` | hold | the leaking cask is mended |
| `whale_moved` | deep | `{"to", "at"}`, the white whale is somewhere else |

## Plan

Coordinates are `[x, z]`: +x east, +z south. The ship lies along x with her **bow to the east**. Storeys are uneven: floors at 0, 6.0, 10.4 and 14.6 m (`LIFT` in the kit). Heights in data count from the storey's own floor. The elevator core is x -8 to 8, z -5 to 1.3, on every storey.

**Storey 0, level 53, The Deep** (ceiling 5.6): `deep` -20,1.3..20,15 and `deep_stairs` 8,-5..20,1.3 are one sea floor, under water, with the ship's bottom overhead. Level 54 is dry, inside her hull. In the stairwell the surface is just above the ceiling (`MobyDeepSea.SURFACE`). Seen from the sea floor it lies 9.2 above the bed, where it is on 55. `deep_hull.glb` reaches that high too, and `deep_through.gdshaderinc` draws whatever is above the ceiling through it, so anything else that goes up there needs that shader. `tools/moby/deep_hull.py` makes the hull from the ship's outline: if she changes, change it, `BOTTOM` in `deep_hull.gd` and `HULL` in `ship_water.gd`. The room outside the elevator is dry, and a lock (`moby_deep_lock`) stands in each doorway between a dry room and the sea. `nursery` -20,-15..-8,1.3. `bower` -8,-15..8,-5. `whiteness` 8,-15..20,-5.

**Storey 1, level 54, Below Decks** (ceiling 2.75 south, 3.9 north): `cabin` -20,5..-12.5,15 with stern windows west. `mess` -12.5,5..-6,15. `staterooms` -20,1.3..-6,5. `hold` -6,1.3..12,15 with the companion ladder up to the deck at x -5.8..-1, z 8.9..9.9 (foot at x -1). `forecastle` 12,1.3..20,15. `forge` 8,-5..20,1.3 (stairs in its west part). `blubber_room` 8,-15..20,-5. `library` -8,-15..8,-5. `stacks` -20,-15..-8,1.3.

**Storey 2, level 55, The Wharf** (ceiling 3.9, open to the sky over the ship): `wharf` -20,1.3..20,4.4. Water, 1.2 m down, from there to the south windows, with the ship in it. Deck: `deck_mid` -14,5.6..8.5,13.2, `deck_stern` -17,6.6..-14,12.2, `deck_bow` 8.5,6.6..11.5,12.2, `deck_head` 11.5,7.8..13.6,11. Gangway at x -9..-7.4. `lane` 8,-15..12,1.3, a cobbled street with the public stairs. `inn` -20,-15..-8,1.3 with its own stairs along the north wall. `chapel` -8,-15..8,-5, open to the storey above. `chowder` 12,-15..20,-3. `counting_house` 12,-3..20,1.3.

**Storey 3, level 56, Masthead** (ceiling 5.0, sky): `aloft`, a gallery along z 1.3..3.55 that looks down on the ship. `inn_upstairs` -20,-15..-8,1.3 (ceiling 3.0). `chapel_gallery`, a strip at z -7.6..-5 over the nave. `sail_loft` 8,-15..20,1.3.

The public stairs climb north at x 8.15..10.05, z 1.3 to -4.9, on every storey (from z 2.9 on level 53). Keep 1.3 m clear in front of the elevator (z 1.3..2.7), around both ends of the stairs, along x 10.1..12 beside them, before every door, and along the gallery.

On deck, fixed places: **mizzenmast x -11.2, mainmast x 0.6, foremast x 7.6**, all at z 9.4. Helm x -16.45 and binnacle x -13.55. Wigwam x -8, z 11.2. Capstan x -8.35, z 8.45. Companion hatch x -5.8..-1, z 8.9..9.9. Try-works x 3.2..5.6, z 8.2..10.6. Main hatch x 1.4..2.8. Windlass x 9.6..10.6. Whaleboats hang outside the south bulwark at x -10, -2 and 6, and one on the north side at x 4. The south boat at x -2 is the one lowered for the chase. Keep a clear way 1.2 m wide down both sides of the deck.

**Aloft, shared by `ship` and `masthead`.** Heights from the deck: a round wooden top, 1.0 m in radius, at 4.6 on each mast. Main masthead: two iron hoops at chest height over small crosstrees at 6.9. The ceiling (sky) is at 9.2, and the masts end just under it in mist. Shrouds with ratlines run from both bulwarks (z 5.7 and 13.1) at x mast - 0.2 to mast - 1.6 up to the tops. A plank with rope rails runs from the gallery (z 3.55) at x 0.6 to the main top. `ship` builds masts, tops, hoops, shrouds, plank and sails. `masthead` makes the climbing, the watch and everything usable up there.

**Whaleboats.** `MobyShipBoat.make()` in `game/props/moby/ship_boat.gd` gives the boat's mesh, 7.2 m long, bow toward -Z, origin on the waterline, with its thwarts, tubs and gear as named parts. The `ship` area owns it and `chase` uses it.

## Areas

Each has one owner file, `tools/floors/moby_<area>.py`. An area may add walls, doors and rails of its own inside its rooms.

| Area | Where | What it holds |
|---|---|---|
| `ship` | Storey 2 and 3 hall | The *Pequod* herself: hull, bulwarks with sperm-whale teeth for pins, jawbone tiller, deck, masts, spars, rigging, sails, whaleboats on davits, figurehead, name on her stern, the water, the quay, the painted sky, falling snow outside the windows. Helm (steer: the ship answers in sound, lamp swing and heading), a compass whose needle has turned, ship's bell, log and line, deck lamps, creaks and lapping |
| `works` | On deck | Try-works to light, tend and skim, a mincing horse to cut "bible leaves" on, the windlass and capstan with a shanty, the doubloon on the mainmast that says something different to each reader, Ahab's pivot hole, harpoon and lance rack, grindstone, scuttlebutt to drink from, main hatch, carpenter's vice, Pip's tambourine, a tub to coil the whale-line in, a swab, a hen-coop |
| `masthead` | `aloft`, `sail_loft`, up the masts | Climb the ratlines from the deck to the main top and the masthead hoops, stand a watch and find a whale's spout among the streets and rivers of the city, set and furl sails, signal flags to spell with, telescope, St. Elmo's fire, sailmaker's bench, knots to tie, Captain Sleet's crow's-nest, a hat a sea-hawk took |
| `chase` | Whaleboat at x -2, the open sea | The main activity: lower the boat and row out of the tower onto the open sea for the three days of the chase: pull in time, steer for the spout, stand and dart, wet the line, hold on for the sleigh ride, and lose him. On the third day the boat is stove and the coffin comes up. Any day can be left at any moment |
| `inn` | `inn`, `inn_upstairs` | The Spouter-Inn: a bar inside a right whale's jaw, the painting nobody can make out until you work at it, skrimshander, a settle and a fire, a bench Peter Coffin half planed, supper, skittles. Upstairs the room shared with Queequeg: the bed and its counterpane, Yojo, his harpoon, his pipe, papers and hat. Sleep there |
| `chapel` | `chapel`, `chapel_gallery` | The Whaleman's Chapel: a pulpit like a ship's prow with a rope ladder that you climb and draw up after you, Father Mapple's sermon in a recorded voice, marble tablets to those lost at sea, pews, hymn boards, a small organ to play, the bell rope, the painting behind the pulpit with an angel's face |
| `town` | `wharf`, `lane`, `chowder`, `counting_house` | Snow, lanterns, casks, bollards and cranes on the wharf. The Try Pots: clam or cod, ladled and eaten, a milk jug that tastes of fish. The owners' counting house: sign the articles before Peleg and Bildad and argue about the lay. Elijah's questions, the mail for other ships (the gam), a barrel organ, Queequeg's wheelbarrow, a crane and a pump to work, snowballs to throw, chestnuts, a sled, a dog's tracks, bills on the walls |
| `cabin` | `cabin`, `mess`, `staterooms` | Ahab's cabin: charts on which to prick the whale's course, the log, the broken quadrant, the ivory leg, a barometer, the stern windows. The mess table set in order of rank, Dough-Boy's pantry, the mates' rooms: Starbuck's musket and letter, Stubb's rack of pipes to light, Flask's hunger. The medicine chest |
| `hold` | `hold`, `forecastle` | Casks in tiers, one of them leaking: find it by ear and lamp. Bunks and hammocks to lie in, sea chests to open, one for each of the crew, scrimshaw to engrave on a tooth, songs, dice, Pip. The coffin to caulk and pitch into a life-buoy. The mainmast's foot |
| `craft` | `forge`, `blubber_room` | Perth's forge: heat, hammer and temper a harpoon of racehorse shoe nails. The carpenter's bench: turn an ivory leg on the lathe. Spermaceti to squeeze, candles to dip and mold, the cooper's casks, the galley and Fleece's sermon to the sharks |
| `library` | `library`, `stacks` | The Sub-Sub-Librarian's cetology library: **the whole novel, readable from first page to last**, with a bookmark that is kept. Whales to put in order as folios, octavos and duodecimos, the extracts in a card catalog, whale song to listen to, old prints of whales and whaling, charts and models, a globe of whale roads, Jonah |
| `deep` | `deep`, `deep_stairs` | The sea floor, and the white whale himself, sixty feet long in the dark. He moves only when nobody looks. Whale falls, wrecked boats, lost harpoons, the ship's keel and anchor chain overhead, sunken things from the chapters, lights that are alive, a drowned bell, what he does when a player stands by his eye. The player wears a diving dress in the water (`MobyDeepDress`), which goes on by itself or from a rack, and `Player.diving` moves them slowly, with Space to rise until the ship or the ceiling stops them. Somebody inside knocks back when her planks are knocked on, and a swordfish's sword is stuck in them |
| `bower` | `bower`, `nursery`, `whiteness` | The Bower in the Arsacides: a chapel in a sperm whale's skeleton grown over with vines, a green rod to measure it with, a loom that weaves by itself. The Grand Armada: a still round pool with mothers and calves looking up. The Whiteness of the Whale: a white room with too much white in it |

## Changing an area

- `tools/floors/moby_<area>.py` has `PROPS`, `place()` and `VIEWS` (see `moby_dick.py`). Edit the Python, never the JSON it writes. Ids on the floor start with the area's name, kinds of prop with `moby_<area>_`.
- Scripts are `game/props/moby/<area>_*.gd` with classes `Moby<Area>...`. Words are in `data/documents/moby_<area>.json` and `data/voices/moby_<area>.json`, sounds `moby_<area>_*.ogg` from `tools/audio/moby_<area>.py`, pictures from `tools/assets/moby_<area>.py`, tests in `tests/test_moby_<area>.gd`, based on `MobySuite`.
- Everything with an obvious use works. Every seat can be sat on, every door, lid, tap and lamp does something. Staffed counters face the staff's side, with room to stand behind them. No door opens across anything the player looks at closely.
- Doors are models with their own frames, made by `tools/assets/moby_doors.py`. `door(id, at, w, h, mat=PLANK_DOOR)` takes `FRONT_DOOR` on the street, `CHAPEL_DOOR`, `PLANK_DOOR` in the inn and lofts, and `CABIN_DOOR` (white) or `SHIP_DOOR` below decks. A frame needs about 0.1 m of free wall on each side of the opening, and a wall 0.2 m thick.
