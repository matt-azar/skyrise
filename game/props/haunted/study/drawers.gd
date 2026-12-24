class_name HauntedStudyDrawers
extends HauntedProp
## Drawers that slide open, each with something in it. The prop's boxes are the
## furniture around them.
##
## Each is [x, y, z, width, height, depth, what is in it, words], where the
## place is the middle of its front and the words are said the first time.

@export var drawers: Array = []
@export var front := "haunted_wood"

var _trays: Array[Node3D] = []
var _insides: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _open := 0
var _told: Dictionary[int, bool] = {}
var _moth: HauntedStudyMoth
var _moth_home: Transform3D
var _wings: AudioStreamPlayer3D
var _out := false


func _ready() -> void:
	remember()
	for i: int in drawers.size():
		_build(i)


func _build(i: int) -> void:
	var data: Array = drawers[i]
	var size := Vector3(data[3], data[4], data[5])
	var tray := pivot(Vector3(data[0], data[1], data[2]))
	rounded(Vector3(size.x, size.y, 0.02), 0.005, Vector3.ZERO, front, tray)
	rounded(Vector3(size.x - 0.05, size.y - 0.045, 0.026), 0.004, Vector3.ZERO, front, tray)
	for x: float in ([-0.25, 0.25] if size.x > 0.45 else [0.0]):
		var knob := lathe([Vector2(0, 0), Vector2(0.014, 0.0), Vector2(0.007, 0.006), Vector2(0.007, 0.014), Vector2(0.015, 0.022), Vector2(0.011, 0.03), Vector2(0, 0.032)], Vector3(x * size.x, 0, 0.013), "haunted_brass", tray)
		knob.rotation.x = PI / 2.0
	var low := -size.y / 2.0 + 0.012
	var inside := pivot(Vector3(0, low, -size.z / 2.0), tray)
	box(Vector3(size.x - 0.03, 0.008, size.z - 0.02), Vector3.ZERO, "#3a2718 r0.8", inside)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.01, size.y - 0.03, size.z - 0.02), Vector3(side * (size.x / 2.0 - 0.018), size.y / 2.0 - 0.018, 0), "#3a2718 r0.8", inside)
	box(Vector3(size.x - 0.03, size.y - 0.03, 0.01), Vector3(0, size.y / 2.0 - 0.018, -size.z / 2.0 + 0.012), "#3a2718 r0.8", inside)
	_fill(String(data[6]), inside, Vector3(size.x - 0.05, size.y, size.z - 0.05))
	inside.hide()
	_trays.append(tray)
	_insides.append(inside)
	_handles.append(handle("Open the drawer", Vector3(size.x, size.y, 0.06), Vector3(0, 0, 0.02), func(_player: Player) -> void: slide(i, _open & (1 << i) == 0), tray))


func capture() -> Variant:
	return _open


func restore(state: Variant) -> void:
	_open = int(state)
	for i: int in drawers.size():
		var out := _open & (1 << i) != 0
		_trays[i].position.z = float(drawers[i][2]) + (_travel(i) if out else 0.0)
		_insides[i].visible = out
		_handles[i].prompt = "Close the drawer" if out else "Open the drawer"


func _travel(i: int) -> float:
	return float(drawers[i][5]) * 0.72


func slide(i: int, out: bool) -> void:
	_open = _open | (1 << i) if out else _open & ~(1 << i)
	_handles[i].prompt = "Close the drawer" if out else "Open the drawer"
	Sounds.play(_trays[i], "hotel_lib_drawer", Vector3.ZERO, -9.0, 1.0 if out else 1.15)
	if out:
		_insides[i].show()
	var tween := create_tween()
	tween.tween_property(_trays[i], ^"position:z", float(drawers[i][2]) + (_travel(i) if out else 0.0), 0.5).set_trans(Tween.TRANS_SINE)
	if not out:
		tween.tween_callback(func() -> void: _insides[i].visible = _open & (1 << i) != 0)
	if out and not _told.has(i):
		_told[i] = true
		Captions.say(self, String(drawers[i][7]), 3.6)
	if out and drawers[i][6] == "moth_live":
		_wake_moth()


# --- What is in them


func _fill(what: String, inside: Node3D, size: Vector3) -> void:
	var y := 0.006
	match what:
		"moths", "moth_live":
			box(Vector3(size.x, 0.006, size.z), Vector3(0, y, 0), "haunted_velvet_black", inside)
			for i: int in 3:
				var at := Vector3((i - 1) * size.x * 0.32, y + 0.012, (i % 2) * 0.05 - 0.02)
				var live := what == "moth_live" and i == 1
				var moth := HauntedStudyMoth.add_to(inside, 0 if live else (i + 1 if what == "moths" else i + 4), at, 0.1)
				moth.rotation.y = (i - 1) * 0.06
				words(["", "pinned 1888", "pinned 1890"][i] if what == "moths" else ["pinned 1891", "", "pinned 1894"][i], 0.009, at + Vector3(0, -0.007, 0.065), Color("d8ccb0"), "hand", inside).rotation.x = -PI / 2.0
				if live:
					moth.flutter(1.6, 0.3)
					_moth = moth
					_moth_home = moth.transform
				else:
					cylinder(0.0009, 0.03, at + Vector3(0, 0.008, 0), "chrome", inside)
		"eyes":
			box(Vector3(size.x, 0.006, size.z), Vector3(0, y, 0), "haunted_velvet_plum", inside)
			for i: int in 15:
				var at := Vector3((i % 5 - 2) * size.x / 5.4, y + 0.014, (floorf(i / 5.0) - 1) * size.z / 3.8)
				var eye := pivot(at, inside)
				ball(0.013, Vector3.ZERO, "#e8e2d4 r0.08", eye)
				ball(0.0075, Vector3(0, 0.0065, 0), ["#4a6a78 r0.05", "#5a4424 r0.05", "#4c6040 r0.05"][i % 3], eye)
				ball(0.0036, Vector3(0, 0.0112, 0), "#050505 r0.05", eye)
				eye.rotation = Vector3(0.5, 0, sin(i * 3.1) * 0.15) if i != 7 else Vector3(-0.6, 0, 0.5)
		"hair":
			box(Vector3(size.x, 0.006, size.z), Vector3(0, y, 0), "haunted_velvet_black", inside)
			for i: int in 6:
				var at := Vector3((i % 3 - 1) * size.x * 0.3, y + 0.006, (floorf(i / 3.0) - 0.5) * size.z * 0.45)
				var rim := lathe([Vector2(0.0, 0), Vector2(0.024, 0), Vector2(0.027, 0.003), Vector2(0.023, 0.006), Vector2(0.021, 0.004), Vector2(0, 0.004)], at, "haunted_brass", inside)
				rim.scale = Vector3(0.8, 1, 1.1)
				var braid: Array[Vector3] = []
				for step: int in 13:
					braid.append(at + Vector3(sin(step * 0.95) * 0.011, 0.006, (step - 6) * 0.0027))
				tube(braid, 0.0022, ["#5a3a1c r0.7", "#241a14 r0.7", "#b9a06a r0.7", "#8a8478 r0.7", "#6a2c18 r0.7", "#d8d2c4 r0.7"][i], inside)
		"keys":
			for i: int in 6:
				var key := pivot(Vector3((i - 2.5) * size.x * 0.16, y + 0.006, sin(i * 2.3) * 0.02), inside)
				key.rotation.y = sin(i * 4.1) * 0.35
				tube([Vector3(0, 0, -0.035), Vector3(0, 0, 0.035)], 0.003, "haunted_iron", key)
				var bow: Array[Vector3] = []
				for step: int in 13:
					bow.append(Vector3(sin(step * TAU / 12.0) * 0.012, 0, -0.046 + cos(step * TAU / 12.0) * 0.012))
				tube(bow, 0.0025, "haunted_iron" if i % 2 else "haunted_brass", key)
				box(Vector3(0.014, 0.003, 0.004 + i % 3 * 0.003), Vector3(0.007, 0, 0.028), "haunted_iron", key)
		"shells":
			for place: Array in [["museum_off_ammonite", -0.3, 0.0, Vector3(-1.2, 0.3, 0)], ["lambis_shell", 0.05, 0.02, Vector3(0, 0.8, 0)], ["museum_small_urchin", 0.33, -0.02, Vector3.ZERO]]:
				var thing := (load("res://art/models/%s/%s.gltf" % [place[0], place[0]]) as PackedScene).instantiate() as Node3D
				thing.position = Vector3(float(place[1]) * size.x, y + (0.045 if place[0] == "museum_off_ammonite" else 0.004), place[2])
				thing.rotation = place[3]
				thing.scale = Vector3.ONE * 0.75
				inside.add_child(thing)
				Blocks.light_from_probes(thing)
		"plates":
			for i: int in 3:
				var at := Vector3((i - 1) * size.x * 0.31, y + 0.004, (i % 2) * 0.02)
				rounded(Vector3(size.x * 0.28, 0.004, 0.075), 0.0015, at, "haunted_silver", inside)
				words(["J. MERROW\n1829 to 1899", "A. MERROW\n1861 to", "P. MERROW\n1889 to 1897"][i], 0.011, at + Vector3(0, 0.003, 0), Color("1a1612"), "serif_bold", inside).rotation.x = -PI / 2.0
		"sweets":
			for i: int in 11:
				var sweet := ball(0.013, Vector3(sin(i * 2.4) * size.x * 0.28, y + 0.01, cos(i * 1.7) * size.z * 0.25), "#1c1612 r0.25" if i % 2 else "#e2d8c0 r0.25", inside)
				sweet.scale = Vector3(1.25, 0.8, 1)
			var note := box(Vector3(0.09, 0.001, 0.05), Vector3(size.x * 0.2, y + 0.005, size.z * 0.2), "#e2d6b4 r0.95", inside)
			note.rotation.y = 0.3
			words("Pip's", 0.0095, note.position + Vector3(0, 0.002, 0), Color("4a2a5a"), "hand", inside).rotation = Vector3(-PI / 2.0, 0.3, 0)
		"cards":
			for i: int in 9:
				box(Vector3(0.085, 0.05, 0.0008), Vector3(-size.x * 0.12, y + 0.03, (i - 4) * 0.012), "#e6dcc4 r0.95", inside).rotation.x = -0.25
			words("BLACK EDGED", 0.012, Vector3(-size.x * 0.12, y + 0.045, 0.054), Color("1a1612"), "serif_bold", inside).rotation.x = -0.25
			box(Vector3(0.05, 0.02, 0.05), Vector3(size.x * 0.28, y + 0.012, 0), "#6a1f2c r0.3", inside) # Sealing wax.
		"pens":
			for i: int in 5:
				var pen := pivot(Vector3((i - 2) * 0.026, y + 0.006, 0), inside)
				pen.rotation.y = sin(i * 3.0) * 0.2
				tube([Vector3(0, 0, -0.06), Vector3(0, 0, 0.045)], 0.0034, ["#1c1612 r0.3", "#5a2030 r0.3", "#a08a5e r0.5"][i % 3], pen)
				tube([Vector3(0, 0, 0.045), Vector3(0, 0, 0.062)], 0.002, "haunted_brass", pen)
		"wax": # Phonograph cylinders, all spoiled.
			for i: int in 5:
				var roll := cylinder(0.026, 0.1, Vector3((i - 2) * 0.062, y + 0.03, 0), "#1c1512 r0.35", inside)
				roll.rotation.x = PI / 2.0
				roll.rotation.z = i * 0.4
		"letters":
			for i: int in 7:
				var letter := box(Vector3(0.13, 0.004, 0.085), Vector3(-0.02, y + 0.004 + i * 0.0045, 0), "#e2d6b8 r0.95" if i % 2 else "#d6c8a6 r0.95", inside)
				letter.rotation.y = sin(i * 2.9) * 0.05
			box(Vector3(0.012, 0.0362, 0.087), Vector3(-0.02, y + 0.018, 0), "#5a1f38 r0.6", inside)
			box(Vector3(0.132, 0.0362, 0.01), Vector3(-0.02, y + 0.018, 0), "#5a1f38 r0.6", inside)


# --- The one that was never pinned


func _wake_moth() -> void:
	if _moth == null or _out:
		return
	_out = true
	await get_tree().create_timer(1.8, false).timeout
	if not is_inside_tree():
		return
	if _wings == null:
		_wings = loop("loop_haunted_study_moth", Vector3.ZERO, -16.0, 7.0, _moth)
	_wings.play()
	_moth.flutter(46.0, 1.1)
	HauntedStudy.tell(self, &"moth")
	fact("haunted_study_moth")
	var from := _moth.global_position
	var around := to_global(Vector3(0, 1.75, 0.95))
	var ring := func(angle: float) -> Vector3:
		return around + Vector3(cos(angle) * 0.55, sin(angle * 2.3) * 0.16 + sin(angle * 7.0) * 0.03, sin(angle) * 0.55)
	var tween := create_tween()
	tween.tween_method(func(part: float) -> void: _fly_to(from.lerp(ring.call(0.0) as Vector3, part)), 0.0, 1.0, 1.6)
	tween.tween_method(func(angle: float) -> void: _fly_to(ring.call(angle) as Vector3), 0.0, TAU * 7.0, 26.0)
	await tween.finished
	if not is_inside_tree():
		return
	var last := _moth.global_position
	var home := _moth.get_parent() as Node3D
	tween = create_tween()
	tween.tween_method(func(part: float) -> void: _fly_to(last.lerp(home.global_transform * _moth_home.origin, part)), 0.0, 1.0, 2.0).set_trans(Tween.TRANS_SINE)
	await tween.finished
	if not is_inside_tree():
		return
	_moth.transform = _moth_home
	_moth.flutter(1.6, 0.3)
	_wings.stop()
	_out = false


func _fly_to(to: Vector3) -> void:
	var way := to - _moth.global_position
	_moth.global_position = to
	if way.length_squared() > 1e-7:
		_moth.global_rotation = Vector3(0.35, atan2(-way.x, -way.z), 0)
