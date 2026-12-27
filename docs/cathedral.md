# The cathedral

Levels 75 to 79, floor id `cathedral`: the Cathedral of Saint Peter, a whole Christian church in the Gothic style, built inside the tower, 40 m long and 14 m to the vault. It was begun in 1908 and consecrated on June 29, 1931, the feast of Saint Peter and Saint Paul. It is in use. Nobody is here at the moment. The candles are lit, and the great organ has wind.

**It is a Christian cathedral, and Matt asked for exactly that:** no pagan, occult or exorcism-like content, and no invented saint or folk ritual. Before adding anything, ask whether a visitor would find it in a real cathedral.

## Look

**Pale limestone, dark oak, beeswax candles and jewel glass, with deep cobalt blue as the accent.** English Gothic, kept in good repair. Blue dusk comes through the windows from the south, small warm flames burn low, and the vault goes up into shadow between them.

- Take materials, paint and light colors from `tools/floors/cathedral_kit.py`. The textured ones are fixed to the world, so anything that moves uses the same name with `_loose`, or plain paint.
- Cobalt (`COBALT`) is the house color: hassocks, bell-rope sallies, ribbons, the backs of books. One or two pieces in a view, never a room full. Vestments and altar cloths may be in the color of the season: it is Christmas, so white and gold.
- Carving and ornament are Christian: crosses, the Chi-Rho, IHS, Alpha and Omega, the Lamb with a flag, the dove, the pelican, the crossed keys of Peter, vine and wheat, lilies, crowns, the four living creatures of the Evangelists, angels, the shields of the apostles. Plain leaf and rope moldings fill in between.
- Fonts: `serif_bold` for carved capitals, `serif` and `serif_italic` for print, `script` for a flourish, `hand` for handwriting.
- Matt also plays on a laptop with integrated graphics (Intel UHD), and the nave shows 30 m of building at once. The stonework alone is about 300,000 triangles there. **An area adds at most 60,000 to any view of the nave**, and at most two or three real lamps (`lamp`), small and without shadows. All other light goes in the floor's data (`glow`), which is baked. Glowing flames cost nothing. Merge small parts, share meshes, use `MultiMesh` for many of one thing (pews, pipes, books, candles). No 3D `SubViewport`, no screen or depth textures, no full-screen transparent layers. Nothing in `_process` while nobody is near or using it.

## Tone

- Everything the player reads or hears is direct and minimalist, in plain, whole sentences: what that person would really have written, for the reason they had. No fragments, jokes, sayings, retorts or closing lines. A label or list may be as short as a real one.
- Captions tell the player something useful or are left out. Prompts say what the key does.
- The building is kept up, works and has nobody in it. That is enough unease. Nothing speaks to the player as if it knew them, and nothing whispers.
- **Treat the faith with respect.** Crosses and crucifixes, statues of Christ, Mary, the apostles and well known saints, and scenes from the Bible belong here, shown reverently as an old church shows them. No gore, no demons beyond an ordinary gargoyle, no exorcism, no spells, offerings or wishes, no jokes about belief. No denomination is named. The player may light a candle, kneel, read, sing, ring and make things, and never plays at giving a sacrament.
- **Words are quoted exactly** from a source you have fetched: the King James Version (`data/cathedral/bible.json.gz` holds all of it), the 1662 Prayer Book, old hymns, Latin. A quotation carries its reference. Everything else is our own, plain and short.
- People have faces. Statues, crucifixes and tomb figures are real scans of historic sculpture (CC0) wherever one can be found, never shapes put together from balls and tubes.
- Nothing is strange here. There are no oddities on this floor, and no Ivy.

## Saint Peter

A fisherman of Galilee, called with his brother Andrew to follow Jesus and named the rock on which the church is built. His signs are the **crossed keys**, the **boat and net** and the **rooster**. His story in the King James Version: the calling (Matthew 4:18-20), the great catch (Luke 5:1-11), walking on the water (Matthew 14:24-33), the keys (Matthew 16:13-19), the denial (Luke 22:54-62), "Feed my sheep" (John 21:1-17), the angel in the prison (Acts 12:1-11).

## People of the cathedral

They write about their work: dates, materials, repairs and requests. Use these names before inventing another.

| Who | What |
|---|---|
| Bishop Thomas Arden, 1841 to 1912 | The first bishop. Began the building in 1908. Buried in the crypt |
| Bishop Edward Lisle, 1858 to 1934 | Consecrated it in 1931. Buried in the crypt |
| Bishop Henry Wray, 1879 to 1952 | Dean from 1931, bishop from 1934. Gave the great Bible and the treasury. Buried in the crypt |
| Margaret Arden, 1846 to 1920 | The bishop's wife. Founded the choir school. Buried in the crypt |
| John Hallam, 1866 to 1949 | The architect |
| Ambrose Quill | Organist for 41 years. Notes on fingering, pedaling and stops |
| Tolliver | The verger. Keeps the round book, the keys and the candles |
| Hester Vane | Captain of the bell ringers |
| Dr. Fenwick Hale | Choirmaster |
| Ines Sorrel | Glazier |
| Osric Lund | Master mason |
| Brother Anselm Fay | The scribe |

## Sharing

`Cathedral.of(self)` is the floor (`game/props/cathedral/cathedral.gd`), and null when a prop is tested alone.

- `Cathedral.keep(self, "candle")` when the player has done a duty of the verger's round. The duties are in `Cathedral.ROUND`, and each area has its own to call. The round book lies by the elevator on 76, and one more candle burns on the great stand at the crossing for each duty done. Nothing is locked behind anything.
- `memory` is saved. `tell(&"rang", {"bell": 3})` sends news, and `news` hears it. `is_watched(point)` and `when_unseen(prop, at, action)`: things change by themselves only while nobody is looking.

| News | From | About |
|---|---|---|
| `kept` | shell | `{"id"}`, a duty was ticked |
| `organ_note` | organ | `{"note", "down"}`, a key on the great organ, by midi number. Sent for the player and for pieces that play themselves |
| `organ_piece` | organ | `{"id", "playing"}` |
| `organ_quiet` | organ | `{"notes": [...]}`, the last notes played, 12 seconds after the player stops with the Echo stop drawn |
| `organ_swell` | organ | `{"open"}`, how far the swell shutters stand open |
| `wind` | pipes | `{"on": bool}`, the blower. Without it the bellows can be pumped by hand |
| `rang` | bells | `{"bell"}`, 1 (treble) to 8 (tenor) |
| `bells_home` | bells | the player rang a whole touch |
| `hour` | bells | `{"hour"}`, the clock strikes |
| `sung` | choir | `{"piece"}`, the choir finished |
| `window` | glass | `{"cartoon"}`, the player's own window was put in |
| `carved` | roof | `{"design"}`, the player's own stone was put up |
| `lamp` | crypt | The sanctuary lamp in Saint Peter's chapel was lit |

## Plan

Coordinates are `[x, z]`: +x east, +z south. Heights in the data count from the storey's own floor. Storeys are uneven: floors at 0, 4.0, 9.0, 13.4 and 18.4 m (`LIFT`). The elevator core is x -8 to 8, z -5 to 1.3 on every storey, with its opening at x 0, z 1.3.

**The great vessel** runs along x on level 76, open from the floor to the vault: the nave between two rows of piers at z 4.9 and 11.4, with an aisle on each side. Piers stand at x -16.65, -13.3, -9.5, -5.7, -1.9, 1.9, 5.7, 9.5 and 15.3. The north transept is another vessel, between piers at x 9.5 and 15.3 (at z 0.92, -3.06, -7.04, -11.02), and meets the nave at the crossing. Above the aisles are the galleries (77) and the passages (78), which look down into it through arches with parapets. Aisle vaults spring at 2.7 and top out at 4.6. The high vault springs at 9.6 and tops out at 13.85 over the nave's floor.

| Storey | Rooms [west, north, east, south] |
|---|---|
| 0, level 75, Crypt (ceiling 3.7) | `crypt_hall` -8,1.3,8,15 with columns at x -4, 0, 4 and z 6.15, 10.15. `founders` -20,1.3,-8,15. `spring` 8,1.3,20,15. `treasury` 8,-15,20,1.3. `ossuary` -8,-15,8,-5. `engine_room` -20,-15,-12.3,1.3 |
| 1, level 76, the church | `narthex` -20,1.3,-13.3,15 (under the organ loft). `nave` -13.3,1.3,9.5,15. `choir` 9.5,1.3,20,15 (the crossing, then the sanctuary from x 15.3). `transept` 8,-15,20,1.3, with chapels east of x 15.3. `cloister` -20,-15,-12.3,1.3. `chapter_house` -8,-15,8,-5 |
| 2, level 77, Galleries (4.1) | `organ_loft` -20,4.9,-13.3,11.4, open to the vault 8.8 m above. `north_chamber` and `south_chamber` beside it. `north_gallery`, `transept_gallery` (x 8 to 9.5), `bridge` (z -15 to -13.2), `glass_loft` 15.3,-15,20,4.9 (9.1 m high, clear windows), `south_gallery`. `organ_workshop` -20,-15,-12.3,1.3. `song_school` -8,-15,8,-5 |
| 3, level 78 (4.7) | `north_passage`, `transept_passage`. `roof_walk` -20,11.4,20,15 is outdoors, under flying buttresses, with the city beyond. `ringing_room` -20,-15,-12.3,-5. `clock_room` -20,-5,-12.3,1.3. `library` -8,-15,8,-5 |
| 4, level 79 (5.4) | `attic` -20,1.3,20,11.4 over the vault, which shows through two long openings. `transept_attic` 8,-15,20,1.3. `belfry` -20,-15,-12.3,1.3 with open louvers. `lodge` -8,-15,8,-5 |

**Stairs.** The main ones climb north at x -10.25 to -8.12, from z 1.1 to -5.75, on every storey, with a hall round them (x -12.3 to -8). The crypt steps go down at x 8.1 to 9.3, from z -4.6 to 1.6. The roof steps climb east from the south gallery to the roof walk, x 10.6 to 16.8, z 13.45 to 14.84.

**Keep clear:** 1.5 m in front of the elevator and every door and opening, x -12.2 to -10.3 beside the stairs, z 1.3 to 2.8 along the north aisle, a way 1.4 m wide down the middle of the nave (z 7.45 to 8.85) and along every aisle, gallery and passage. Nothing heavy stands against an arcade so that it hides the view down the nave.

## Areas

Each has its own file, `tools/floors/cathedral_<area>.py`.

| Area | Where | Duties | What it holds |
|---|---|---|---|
| `organ` | `organ_loft`, east of x -17.4 | `organ` | **The main activity.** The console: three manuals, pedals, 41 drawknobs that each sound like themselves, couplers, combination pistons, swell and crescendo pedals, a mirror. The sound engine. Pieces that play themselves with the keys and stops moving, and pieces to learn with the next keys lit. A recorder for what the player plays. Quill's books and notes |
| `pipes` | `organ_loft` west of x -17.4, both chambers, `organ_workshop`, `engine_room` | `wind`, `tune` | The organ's case and pipes, up to the vault around the rose window, the smaller case on the loft's front, ranks to walk among, swell shutters, trackers that move with the notes. The blower and hand bellows. The builder's workshop: voice a pipe, tune one, cast metal |
| `nave` | `narthex`, `nave` | `candle`, `labyrinth`, `font` | West doors, font, pews with hymnals and hassocks that work, pulpit, hymn boards, the labyrinth in the floor, votive candles before a statue of Mary, the fourteen Stations of the Cross, a Nativity scene for Christmas, guide stand, the round book by the elevator, chandeliers |
| `choir` | `choir` and the nave from x 1.9 | `evensong`, `altar` | Stalls with carved tip-up seats, an open screen with a great crucifix over it, the candle stand at the crossing, the high altar with its cross and reredos, the bishop's throne. Conducting the choir at evensong, voice by voice |
| `transept` | `transept`, `transept_gallery`, `bridge` | `pendulum`, `clock`, `brass` | A pendulum 13 m long that shows the earth turn, an astronomical clock whose apostles pass before Christ, brasses to rub, chapels, confessionals |
| `cloister` | `cloister`, `chapter_house` | `garden`, `incense` | A garden of Mary's flowers under open arches, a well, herbs, bees. The chapter house with its ring of seats, the sacristy with vestments, thurible, altar bread |
| `crypt` | `crypt_hall`, `founders`, `spring` (the baptistery) | `crypt`, `lamp`, `spring` | The bishops' tombs, Saint Peter's chapel with its altar and sanctuary lamp, the baptistery |
| `treasury` | `treasury`, `ossuary` (now the chapel of the Resurrection) | `echo` | The echo organ, the chapel, and the church's silver, vestments and relics of the building of it, in cases |
| `bells` | `ringing_room`, `clock_room`, `belfry` | `bells`, `clockwork`, `carillon` | Eight ropes and change ringing, the great clock's works, eight swinging bells and a carillon's keyboard |
| `glass` | `glass_loft`, every window, `south_gallery` | `window` | All the painted glass, its colored light on the floors, and the glazier's workshop, where the player designs a window that is put in |
| `school` | `song_school`, `library`, both passages, `north_gallery` | `handbells`, `scribe` | Singing school and music library, handbells, the scriptorium and chained books, a model of the cathedral, a whispering gallery that carries real sounds from one end to the other |
| `roof` | `roof_walk`, `attic`, `transept_attic`, `lodge` | `carving` | Gargoyles, buttresses, the roof's timbers over the vault, a crane wheel, the masons' lodge and tracing floor, a stone to carve and put up |
| `bible` | the nave at x 0.58, z 6.35 | | The whole King James Bible on an eagle lectern, in the library's reader, with places to keep and a card of lessons |

## Changing an area

- `tools/floors/cathedral_<area>.py` has `PROPS`, `place()` and `VIEWS`, and may have `FLOORS`, as `tools/floors/cathedral.py` explains. Edit the Python, never the JSON. Ids on the floor start with the area's name, and kinds of prop with `cathedral_<area>_`.
- Scripts are `game/props/cathedral/<area>_*.gd` with classes `Cathedral<Area>...`. Words are in `data/documents/cathedral_<area>.json` and `data/voices/cathedral_<area>.json`, sounds `cathedral_<area>_*.ogg` from `tools/audio/cathedral_<area>.py`, pictures and models from `tools/cathedral/<area>_*.py`, tests in `tests/test_cathedral_<area>.gd`, which extend `CathedralSuite`.
- `tools/cathedral/mesh.py` cuts stone and sweeps moldings into `.glb` models. `tools/cathedral/stone.py` made the shell, and `cut("name")` in the kit places a model.
- Everything with an obvious use works. Every seat can be sat on, every door, lid, tap, candle and book does something.
