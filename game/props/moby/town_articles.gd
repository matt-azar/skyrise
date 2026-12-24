class_name MobyTownArticles
extends Prop
## The desk of the owners, Captains Peleg and Bildad, with the ship's articles on it. Neither of them
## is there. Their two quills are, and argue about the player's lay. Then the player signs, with a
## name or a mark, under the last of the crew.
##
## The other areas find the name in `Pequod.memory` under "articles_name", and the lay under "articles_lay".

const NAME := "articles_name"
const LAY := "articles_lay"
const PAPER := Vector3(0.0, 0.797, 0.17)
const SHEET := Vector2(0.44, 0.52)
const LONGEST := 18
const INK := Color("221d2b")
const FINISHED := 1.6
## Who is on the ship's papers, and the part of the profit each will have.
const CREW: Array[Array] = [["Ahab, Master", 14], ["Starbuck, Mate", 25], ["Stubb, 2d Mate", 37], ["Flask, 3d Mate", 50], ["Tashtego", 88], ["Daggoo", 88], ["Quohog, his mark", 90], ["Perth, blacksmith", 100],
	["The carpenter", 110], ["The cooper", 110], ["Bulkington", 140], ["The old Manxman", 150], ["Fleece, cook", 160], ["Dough-Boy, steward", 180], ["Archy", 200], ["Cabaco", 200], ["Ishmael", 300], ["Ivy, ship’s boy", 777], ["Pip", 500]]
const MARKS: Array[String] = ["A queer round figure", "A whale, from the side", "A harpoon"]

var station_here: PropStation
var talk: MobyTownTalk
## "", "name" while typing, "mark" while choosing.
var writing := ""
var typed := ""

var _names: Label3D
var _lays: Label3D
var _signed: Label3D
var _lay_signed: Label3D
var _mark: MeshInstance3D
var _quills: Dictionary[String, Node3D] = {}
var _homes: Dictionary[String, Vector3] = {}
var _lines: Dictionary[String, Label3D] = {}
var _scratch: AudioStreamPlayer3D
var _who := ""
var _clock := 0.0
var _lay := 300


func _ready() -> void:
	_lay_out()
	station_here = station("Sign on for the voyage", "[1] [2] [3]  Answer      [E]  Go on      [Esc]  Leave", Vector3(0.8, 0.22, 0.6), Vector3(0, 0.88, 0.2),
			Vector3(0, 1.4, 0.52), Vector3(0, 0.8, 0.13))
	station_here.field_of_view = 52.0
	var peleg := Voice.add_to(self, Vector3(0.55, 1.2, -0.8), 1.0)
	var bildad := Voice.add_to(self, Vector3(-0.65, 1.2, -0.8), -1.0)
	talk = MobyTownTalk.open(self, "owners", station_here, {"peleg": peleg, "bildad": bildad})
	talk.wanted.connect(_wanted)
	talk.speaking.connect(_speaking)
	talk.ended.connect(station_here.leave)
	station_here.began.connect(func() -> void: talk.go("again" if _is_signed() else "start"))
	station_here.finished.connect(_stop_writing)
	station_here.pressed.connect(_pressed)
	_scratch = loop("loop_moby_town_scratch", Vector3(0, 0.85, 0), -14.0, 8.0)
	var ship := Pequod.of(self)
	if ship != null:
		ship.restored.connect(_show_signature)
	_show_signature()
	set_process(false)
	Blocks.light_from_probes(self)


func _lay_out() -> void:
	var made := BowlingAssembly.new()
	made.box(Vector3(SHEET.x, 0.002, SHEET.y), PAPER, "#cfc09a r0.95")
	made.box(Vector3(SHEET.x * 0.96, 0.0015, SHEET.y * 0.99), PAPER + Vector3(0.006, -0.0014, 0.004), "#bfae86 r0.95", Vector3(0, 1.5, 0))
	made.box(Vector3(0.001, 0.0005, SHEET.y * 0.78), PAPER + Vector3(0.115, 0.0012, 0.03), "#6e2a22 r0.9")
	for side: float in [-1.0, 1.0]: # A slip for each captain's pen.
		made.box(Vector3(0.2, 0.002, 0.15), Vector3(side * 0.37, 0.797, 0.0), "#d3c6a0 r0.95", Vector3(0, -side * 9.0, 0))
	for corner: Vector2 in [Vector2(-0.19, -0.05), Vector2(0.2, -0.05)]:
		made.lathe([Vector2(0.018, 0), Vector2(0.02, 0.008), Vector2(0.008, 0.014), Vector2(0.01, 0.03), Vector2(0, 0.034)], Vector3(corner.x, 0.798, corner.y), "#4b4f52 r0.5 m0.4")
	part(made.build(), Vector3.ZERO)
	_written("SHIP’S ARTICLES", 0.017, Vector3(0, 0, -0.228), "serif_bold")
	_written("It is agreed between the Owners and the Seamen of the Ship Pequod, of Nantucket,\nnow bound round the world, that each shall have his Lay and no more.", 0.0072, Vector3(0, 0, -0.2), "serif")
	var names := PackedStringArray()
	var lays := PackedStringArray()
	for one: Array in CREW:
		names.append(String(one[0]))
		lays.append("1/%d" % int(one[1]))
	_names = _written("\n".join(names), 0.0155, Vector3(-0.19, 0, 0.007), "hand", HORIZONTAL_ALIGNMENT_LEFT)
	_lays = _written("\n".join(lays), 0.0155, Vector3(0.128, 0, 0.007), "hand", HORIZONTAL_ALIGNMENT_LEFT)
	_signed = _written("", 0.026, Vector3(-0.19, 0, 0.222), "script", HORIZONTAL_ALIGNMENT_LEFT)
	_lay_signed = _written("", 0.02, Vector3(0.128, 0, 0.222), "hand", HORIZONTAL_ALIGNMENT_LEFT)
	_mark = part(null, PAPER + Vector3(-0.13, 0.002, 0.222))
	for who: String in ["peleg", "bildad"]:
		var side := 1.0 if who == "peleg" else -1.0
		_homes[who] = Vector3(side * 0.37, 0.8, 0.02)
		_lines[who] = _written("", 0.015, Vector3(side * 0.37, 0, -0.17), "hand")
		_lines[who].rotation.y = -side * deg_to_rad(9.0)
		_quills[who] = pivot(_homes[who])
		part(_quill("#b9b09a r0.8" if who == "bildad" else "#3a342e r0.8"), Vector3.ZERO, _quills[who])
		_quills[who].rotation = Vector3(deg_to_rad(-38), side * 0.3, -side * 0.45)


## Ink on the articles. The place counts from the middle of the sheet.
func _written(text: String, height: float, at: Vector3, font: String, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label3D:
	var label := words(text, height, PAPER + at + Vector3.UP * 0.0022, INK, font)
	label.rotation.x = -PI / 2.0
	label.horizontal_alignment = align
	label.line_spacing = -9.0
	label.visibility_range_end = 5.0
	return label


## A goose quill standing on its nib.
func _quill(color: String) -> Mesh:
	var made := BowlingAssembly.new()
	made.tube([Vector3.ZERO, Vector3(0, 0.05, 0), Vector3(0.004, 0.13, 0), Vector3(0.018, 0.23, 0)], 0.0022, "#a59a7c r0.6")
	made.cylinder(0.0014, 0.012, Vector3(0, 0.004, 0), "#15130f r0.4")
	made.prism(PackedVector2Array([Vector2(0.002, 0.075), Vector2(0.021, 0.1), Vector2(0.032, 0.17), Vector2(0.028, 0.235), Vector2(0.017, 0.25), Vector2(-0.004, 0.225), Vector2(-0.012, 0.17), Vector2(-0.007, 0.11)]), 0.0012, Vector3.ZERO, color)
	return made.build()


func _process(delta: float) -> void:
	_clock += delta
	for who: String in _quills:
		var busy := who == _who
		var to := _homes[who]
		if busy: # Across the slip, line by line, with a wobble for the letters.
			var along := fmod(_clock * 0.55, 1.0)
			to += Vector3((along - 0.5) * 0.15, absf(sin(_clock * 19.0)) * 0.004, fmod(floorf(_clock * 0.55), 6.0) * 0.018 - 0.05 + sin(_clock * 27.0) * 0.004)
		_quills[who].position = _quills[who].position.lerp(to, 1.0 - exp(-14.0 * delta))
	if not station_here.in_use() and _who.is_empty():
		set_process(false)


func _speaking(who: String, now: bool) -> void:
	_who = who if now else ""
	set_process(true)
	if now:
		_scratch.play()
	else:
		_scratch.stop()
	if now and talk.line() == "bildad_777":
		_lines.bildad.text = "777"
	if now and talk.line() == "peleg_300":
		_lines.peleg.text = "300 !"


func _wanted(what: String) -> void:
	match what:
		"wild":
			sound("moby_town_thump", Vector3(0.6, 0.8, -0.4), -2.0)
			sound("moby_town_thump", Vector3(-0.3, 0.1, -0.6), -5.0, 0.8)
			_lines.peleg.text = "300 ! ! !"
			talk.go("squall")
		"long":
			_lay = 777
			talk.go("long_lay")
		"short":
			_lay = 300
			talk.go("pens")
		"name":
			set_deferred(&"writing", "name") # After the key that chose this has been dealt with.
			typed = ""
			station_here.say_hint("Type your name      [Enter]  Sign      [Backspace]  Rub out")
			_signed.text = "|"
		"mark":
			set_deferred(&"writing", "mark")
			Captions.offer(self, MARKS)


func _pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if writing.is_empty() or key == null or not key.is_pressed():
		return
	if writing == "mark":
		var pick := Captions.picked(event)
		if pick >= 0 and pick < MARKS.size():
			sign_with("", pick)
		return
	if key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		if not typed.strip_edges().is_empty():
			sign_with(typed.strip_edges())
		return
	if key.keycode == KEY_BACKSPACE:
		typed = typed.left(-1)
	elif key.unicode >= 32 and key.unicode != 127 and typed.length() < LONGEST:
		typed += String.chr(key.unicode)
		sound("moby_town_nib", PAPER, -14.0, randf_range(0.9, 1.15))
	_signed.text = typed + "|"


## Puts the player on the ship's papers.
func sign_with(who: String, mark := -1) -> void:
	writing = ""
	Captions.offer(self, [])
	sound("moby_town_flourish", PAPER, -6.0)
	var ship := Pequod.of(self)
	if ship != null:
		ship.memory[NAME] = who if mark < 0 else "mark:%d" % mark
		ship.memory[LAY] = _lay
	_show_signature()
	await get_tree().create_timer(FINISHED, false).timeout
	Pequod.enter(self, "articles")
	if station_here.in_use():
		await get_tree().create_timer(FINISHED, false).timeout
	if station_here.in_use():
		station_here.say_hint("[E]  Go on      [Esc]  Leave")
		talk.go("signed")


func _is_signed() -> bool:
	var ship := Pequod.of(self)
	return ship != null and ship.memory.has(NAME)


func _stop_writing() -> void:
	writing = ""
	_who = ""
	_scratch.stop()
	_show_signature()


func _show_signature() -> void:
	_signed.text = ""
	_lay_signed.text = ""
	_mark.mesh = null
	if not _is_signed():
		return
	var ship := Pequod.of(self)
	var who := String(ship.memory[NAME])
	_lay_signed.text = "1/%d" % int(ship.memory.get(LAY, 300))
	_lines.bildad.text = "777"
	_lines.peleg.text = "300 ! ! !"
	if who.begins_with("mark:"):
		_mark.mesh = _drawn(int(who.get_slice(":", 1)))
	else:
		_signed.text = who


## A mark in ink, lying on the paper.
func _drawn(which: int) -> Mesh:
	var made := BowlingAssembly.new()
	var ink := "#221d2b r0.5"
	var strokes: Array[Array] = []
	match which:
		0:
			for ring: float in [0.017, 0.011, 0.004]:
				strokes.append(range(17).map(func(i: int) -> Vector2: return Vector2.from_angle(i * TAU / 16.0) * ring * (1.0 + 0.08 * sin(i * 2.0))))
			strokes.append([Vector2(-0.02, 0), Vector2(0.02, 0.001)])
			strokes.append([Vector2(0, -0.02), Vector2(0.001, 0.02)])
		1:
			strokes.append([Vector2(-0.036, 0.004), Vector2(-0.035, -0.012), Vector2(-0.015, -0.015), Vector2(0.01, -0.01), Vector2(0.026, 0.0), Vector2(0.038, -0.012), Vector2(0.034, 0.002), Vector2(0.04, 0.012), Vector2(0.026, 0.006), Vector2(0.0, 0.012), Vector2(-0.024, 0.012), Vector2(-0.036, 0.004), Vector2(-0.018, 0.006)])
			strokes.append([Vector2(-0.03, -0.016), Vector2(-0.036, -0.026)])
			strokes.append([Vector2(-0.029, -0.016), Vector2(-0.024, -0.027)])
		_:
			strokes.append([Vector2(-0.045, 0.004), Vector2(0.04, -0.003)])
			strokes.append([Vector2(0.03, -0.013), Vector2(0.048, -0.004), Vector2(0.032, 0.008)])
	for stroke: Array in strokes:
		var path: Array[Vector3] = []
		for at: Vector2 in stroke:
			path.append(Vector3(at.x, 0, at.y))
		made.tube(path, 0.0009, ink, 4)
	return made.build()
