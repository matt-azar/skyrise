extends WhiteRoomBathFitting
## The bathroom cabinet: two doors, and shelves of things with labels that are
## nearly words.

var jar_open := false

var _lid: Node3D
var _jar: Interactable


func _ready() -> void:
	remember()
	middle = Vector3(0, 1.1, 0.2)
	for side: float in [-1.0, 1.0]:
		var door := pivot(Vector3(side * 0.44, 1.12, 0.325))
		var over := -side * 0.215
		rounded(Vector3(0.425, 1.72, 0.026), 0.006, Vector3(over, 0, 0), WHITE, door)
		for edge: float in [-1.0, 1.0]:
			box(Vector3(0.3, 0.012, 0.012), Vector3(over, edge * 0.78, 0.016), GOLD, door)
			box(Vector3(0.012, 1.572, 0.012), Vector3(over + edge * 0.15, 0, 0.016), GOLD, door)
		ball(0.016, Vector3(-side * 0.4, 0, 0.032), GOLD, door)
		merge_parts(door)
		var one := opens(door, ^"rotation:y", side * deg_to_rad(112.0), "the cabinet", Vector3(0.425, 1.72, 0.06), Vector3(over, 0, 0))
		if side < 0.0:
			one.line = "Everything a person needs, from a list of what they were seen holding."
	_bottles()
	_make_jar()
	live()


func more() -> Variant:
	return jar_open


func restore_more(state: Variant) -> void:
	_open_jar(bool(state), true)


func _bottles() -> void:
	var ink := Color("4a5a62")
	var labels: Array[String] = ["COUGH", "SLEEP", "HANDS", "KNEES", "SUNDAY"]
	var shelf := pivot(Vector3(0, 1.32, 0.14))
	for i: int in 5:
		var at := Vector3((i - 2) * 0.155, 0, 0)
		lathe([Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.047, 0.01), Vector2(0.047, 0.14), Vector2(0.02, 0.17), Vector2(0.02, 0.19), Vector2(0.0, 0.19)], at, ["#7a8f98 r0.1", "#a8836a r0.1"][i % 2], shelf)
		cylinder(0.024, 0.03, at + Vector3(0, 0.2, 0), GOLD, shelf)
		box(Vector3(0.068, 0.05, 0.002), at + Vector3(0, 0.07, 0.047), "#f2f0e6 r0.9", shelf)
	merge_parts(shelf)
	for i: int in 5:
		nearly(labels[i], 0.017, shelf.position + Vector3((i - 2) * 0.155, 0.07, 0.049), ink)
	handle("Read the labels", Vector3(0.8, 0.24, 0.12), Vector3(0, 1.43, 0.15), func(_player: Player) -> void:
		Captions.say(self, "The letters are nearly letters. The bottles do not open."))
	# A comb, a rolled bandage and a sponge that is a stone.
	var low := pivot(Vector3(0, 0.75, 0.14))
	rounded(Vector3(0.17, 0.02, 0.01), 0.004, Vector3(-0.28, 0.045, 0.03), "#3a3f42 r0.3", low)
	for i: int in 22:
		box(Vector3(0.003, 0.035, 0.004), Vector3(-0.357 + i * 0.0074, 0.018, 0.03), "#3a3f42 r0.3", low)
	cylinder(0.04, 0.07, Vector3(0.0, 0.035, 0.0), LINEN, low)
	cylinder(0.04, 0.07, Vector3(0.09, 0.035, 0.02), LINEN, low)
	part(Shapes.sphere(Vector3(0.15, 0.09, 0.11), Blocks.material("#c9b98c r0.95"), 14), Vector3(0.28, 0.045, 0), low)
	merge_parts(low)
	handle("Comb your hair", Vector3(0.24, 0.12, 0.14), Vector3(-0.28, 0.79, 0.16), func(_player: Player) -> void:
		sound(S + "lather", Vector3(-0.28, 0.79, 0.2), -16.0, 1.7)
		Captions.say(self, "It works. Every tooth is a slightly different length."))
	handle("Squeeze the sponge", Vector3(0.2, 0.14, 0.14), Vector3(0.28, 0.8, 0.16), func(_player: Player) -> void:
		sound(S + "knock", Vector3(0.28, 0.8, 0.2), -10.0, 1.4)
		Captions.say(self, "It is a stone, shaped like a sponge."))


func _make_jar() -> void:
	var at := Vector3(0, 1.02, 0.14)
	lathe([Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.09, 0.03), Vector2(0.09, 0.11), Vector2(0.075, 0.135), Vector2(0.066, 0.135), Vector2(0.066, 0.1), Vector2(0.0, 0.095)], at, CHINA)
	for band: float in [0.028, 0.112]:
		lathe([Vector2(0.0905, 0.0), Vector2(0.0915, 0.003), Vector2(0.0905, 0.006)], at + Vector3(0, band, 0), GOLD)
	nearly("BATH SALT", 0.021, at + Vector3(0, 0.072, 0.0925), Color("4a5a62"))
	_lid = pivot(at + Vector3(0, 0.137, 0))
	lathe([Vector2(0.0, 0.0), Vector2(0.078, 0.0), Vector2(0.078, 0.008), Vector2(0.03, 0.03), Vector2(0.0, 0.034)], Vector3.ZERO, CHINA, _lid)
	ball(0.014, Vector3(0, 0.044, 0), GOLD, _lid)
	merge_parts(_lid)
	_jar = handle("Open the jar", Vector3(0.22, 0.22, 0.16), at + Vector3(0, 0.1, 0.01), func(_player: Player) -> void:
		_open_jar(not jar_open)
		if jar_open:
			Captions.say(self, "White crystals. They smell of nothing, very strongly."))


func _open_jar(now: bool, instant := false) -> void:
	jar_open = now
	_jar.prompt = "Close the jar" if now else "Open the jar"
	var goal := Vector3(0.16, 1.006, 0.17) if now else Vector3(0, 1.157, 0.14)
	if instant:
		_lid.position = goal
		return
	sound(S + "lid", goal, -10.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_lid, "position", goal + Vector3(0, 0.07 if not now else 0.17, 0), 0.3)
	tween.tween_property(_lid, "position", goal, 0.25)
