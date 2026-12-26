# The Lull

Level 44, floor id `jazz_club`: a jazz club of 1947 behind the front of a dry goods shop. It opened as a speakeasy in 1928, and when Prohibition ended it kept the false wall, because the customers liked it. **The main thing to do is join the band.** It plays, with nobody on the stand, and any chair in it can be yours.

## Look

Midnight blue velvet and lacquer, cream, copper, and small **coral lampshades**, the accent. Deco of the late twenties worn soft by twenty years of nights: a chipped edge, a re-covered banquette, ring marks. The hall is dark, with pools of warm light on the tables and the stage. In front and behind it the building shows: a neat cream shop, then brick, green paint, bare bulbs and notes on the walls.

- Materials, paints and light colors come from `tools/floors/jazz_kit.py`. Keep to them. Materials there are fixed to the world: anything that moves uses the `_LOOSE` ones or plain paint.
- Fonts: `deco` for the club's name and signs, `script` for flourishes, `typed` for papers, `hand` for handwriting, `neon` for tubes.
- Lights: use baked `glow` beside every lamp a prop shows. A script's own `lamp` costs speed, so at most two in a room, small, and only where a switch needs one. Matt also plays on a laptop with built-in Intel graphics. Merge still parts, keep an area under 150,000 triangles, and add no 3D `SubViewport`.
- **Posters and photographs are real ones**, not invented: William Gottlieb's jazz photographs (Library of Congress, public domain since 2010), WPA posters, sheet music covers and advertisements that are out of copyright. The club's own papers, bottle labels and brands are invented.

## The conceit (never explained)

At 1:47 one night the band went on a break. The sign on the stand says "Back in ten minutes." Every clock on the floor says **1:47**. The glasses are still cold. Nobody is here, and nothing is wrong.

- The band is heard and never seen. Nobody claps, answers or walks about. Things move only when nobody is looking (`Lull.when_unseen`). An instrument may sound with nobody at it, but doesn't move.
- **Ivy** sang here on Tuesdays, sat in on anything, and is known on other floors too. She is named once on the floor, on the rota in the band room. Don't add another.
- Others who worked here, who may be named in notes: **Augustus "Gus" Lull**, owner, counts everything. **Dolly Prewitt**, hat check, knows everyone. **Cornelius Vane**, bandleader and piano, hates the key of A. **Smoke Ellery**, tenor. **Little Hatch**, drums. **Teddy Marsh**, trumpet, late. **Pearl Odom**, bass. **Birdie Kane**, the camera girl. **Sal**, bar. **Mrs. Tibbs**, the kitchen. All invented: check that none is a known musician's name before adding others.
- **Keep the odd touches quiet.** Matt finds much of the eeriness in the game heavy-handed. Most visitors should notice nothing. One small wrong thing in a room is plenty, it is never pointed out, no text or voice remarks on it, and no sound underlines it. When unsure, leave it out.
- **Write plainly.** Every note, sign, prompt and voice line is direct and minimal, in whole sentences where it is a sentence. No clipped fragments that imitate casual talk, no quips, no aphorisms, no "not this, but that", no lists of three for effect, no last line that lands. A note says what its writer needed to say to its reader (a delivery, a price, a time, a complaint) and stops. Let the situation be interesting, not the wording.
- Quiet, dry, warm. No gangsters, no guns, no gore, no smoking by the player (ashtrays and matchbooks are fine), no racial stereotypes in pictures, words or posters. Look at every old picture before using it.
- Player text is American English and short. Quotations and song words keep their own wording.

## Plan

One storey. Coordinates are `[x, z]`, +x east, +z south. The elevator opens at (0, 1.3) into the shop. The way in is a loop: shop, foyer, hall, stage, band room, alley, cellar, telephone booth, gallery, foyer.

| Room | Rectangle [west, north, east, south] | Ceiling | Area | What there is to do |
|---|---|---|---|---|
| Shop, stock room, foyer with hat check | -5, 1.3, 5, 5.6 · 5, 1.3, 8, 5.6 · -14, 1.3, -5, 5.6 | 3.6 | `front` | Find the way in, cut cloth, sew, check a hat or mind the counter |
| Hall, west end: the bar | -20, 5.6, -12.6, 15 | 5.2 | `bar` | Mix drinks, serve the tables, hide the club |
| Hall, middle: tables, booths, dance floor (x -3.4 to 2.8) | -12.6, 5.6, 3, 15 | 5.2 | `hall` | Dance, call another table, run the spotlight |
| Stage, 0.6 m high | 3, 7.2, 7.85, 14.85 | 5.2 | `band` | Sit in on any part, sing, call a tune |
| Kitchen | -20, -3, -14, 5.6 | 3.6 | `kitchen` | Cook chicken and waffles, fill the band's slips |
| Gallery with two telephone booths, ladies', gents' | -14, -9, -8, 1.3 · -20, -6, -14, -3 · -20, -9, -14, -6 | 3.6 | `gallery` | Look at photographs and stereo cards, telephone, shine shoes |
| Camera girl's studio, darkroom | -16, -15, -8, -9 · -20, -15, -16, -9 | 3.6 | `camera` | Take pictures anywhere in the club, develop and print them |
| Cellar: still, barrels, label press | -8, -15, 8, -5 | 3.6 | `cellar` | Distill gin, print its label, find the vault |
| Alley, built indoors | 8, -15, 20, -6 | 5.2 | `alley` | Befriend the cat, mend the neon sign, pitch pennies, practice the cornet |
| Band room, corridor, star's dressing room | 8, 1.3, 20, 9.5 · 8, -6, 10, 1.3 · 14, 9.5, 20, 15 | 3.6 | `back` | Tap dance in fours, mend a trumpet, read the board |
| Recording booth, with a window on the stage | 8, 9.5, 14, 15 | 3.6 | `booth` | Mix the band, cut a record and play it |
| Arranger's room | 10, -6, 15, 1.3 | 3.6 | `desk` | Write a riff for the band |
| Gus Lull's office | 15, -6, 20, 1.3 | 3.6 | `office` | Open the safe, read the count, look through the periscope, type a membership card |

Openings are in `WALLS` in `tools/floors/jazz_club.py`. Keep 1.2 m clear in front of every one, and a 1.2 m walk through every room. Clear the way from the foyer (x -9.5) and the kitchen door (x -15.2) into the hall, and along the hall's north side to the stage way (x 8, z 6.4). The tier under the booths is 0.3 m high, from (-11.5, 12.7) to (1.6, 14.85). Outside walls have windows on the west (kitchen, washrooms, darkroom), the south (hall, booth, dressing room) and the east (office, band room, dressing room). Cover them where a dark room or a club would: with something that opens, if it can.

Three openings have no door of their own, and an area fills them: `hidden` (x -5, z 3.6, `front`: shelves that swing), `booth_way` (x -8, z -7, `gallery`: the back of the second telephone booth), `iron_way` (x 8, z -10, `cellar`: an iron door). They start shut and are easy to open from both sides. **Nothing may lock the player in or keep them out**: a secret has a second, plain way round, or opens by itself after a moment. The tests walk everywhere, so read how they open hinged and secret doors before making one.

## Sharing

`Lull.of(self)` is the club (`game/props/jazz_club/lull.gd`), null when a prop is tested alone.

- `Lull.mark(self, "gin")` when the player has done one of the things in `Lull.NIGHT`. The board in the band room shows them.
- `club.tell(&"tip", {...})` and `club.news` carry news. Others listen for `tip` (a table left one), `raid_warning` (the lever is about to be thrown), `back_full` (everything on the board is done) and `bottle` (gin was labeled, for the bar's shelf). `club.memory` is saved: keep yours under your area's name.
- `club.raided(hiding)`: the bar's lever hides the club. The lights go out, everything that listens changes at once in the dark, and they come back. Bottles become a soda fountain, the stage a reading circle, the tables checkers and tea. **Every area in the hall answers it**, and others may. Everything stays usable, and the lever puts it back. After a load, `raided` is sent again if the club was hiding.

`LullBand.of(self)` is the band (`game/props/jazz_club/band/lull_band.gd`), also null when alone.

```gdscript
const PARTS: Array[StringName] = [&"piano", &"bass", &"drums", &"guitar", &"trumpet", &"tenor", &"clarinet", &"trombone"]
signal started(tune: String); signal ended(tune: String); signal beat(number: int); signal chorus(number: int)
signal struck(part: StringName, note: int, force: float) # A note the player played.
var tune: String; var playing: bool; var clock: float # Seconds into the tune.
func play(tune_id: String) -> void; func stop() -> void
func tunes() -> Array[String]; func about(tune_id: String) -> Dictionary # title, composer, year, tempo, bars, sections
func beat_now() -> float # Beats since the start. Bars have four.
func chord_now() -> Dictionary # name, root (0 to 11), tones and scale (each notes 0 to 11)
func next_solo(part: StringName) -> float # Beats until this part's next solo chorus, or -1.
func scale_note(part: StringName, step: int) -> int # A MIDI note that fits the chord now. Higher steps are higher notes.
func sit_in(part: StringName) -> void; func get_up() -> void # The band leaves that part to the player.
func sound_note(part: StringName, note: int, force: float, scoop := 0.0) -> void; func let_go(part: StringName, note: int, falling := 0.0) -> void
func pedal(part: StringName, down: bool) -> void
func takes(tune_id: String) -> Dictionary # What the player has played, by part: [[from, to], [beat, note, force, beats], ...]. Saved.
func forget_take(tune_id: String, part: StringName) -> void
func set_level(part: StringName, volume_db: float) -> void # For the booth's mixing desk.
func duck(by_db: float) -> void # Quieter, such as while the raid is on.
# And these:
signal sat(part: StringName) # "" when they get up.
signal soloed(part: StringName) # The player's solo ended, and they played in it.
var sitting: StringName # The player's part, or "".
var alone: bool # It plays quietly by itself, and nobody asked.
func count_in(tune_id: String) -> void # Four on the sticks, then the tune.
func section_now() -> Dictionary # id, name, bar, bars, lead and solos (each part, bar and bars)
func leader_now() -> StringName; func chord_next() -> Dictionary # A chord, and beats until it.
func wave() -> bool # The player asks for the next chorus.
func solo_left() -> float # Beats left of the solo that is going on.
func up_next() -> String # The next tune on the list.
func is_free(part: StringName) -> bool # False for the player's part.
func riff_now() -> Dictionary # The chorus of nobody_blues that the player's own riff belongs in: from, beats, solo.
```

`sound_note` on a part that isn't the player's only sounds it: it isn't kept, and `struck` isn't sent. The band's horns lie out of the riff chorus while `memory.desk.current` is 0 or more. The first time the player is in the hall the band is already playing, quietly, and it goes on to the next tune by itself. A tune that was asked for ends with silence. Words, melody and beat times of each tune are in `data/jazz_club/tunes.json`.

`LullBandPlaying` turns the keys of any station into one part (`LullBandChair`, `LullBandPiano`), and `LullBandSheet` shows the bar, the chord and the solos on a stand. The instruments are models from `tools/jazz_club/band_models.py`, and the crest is the material `jazz_band_crest`.

`LullRecord` (`band/lull_record.gd`) is a node that plays a tune from anywhere, as a gramophone would: `setup(tune_id, takes, old)`, `play(from)`, `set_volume(db)`, `stop()`, `clock` and the signal `ended`.

Each part of each tune is its own recording made by `tools/audio/jazz_club_band.py`, and all start together, so leaving one out is silence on that player's speaker. What the player plays is live.

## The set

Tunes are in the public domain in the United States (published by 1930, or traditional), or our own. The arrangements and recordings are ours.

"St. Louis Blues" (W. C. Handy, 1914), "After You've Gone" (Turner Layton and Henry Creamer, 1918), "Royal Garden Blues" (Clarence and Spencer Williams, 1919), "When the Saints Go Marching In" (traditional), "The Lull" (our own slow ballad, the club's closing song), "Blues for Nobody in Particular" (our own fast twelve-bar blues, with room in it for a riff the player writes at the arranger's desk).

Old records played on machines must be out of copyright in the United States: released by 1925.

## Changing an area

- `tools/floors/jazz_<area>.py` has `PROPS`, `place()` and `VIEWS`, as `jazz_club.py` explains. Edit the Python, not the JSON. To give a room of `ROOMS` another floor, ceiling or height, return a `room` with the same id. Inner walls go in `walls`.
- Ids on the floor start with `<area>_`, and kinds of prop with `jazz_<area>_`. Scripts are `game/props/jazz_club/<area>/*.gd` with classes `Lull<Area>...`. Words are in `data/documents/jazz_<area>.json` and `data/voices/jazz_<area>.json`, other data in `data/jazz_club/`, sounds `jazz_<area>_*` from `tools/audio/jazz_<area>.py`, pictures from `tools/jazz_club/<area>*.py` into `art/textures/jazz_<area>/`, tests in `tests/test_jazz_<area>.gd`. Those of the booth and the arranger's room are based on `JazzStudioSuite`.
- Every asset gets its line in `docs/assets.csv`.
