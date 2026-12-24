class_name TapeStock
## Every tape on the shelves: what its label says, how long it runs, and the
## plastic case it comes in. A carried tape is a `Held` called "tv_tape:NAME".

const PREFIX := "tv_tape:"
const REEL := "reel"
const REEL_STORE := "tv_studio/reel"
const FILMS := "res://art/film/tv_%s.ogv"

## `lines` are [seconds in, voice line].
const TAPES: Dictionary[String, Dictionary] = {
	"ident": {"title": "STATION IDENT", "note": "Star sets. Runs :14", "seconds": 14.0, "tint": "#c9652a", "lines": [[7.5, "ident"]]},
	"signoff": {"title": "SIGN-OFF", "note": "Do not run before 6:00", "seconds": 32.0, "tint": "#14213d", "lines": [[3.0, "signoff_1"], [13.0, "signoff_2"]]},
	"leader": {"title": "COUNTDOWN LEADER", "note": "Stops at 2. Splice?", "seconds": 13.0, "tint": "#5b5e63"},
	"puppets": {"title": "THE BUTTON HOUR, NO. 13", "note": "LOST. Do not look for it", "seconds": 46.0, "tint": "#c79a3a",
			"lines": [[3.0, "puppet_1"], [9.0, "puppet_2"], [14.5, "puppet_3"], [21.0, "puppet_4"], [27.0, "puppet_5"], [33.5, "puppet_6"], [39.5, "puppet_7"]]},
	"doors": {"title": "SECURITY: ELEVATOR", "note": "Level 45. Tonight's", "seconds": 34.0, "tint": "#121316"},
	"evening": {"title": "EVENING EDITION", "note": "Undated. Both chairs warm", "seconds": 40.0, "tint": "#2f6f73",
			"lines": [[4.0, "evening_1"], [13.0, "evening_2"], [24.0, "evening_3"]]},
	"hearth": {"title": "HEARTH, HOLIDAY LOOP", "note": "4 hrs. Log never burns down", "seconds": 60.0, "tint": "#7a2f22"},
	"quiz": {"title": "NAME THAT ROOM, PILOT", "note": "Contestant wins. Who?", "seconds": 36.0, "tint": "#c9652a"},
	"clouds": {"title": "KNOW YOUR CLOUDS", "note": "Reel 2, 1967. Weather dept.", "seconds": 28.0, "tint": "#2f6f73", "film": true},
	"antenna": {"title": "CALLING THE MOON", "note": "1946. It answered", "seconds": 24.0, "tint": "#5b5e63", "film": true},
	"earth": {"title": "HOME, FROM AWAY", "note": "1971. Return to: IVY", "seconds": 27.0, "tint": "#14213d", "film": true},
	"airmail": {"title": "AIR MAIL, 1925", "note": "Count the towers", "seconds": 22.6, "tint": "#c79a3a", "film": true},
	"blank": {"title": "BLANK", "note": "Not blank   - Ivy", "seconds": 40.0, "tint": "#d9cfb8"},
}
## What the shelf by the door holds. The blank one is somewhere higher up.
const ON_SHELF: Array[String] = ["ident", "signoff", "leader", "evening", "puppets", "quiz", "doors", "hearth", "clouds", "antenna", "earth", "airmail"]


static func info(id: String) -> Dictionary:
	if id == REEL:
		var total := 0.0
		for part: String in reel():
			total += info(part).seconds
		return {"title": "YOUR REEL", "note": "Three parts, spliced", "seconds": maxf(total, 1.0), "tint": "#d9cfb8"}
	return TAPES.get(id, TAPES.blank)


## The three tapes spliced at the bench, or none.
static func reel() -> Array[String]:
	var found: Array[String] = []
	for part: Variant in Save.section("stations").get(REEL_STORE, []):
		if TAPES.has(String(part)):
			found.append(String(part))
	return found


## Which tape plays at a time on this one, and how far into it: [id, seconds].
static func resolve(id: String, seconds: float) -> Array:
	if id != REEL:
		return [id, seconds]
	for part: String in reel():
		var span: float = info(part).seconds
		if seconds < span:
			return [part, seconds]
		seconds -= span
	return ["leader", 0.0]


static func is_tape(held: Held) -> bool:
	return held != null and String(held.id).begins_with(PREFIX)


static func name_of(held: Held) -> String:
	return String(held.id).trim_prefix(PREFIX)


static func make(id: String) -> Held:
	var held := Held.new(StringName(PREFIX + id), "Tape: " + String(info(id).title).capitalize(), Vector3(0.25, 0.25, 0.045))
	held.pose = Transform3D(Basis.from_euler(Vector3(-0.15, -0.25, 0.04)), Vector3(0.24, -0.36, -0.55))
	case(held, id)
	return held


## Draws the tape's case into `parent`, standing, with its label toward +Z.
static func case(parent: Node3D, id: String) -> void:
	var data := info(id)
	var tint := String(data.tint)
	Blocks.add_mesh(parent, "Case", Blocks.rounded_mesh(Vector3(0.25, 0.25, 0.045), 0.008, tint + " r0.4"), Vector3(0, 0.125, 0))
	Blocks.add_mesh(parent, "Label", Blocks.box_mesh(Vector3(0.226, 0.132, 0.001), "#e2d8c2 r0.8"), Vector3(0, 0.155, 0.0232))
	Blocks.add_mesh(parent, "Band", Blocks.box_mesh(Vector3(0.226, 0.012, 0.0015), "#c9652a r0.6"), Vector3(0, 0.215, 0.0232))
	Blocks.add_mesh(parent, "Hub", Blocks.cylinder_mesh(Vector3(0.05, 0.002, 0.05), "#d9cfb8 r0.4"), Vector3(0, 0.055, 0.0232)).rotation.x = PI / 2.0
	_line(parent, String(data.title), "sign", 0.0185, Vector3(0, 0.182, 0.0245), Color("#14213d"))
	_line(parent, String(data.note), "hand", 0.026, Vector3(0, 0.137, 0.0245), Color("#25356b"))
	Blocks.light_from_probes(parent)


static func _line(parent: Node3D, text: String, font: String, height: float, at: Vector3, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = Lettering.font(font)
	label.font_size = 48
	label.outline_size = 0
	label.pixel_size = height / 48.0
	label.width = 0.22 / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.line_spacing = -10.0
	label.modulate = color
	label.position = at
	label.visibility_range_end = 7.0
	parent.add_child(label)
