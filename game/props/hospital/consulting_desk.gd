class_name HospitalConsultingDesk
extends HospitalConsultingProp
## The doctor's desk. Choose a patient's card and write them a prescription in his hand,
## which is terrible until his glasses are found. The drawers are his own business.

const TOP := 0.7625
const PAD := Vector3(0.02, TOP + 0.004, 0.13)
const PAD_SIZE := Vector2(0.17, 0.23)
const CARD := Vector3(-0.23, TOP + 0.003, 0.1)
const PEN_REST := Vector3(0.18, TOP + 0.008, 0.12)
## Where the words of a prescription lie on the pad: across, down and how long.
const SCRAWLS: Array[Vector3] = [
	Vector3(-0.062, -0.05, 0.05), Vector3(0.0, -0.052, 0.062), Vector3(-0.058, -0.024, 0.036), Vector3(-0.012, -0.022, 0.028), Vector3(0.028, -0.025, 0.04),
	Vector3(-0.062, 0.002, 0.066), Vector3(0.018, 0.0, 0.05), Vector3(-0.055, 0.026, 0.03), Vector3(-0.016, 0.028, 0.056),
]

var order: Array[String] = [] ## Patients' ids.
var which := 0
var is_written := false
var is_writing := false

var _station: PropStation
var _name: Label3D
var _work: Label3D
var _complaint: Label3D
var _sheet: Node3D
var _scrawl: Node3D
var _pen: Node3D
var _pen_home: Transform3D


func _ready() -> void:
	for id: String in Hospital.data().patients:
		order.append(id)
	order.sort_custom(func(a: String, b: String) -> bool: return int(Hospital.patient(a).bed) < int(Hospital.patient(b).bed))
	_station = station("Write a prescription", "", Vector3(0.62, 0.12, 0.44), Vector3(0, 0.82, 0.14), Vector3(-0.05, 1.24, 0.44), Vector3(-0.05, 0.77, 0.11))
	_station.field_of_view = 48.0
	_station.began.connect(_begin)
	_station.finished.connect(func() -> void:
		_round += 1
		is_writing = false
		_rest_pen())
	_station.pressed.connect(_pressed)
	var made := BowlingAssembly.new()
	made.box(Vector3(PAD_SIZE.x + 0.006, 0.006, PAD_SIZE.y + 0.006), PAD + Vector3(0, -0.0035, 0), "#d9d0b8 r0.9")
	# A drawer of patients' cards, open at one
	made.rounded(Vector3(0.24, 0.012, 0.17), 0.004, CARD + Vector3(0, 0.002, 0.0), BIRCH)
	made.box(Vector3(0.22, 0.003, 0.148), CARD + Vector3(0, 0.009, 0), "#f1ead8 r0.9")
	made.box(Vector3(0.22, 0.0005, 0.0012), CARD + Vector3(0, 0.011, -0.04), "#b3261a r0.9")
	for i: int in 4:
		made.box(Vector3(0.22, 0.0005, 0.0006), CARD + Vector3(0, 0.011, -0.018 + i * 0.023), "#8fa6c8 r0.9")
	part(made.build(), Vector3.ZERO)
	_name = _write("", 0.0165, CARD + Vector3(-0.102, 0.0115, -0.054), "typed")
	_work = _write("", 0.0115, CARD + Vector3(-0.102, 0.0115, -0.029), "typed")
	_complaint = _write("", 0.0185, CARD + Vector3(-0.102, 0.0115, 0.018), "hand")
	_complaint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_complaint.width = 0.205 / _complaint.pixel_size
	_complaint.line_spacing = -12.0
	_sheet = pivot(PAD)
	var paper := BowlingAssembly.new()
	paper.box(Vector3(PAD_SIZE.x, 0.0008, PAD_SIZE.y), Vector3.ZERO, "#f3edda r0.9")
	var flat := Vector3(-90, 0, 0)
	paper.text("HALE MEMORIAL HOSPITAL", 0.0095, Vector3(0, 0.0008, -0.103), COBALT, "sign", flat)
	paper.text("Emil Farrow, M.D.", 0.012, Vector3(0, 0.0008, -0.09), COBALT, "serif_italic", flat)
	paper.box(Vector3(0.15, 0.0004, 0.0008), Vector3(0, 0.0007, -0.081), COBALT)
	paper.text("Rx", 0.03, Vector3(-0.064, 0.0008, -0.066), COBALT, "serif_italic", flat)
	paper.box(Vector3(0.09, 0.0004, 0.0008), Vector3(0.03, 0.0007, 0.093), COBALT)
	part(paper.build(), Vector3.ZERO, _sheet)
	_scrawl = pivot(Vector3(0, 0.001, 0), _sheet)
	_pen = pivot(PEN_REST)
	var pen := BowlingAssembly.new() # Its point is the origin and it lies along +X.
	pen.lathe([Vector2(0, 0), Vector2(0.0008, 0), Vector2(0.0035, 0.018), Vector2(0.0055, 0.024), Vector2(0.006, 0.09), Vector2(0.0048, 0.13), Vector2(0, 0.133)], Vector3.ZERO, "#17307f r0.15", Vector3(0, 0, -90))
	pen.cylinder(0.0063, 0.005, Vector3(0.076, 0, 0), BRASS, Vector3(0, 0, 90), 14)
	part(pen.build(), Vector3.ZERO, _pen)
	_pen.rotation = Vector3(0, 0.5, 0)
	_pen_home = _pen.transform
	_make_drawers()
	_show_card()
	Hospital.listen_to(self, "loop_hospital_consulting_heard_books", "Everything he meant to answer.")


func _write(text: String, tall: float, at: Vector3, font: String) -> Label3D:
	var label := words(text, tall, at, Color("2a2622"), font)
	label.rotation.x = -PI / 2.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return label


func _make_drawers() -> void:
	var told: Array[String] = [
		"Seven spectacle cases. All empty.", "Slippers. One of them is somebody else's.", "Every card a patient ever sent him. It barely shuts.",
		"Pencils, all bitten at the same height.", "A cheese sandwich, prescribed for four o'clock.", "A house built of tongue depressors. There is a light on inside.",
	]
	var inside: Array[Callable] = [_cases, _slippers, _letters, _pencils, _sandwich, _little_house]
	for i: int in 6:
		var x := -0.6 if i < 3 else 0.6
		drawer(Vector3(0.38, 0.17, 0.4), Vector3(x, 0.6 - (i % 3) * 0.19, 0.392), BIRCH, told[i], inside[i])


func _cases(tray: Node3D) -> void:
	var made := BowlingAssembly.new()
	for i: int in 7:
		made.rounded(Vector3(0.15, 0.03, 0.055), 0.014, Vector3(-0.085 + (i % 2) * 0.17, 0.018 + (i / 4) * 0.03, 0.13 - (i % 4) * 0.066), ["#4c1712 r0.5", "#17307f r0.5", "#2a2624 r0.5", "#6a5a3a r0.6"][i % 4], Vector3(0, (i * 7) % 11 - 5, 0))
	part(made.build(), Vector3.ZERO, tray)


func _slippers(tray: Node3D) -> void:
	var made := BowlingAssembly.new()
	for i: int in 2:
		var color := "#24345f r0.95" if i == 0 else "#7a2a20 r0.95"
		made.rounded(Vector3(0.09, 0.018, 0.25), 0.008, Vector3(-0.07 + i * 0.14, 0.01, 0.06), "#7d6a45 r0.95", Vector3(0, i * 9 - 4, 0))
		made.ball(Vector3(0.096, 0.085, 0.13), Vector3(-0.07 + i * 0.14, 0.03, 0.12 - 0.01 * i), color)
	part(made.build(), Vector3.ZERO, tray)


func _letters(tray: Node3D) -> void:
	var made := BowlingAssembly.new()
	for i: int in 22:
		made.box(Vector3(0.12, 0.085, 0.0015), Vector3(-0.08 + (i % 2) * 0.155, 0.045 + (i % 3) * 0.004, 0.17 - i * 0.012), ["#ece4cc r0.9", "#d8c8a4 r0.9", "#c9d2dc r0.9", "#e6c8bc r0.9"][i % 4], Vector3(-14, 0, (i * 5) % 7 - 3))
	part(made.build(), Vector3.ZERO, tray)


func _pencils(tray: Node3D) -> void:
	var made := BowlingAssembly.new()
	for i: int in 12:
		var at := Vector3(-0.13 + i * 0.024, 0.005, 0.09 + (i * 7 % 5) * 0.01)
		var turn := Vector3(90, 0, (i * 11) % 9 - 4)
		made.cylinder(0.004, 0.14, at, ["#d8a020 r0.5", "#17307f r0.4", "#8a1a10 r0.5"][i % 3], turn, 6)
		made.cylinder(0.0034, 0.02, at + Vector3(0, 0, -0.078), "#d9b98a r0.8", turn, 6)
	made.rounded(Vector3(0.05, 0.016, 0.03), 0.005, Vector3(0.05, 0.01, -0.06), "#d99a94 r0.9")
	part(made.build(), Vector3.ZERO, tray)


func _sandwich(tray: Node3D) -> void:
	var made := BowlingAssembly.new()
	made.box(Vector3(0.24, 0.001, 0.2), Vector3(0, 0.002, 0.07), "#e9e4d4 r0.7", Vector3(0, 12, 0))
	var outline := PackedVector2Array([Vector2(-0.065, 0), Vector2(0.065, 0), Vector2(0, 0.065)])
	for half: int in 2:
		for layer: Array in [[0.0, 0.016, "#c99a5c r0.9", 1.0], [0.016, 0.006, "#e8b840 r0.6", 1.06], [0.022, 0.004, "#6f9a4a r0.8", 1.1], [0.026, 0.016, "#c99a5c r0.9", 1.0]]:
			var grown := PackedVector2Array()
			for point: Vector2 in outline:
				grown.append(point * float(layer[3]))
			made.prism(grown, float(layer[1]), Vector3(-0.012 + half * 0.02, 0.005 + float(layer[0]) + float(layer[1]) / 2.0, 0.045 + half * 0.05), layer[2], Vector3(-90, half * 180, 0))
	part(made.build(), Vector3.ZERO, tray)


func _little_house(tray: Node3D) -> void:
	var made := BowlingAssembly.new()
	var stick := "#d9b98a r0.8"
	for i: int in 5:
		for side: float in [-1.0, 1.0]:
			made.rounded(Vector3(0.13, 0.013, 0.004), 0.0018, Vector3(0, 0.008 + i * 0.0145, 0.08 + side * 0.045), stick)
			made.rounded(Vector3(0.004, 0.013, 0.1), 0.0018, Vector3(side * 0.058, 0.015 + i * 0.0145, 0.08), stick)
	for i: int in 9:
		for side: float in [-1.0, 1.0]:
			made.rounded(Vector3(0.016, 0.003, 0.075), 0.0014, Vector3(-0.066 + i * 0.0165, 0.099, 0.08 + side * 0.03), stick, Vector3(side * 35, 0, 0))
	made.box(Vector3(0.022, 0.024, 0.002), Vector3(-0.02, 0.042, 0.1285), "#ffd070 r0.5 g3")
	made.box(Vector3(0.02, 0.042, 0.002), Vector3(0.025, 0.024, 0.1285), "#17307f r0.5")
	part(made.build(), Vector3.ZERO, tray)


func _begin() -> void:
	_round += 1
	is_writing = false
	is_written = false
	_clear()
	_show_card()
	_hint()
	say("desk_start_glasses" if _can_see() else "desk_start")


func _hint() -> void:
	_station.say_hint(("[Space]  Tear it off" if is_written and not _medicine().is_empty() else ("" if is_written else "[Space]  Write")) + "     [A] [D]  Another patient     [Esc]  Put down the pen")


func _can_see() -> bool:
	return recall("glasses", "") == "back"


func _medicine() -> String:
	return String(Hospital.patient(order[which]).get("medicine", ""))


func _pressed(event: InputEvent) -> void:
	if is_writing:
		return
	if event.is_action_pressed(&"left"):
		choose(which - 1)
	elif event.is_action_pressed(&"right"):
		choose(which + 1)
	elif event.is_action_pressed(&"fire"):
		if not is_written:
			write()
		elif not _medicine().is_empty():
			tear_off()


func choose(to: int) -> void:
	which = posmod(to, order.size())
	is_written = false
	_clear()
	_show_card()
	_hint()
	sound("card", CARD, -12.0)


func _show_card() -> void:
	var about := Hospital.patient(order[which])
	_name.text = "Bed %d. %s" % [int(about.bed), about.name]
	var wide := _name.font.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _name.font_size).x * _name.pixel_size
	_name.scale = Vector3.ONE * minf(1.0, 0.205 / wide)
	_work.text = String(about.work)
	_complaint.text = String(about.complaint)


func _clear() -> void:
	for old: Node in _scrawl.get_children():
		old.queue_free()


## Fills in the sheet, a word at a time.
func write() -> void:
	is_writing = true
	_clear()
	sound("hospital_consulting_scrawl", PAD, -4.0, randf_range(0.95, 1.05))
	var lines := _plain_words()
	var turn := randi()
	for i: int in SCRAWLS.size():
		var at := SCRAWLS[i]
		_pen.rotation = Vector3(0, 0.75, 0.75)
		_pen.position = PAD + Vector3(at.x + at.z, 0.002, at.y)
		if lines.is_empty():
			var made := BowlingAssembly.new()
			made.tube(_squiggle(at.z, turn + i), 0.00075, "#1a2f78 r0.8", 4)
			part(made.build(), Vector3(at.x, 0.0004, at.y), _scrawl)
		elif i < lines.size():
			var label := words(lines[i], 0.0155, Vector3(-0.062, 0.0008, -0.046 + i * 0.0175), Color("1a2f78"), "hand", _scrawl)
			label.rotation.x = -PI / 2.0
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		if not await still_here(0.14):
			return
	var signed := BowlingAssembly.new()
	signed.tube(_squiggle(0.075, 7, 1.8), 0.0009, "#1a2f78 r0.8", 4)
	part(signed.build(), Vector3(0.0, 0.0004, 0.087), _scrawl)
	is_writing = false
	is_written = true
	_rest_pen()
	_hint()
	if _medicine().is_empty():
		say("desk_ivy")
	elif not _can_see():
		say(["desk_written_1", "desk_written_2", "desk_written_3"][which % 3])


## What it says when it can be read: always for Ivy, and for all once he can see.
func _plain_words() -> Array[String]:
	var lines: Array[String] = []
	var medicine := Hospital.medicine(_medicine())
	if medicine.is_empty():
		lines.append_array(["Sit with her a while.", "Count along.", "", "Repeat as needed."])
	elif _can_see():
		lines.append(String(medicine.name))
		var line := ""
		for word: String in String(medicine.directions).split(" "):
			if line.length() + word.length() > 24:
				lines.append(line)
				line = ""
			line += ("" if line.is_empty() else " ") + word
		lines.append(line)
	return lines


## A doctor's word: loops, a tall letter somewhere, and a tail that gives up.
func _squiggle(long: float, seed_: int, tall := 1.0) -> Array[Vector3]:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_
	var path: Array[Vector3] = []
	var bumps := maxi(int(long / 0.007), 3)
	for i: int in bumps * 6:
		var along := i / float(bumps * 6 - 1)
		var high := (0.0028 if dice.randi() % 11 else 0.0075) * tall * (1.0 - along * 0.75)
		path.append(Vector3(along * long + 0.0016 * tall * cos(i * TAU / 6.0), 0, -high * sin(i * TAU / 6.0) + 0.002 * sin(along * 3.0)))
	return path


func _rest_pen() -> void:
	if is_inside_tree():
		_pen.transform = _pen_home


## Gives the visitor the sheet, to take to the pharmacy.
func tear_off() -> void:
	var player := _station.player
	if player == null:
		return
	var id := _medicine()
	sound("hospital_consulting_tear", PAD, -5.0)
	_station.leave()
	Hands.of(player).take(HospitalThings.make("hospital_rx:" + id))
	Captions.say(self, "For %s. The pharmacy can read it. Nobody knows how." % Hospital.patient(order[which]).name)
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.tell(&"rx", {"medicine": id, "patient": order[which]})
	_clear()
	is_written = false
