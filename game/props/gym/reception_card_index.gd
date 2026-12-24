extends Prop
## The members, on cards. A and D flip through them. The player's own card turns
## up at the end once there is one.

const SIZE := Vector2(0.2, 0.125)

var _station: PropStation
var _card: Node3D
var _at := 0


func _ready() -> void:
	var made := BowlingAssembly.new()
	for i: int in 26:
		var z := -0.145 + i * 0.0112
		made.box(Vector3(0.2, 0.1, 0.0012), Vector3(0, 0.068, z), "#efe9dc r0.9", Vector3(-12, 0, 0))
		if i % 4 == 0:
			made.box(Vector3(0.036, 0.014, 0.0014), Vector3(-0.08 + (i / 4) * 0.026, 0.123, z - 0.011), [GymClub.ORANGE, GymClub.SKY, GymClub.YELLOW][(i / 4) % 3], Vector3(-12, 0, 0))
	made.text("MEMBERS", 0.03, Vector3(0, 0.045, 0.171), GymClub.WHITE, "round")
	part(made.build(), Vector3.ZERO)
	_card = pivot(Vector3(0, 0.16, 0.02))
	_card.rotation.x = -0.35
	_card.hide()
	_station = station("Look through the members", "[A] [D]  Next card      [Esc]  Step back", Vector3(0.24, 0.13, 0.34), Vector3(0, 0.075, 0), Vector3(0, 0.36, 0.3), Vector3(0, 0.16, 0.02))
	_station.field_of_view = 50.0
	_station.began.connect(func() -> void: show_card(_at))
	_station.finished.connect(func() -> void: _card.hide())
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right"):
			show_card(_at + 1)
		elif event.is_action_pressed(&"left"):
			show_card(_at - 1))


func cards() -> Array:
	var all: Array = (GymReception.data().cards as Array).duplicate()
	if Facts.has("gym.member"):
		all.append({"name": "YOU", "number": "0065", "since": 1974, "sport": "To be decided", "note": "New. Seems nice. Let them get on with it.", "pose": int(Facts.value("gym.member", 0))})
	return all


func show_card(which: int) -> void:
	var all := cards()
	_at = posmod(which, all.size())
	var facts: Dictionary = all[_at]
	for old: Node in _card.get_children():
		old.queue_free()
	var made := BowlingAssembly.new()
	made.rounded(Vector3(SIZE.x, SIZE.y, 0.0016), 0.0007, Vector3.ZERO, "#f7f3e8 r0.85")
	made.box(Vector3(SIZE.x, 0.012, 0.0004), Vector3(0, 0.05, 0.001), GymClub.COBALT)
	made.text("LAPWING ATHLETIC CLUB", 0.0085, Vector3(0, 0.05, 0.0014), GymClub.WHITE, "round")
	made.box(Vector3(0.05, 0.062, 0.0004), Vector3(-0.066, 0.006, 0.001), GymClub.SKY)
	if facts.name != "IVY": # Hers has no picture. The corners that held it are still there.
		var outline := PackedVector2Array()
		for point: Vector2 in GymReception.bust(int(facts.get("pose", _at))):
			outline.append(point * 0.05)
		made.prism(outline, 0.0004, Vector3(-0.066, -0.025, 0.0013), GymClub.INK)
	part(made.build(), Vector3.ZERO, _card)
	for line: Array in [[facts.name, 0.018, 0.026, "typed"], ["No. %s     since %d" % [facts.number, facts.since], 0.0095, 0.008, "typed"], [facts.sport, 0.0115, -0.007, "typed"]]:
		var label := words(line[0], line[1], Vector3(-0.032, line[2], 0.0016), Color("26304a"), line[3], _card)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var note := words(facts.note, 0.0125, Vector3(-0.09, -0.042, 0.0016), Color("1f57b8"), "hand", _card)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	note.width = 0.18 / note.pixel_size
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.line_spacing = -8.0
	_card.show()
	_card.position.y = 0.13
	create_tween().tween_property(_card, "position:y", 0.16, 0.12)
	sound("card", _card.position, -12.0, randf_range(0.95, 1.1))
