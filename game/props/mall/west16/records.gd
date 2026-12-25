extends RefCounted
## The stock of Side Three: every sleeve, what is on it, and what the shop heard.

const Prints := preload("res://game/props/mall/west16/prints.gd")
const DECK := &"mall_records_deck"
const ID := &"record"
const WHITE := 16 # The one with no label. It comes after the others.

## `music` is a loop. `queue` goes in order: "v:" a voice line, "s:" a sound, "l:" a loop.
const STOCK: Array[Dictionary] = [
	{"id": "toll", "by": "Pacific Toll Plaza", "title": "Exact Change Only", "label": "#e0507a", "music": "toll", "back": "Side one: Exit 9, Exit 10. Side two: Missed Exit."},
	{"id": "door", "by": "MC Revolving Door", "title": "Push, Don't Pull", "label": "#e02a2a", "music": "door", "back": "Contains the single 'Push, Don't Pull' and two remixes."},
	{"id": "aunt", "by": "Thunder Aunt", "title": "Every Weather", "label": "#4a5a7a", "music": "aunt", "back": "Eight songs. Recorded live in one weekend."},
	{"id": "mezz", "by": "Mezzanine Club", "title": "Weekend Parking", "label": "#f0a0b0", "music": "mezz", "back": "Produced by the band. Saxophone on side two."},
	{"id": "alarm", "by": "Polite Alarm", "title": "Sorry, Wrong Party", "label": "#18b0a8", "music": "alarm", "back": "Contains the single 'No, You Go Ahead'."},
	{"id": "fern", "by": "Fern Audley", "title": "Music for Large Plants", "label": "#2a6a50", "music": "fern", "back": "For ferns, palms and rubber plants. Play at low volume."},
	{"id": "kath", "by": "Käthedral Parking", "title": "Level P4", "label": "#8a1c10", "music": "kath", "back": "Four songs, 41 minutes. Lyrics enclosed."},
	{"id": "gino", "by": "Gino Telefono", "title": "Pronto", "label": "#ff5a9c", "music": "gino", "back": "The 12-inch hangup mix. Side two is instrumental."},
	{"id": "five", "by": "The Food Court Five", "title": "Live at the Fountain", "label": "#4a2246", "music": "five", "back": "Recorded downstairs over two nights in July."},
	{"id": "leak", "by": "Slow Leak", "title": "Basement Dub", "label": "#1f5a48", "music": "leak", "back": "Seven dubs. Mixed on eight tracks."},
	{"id": "speak", "by": "Berlow Institute", "title": "Speak Elevator", "label": "#1f5a7a", "queue": ["v:speak_1", "s:elevator_ding", "v:speak_2", "s:elevator_ding", "s:elevator_ding", "v:speak_3"], "back": "A course for elevator attendants. Two records and a booklet."},
	{"id": "calm", "by": "Dr. L. Tranter", "title": "You Are Very Calm", "label": "#4a2a78", "queue": ["v:calm_1", "v:calm_2", "v:calm_3"], "back": "For drivers. Do not play while driving."},
	{"id": "stereo", "by": "Hi-Fi Laboratory", "title": "Stereo Test Record No. 5", "label": "#d04030", "queue": ["v:stereo_1", "s:mall_beep", "v:stereo_2", "s:mall_timer", "v:stereo_3"], "back": "Use it to set up your speakers. Play side one first."},
	{"id": "office", "by": "Audio Library", "title": "40 Sounds of the Office", "label": "#8a7a58", "queue": ["v:office_1", "s:museum_off_type_0", "s:museum_off_type_1", "s:museum_off_type_bell", "v:office_2", "s:creak", "v:office_3", "s:printer", "v:office_4"], "back": "Sound effects for film and stage. Free to use."},
	{"id": "escal", "by": "Audio Library", "title": "Great Escalators of the East, Volume Four", "label": "#1f3a4a", "queue": ["v:escal_1", "l:loop_escalator", "v:escal_2"], "back": "Field recordings, 1981 to 1987."},
	{"id": "button", "by": "Mr. Button", "title": "Counts to Ten", "label": "#f04a40", "queue": ["v:button_1", "v:button_2", "v:button_3"], "back": "For ages 3 to 6. Counting songs and rhymes."},
]

## What was done in the shop lately: [seconds, sound, pitch].
static var heard: Array[Array] = []
## The last music played, for whoever wants it.
static var last_music := "five"

static var _sleeves: Dictionary[int, Material] = {}


static func overheard(sound: String, pitch := 1.0) -> void:
	heard.append([Time.get_ticks_msec() / 1000.0, sound, pitch])
	if heard.size() > 14:
		heard.pop_front()


static func name_of(which: int) -> String:
	return "A record with no label" if which == WHITE else "%s, '%s'" % [STOCK[which].by, STOCK[which].title]


static func short_name(which: int) -> String:
	return "the plain record" if which == WHITE else "'%s'" % STOCK[which].title


static func index_of(id: String) -> int:
	return STOCK.find_custom(func(entry: Dictionary) -> bool: return entry.id == id)


static func sleeve_look(which: int) -> Material:
	if not _sleeves.has(which):
		_sleeves[which] = Blocks.material("#e4dfd2 r0.8") if which == WHITE else Prints.look("sleeve_" + String(STOCK[which].id), 0.12)
	return _sleeves[which]


## A sleeve with a record in it, to carry.
static func held(which: int) -> Held:
	var item := Held.new(ID, "Record with no label" if which == WHITE else String(STOCK[which].title), Vector3(0.31, 0.01, 0.31))
	item.data["record"] = which
	Blocks.add_mesh(item, "Card", Blocks.box_mesh(Vector3(0.31, 0.005, 0.31), "#d8d0be r0.8"), Vector3(0, 0.003, 0))
	var front := QuadMesh.new()
	front.size = Vector2(0.31, 0.31)
	front.material = sleeve_look(which)
	Blocks.add_mesh(item, "Front", front, Vector3(0, 0.0062, 0)).rotation.x = -PI / 2.0
	item.pose = Transform3D(Basis.from_euler(Vector3(1.32, 0.0, 0.0)) * Basis(Vector3.UP, 0.12), Vector3(0.2, -0.13, -0.5))
	item.verb = "Read the back"
	item.on_use = func(by: Player) -> void:
		Captions.say(by, "The back is plain too, with 'Side 3' written in the corner." if which == WHITE else name_of(which) + ". " + String(STOCK[which].back), 6.0)
	return item
