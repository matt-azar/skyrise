class_name LabLifeDesk
extends LabLife
## Dr. Okafor's desk: a lamp, a dictating machine, three drawers and a snow globe.
## The desk itself is in the prop's data. The sitter faces -Z.

const LAMP := Vector3(-0.56, 0.76, -0.16)
const MACHINE := Vector3(0.45, 0.76, -0.12)
const LETTERS := 4
const DRAWERS: Array[Array] = [
	["Pencils, all sharpened, all yellow. Something has been patting them.", 0.62],
	["Forty postcards in a rubber band. The Catskills one is worn at the corners.", 0.43],
	["A knitted hood with two long holes in the top. Unfinished. There is time.", 0.22],
]

var is_lit := true

var _shade: MeshInstance3D
var _bulb: MeshInstance3D
var _lamp_handle: Interactable
var _voice: Voice
var _drum: Node3D
var _next := 0
var _open: Array[bool] = [false, false, false]
var _drawers: Array[Node3D] = []


func _ready() -> void:
	remember()
	# The lamp
	lathe([Vector2(0, 0), Vector2(0.085, 0), Vector2(0.088, 0.008), Vector2(0.075, 0.02), Vector2(0.02, 0.026), Vector2(0, 0.027)], LAMP, "#5d6a4c r0.35 m0.2")
	tube([LAMP + Vector3(0, 0.02, 0), LAMP + Vector3(-0.01, 0.2, -0.01), LAMP + Vector3(0.02, 0.33, 0.02), LAMP + Vector3(0.08, 0.37, 0.06)], 0.007, "#b9bcbd r0.3 m0.9")
	var head := pivot(LAMP + Vector3(0.1, 0.36, 0.08))
	head.rotation = Vector3(0.35, 0, -0.35)
	_shade = lathe([Vector2(0.09, -0.06), Vector2(0.088, -0.05), Vector2(0.062, 0.02), Vector2(0.03, 0.045), Vector2(0, 0.048)], Vector3.ZERO, "#5d6a4c r0.35 m0.2", head)
	_bulb = ball(0.03, Vector3(0, -0.02, 0), "#ffdca0 g3", head)
	_lamp_handle = handle("", Vector3(0.28, 0.46, 0.26), LAMP + Vector3(0.05, 0.22, 0.03), func(_player: Player) -> void:
		noise("click", LAMP, -10.0, 1.2)
		_light(not is_lit))
	# The dictating machine, with a blue belt on its drum
	rounded(Vector3(0.26, 0.075, 0.2), 0.012, MACHINE + Vector3(0, 0.0375, 0), "#8d8b80 r0.45")
	rounded(Vector3(0.24, 0.006, 0.18), 0.003, MACHINE + Vector3(0, 0.077, 0), "#26282a r0.6")
	_drum = pivot(MACHINE + Vector3(-0.03, 0.088, -0.03))
	var roll := cylinder(0.026, 0.13, Vector3.ZERO, "#31567a r0.25", _drum)
	roll.rotation.z = PI / 2.0
	for i: int in 3:
		var stripe := box(Vector3(0.13, 0.002, 0.004), Vector3(0, 0.026, 0).rotated(Vector3.RIGHT, TAU * i / 3.0), "#23405c r0.4", _drum)
		stripe.rotation.x = TAU * i / 3.0
	for i: int in 4:
		rounded(Vector3(0.022, 0.012, 0.03), 0.003, MACHINE + Vector3(-0.07 + i * 0.03, 0.084, 0.06), "#e4dfcd r0.4" if i > 0 else "#b8452f r0.4")
	for i: int in 9:
		box(Vector3(0.002, 0.003, 0.04), MACHINE + Vector3(0.07 + i * 0.005, 0.081, 0.055), "#8d8b80 r0.45")
	_voice = Voice.add_to(self, MACHINE + Vector3(0, 0.1, 0), -2.0)
	_voice.said.connect(func(_id: String) -> void: set_process(false))
	handle("Play the dictating machine", Vector3(0.3, 0.16, 0.26), MACHINE + Vector3(0, 0.07, 0), func(_player: Player) -> void:
		sound("lab_life_tape", MACHINE, -9.0, 1.3)
		if _voice.is_speaking():
			_voice.quiet()
			set_process(false)
			return
		_voice.speak("lab_life/letter_%d" % (_next + 1))
		_next = (_next + 1) % LETTERS
		set_process(true)).name = "Machine"
	for i: int in DRAWERS.size():
		var drawer := pivot(Vector3(0.52, DRAWERS[i][1], 0.31))
		rounded(Vector3(0.38, 0.15 if i < 2 else 0.24, 0.02), 0.004, Vector3.ZERO, "#e4dfcd r0.45", drawer)
		tube([Vector3(-0.05, 0.01, 0.008), Vector3(-0.045, 0.01, 0.032), Vector3(0.045, 0.01, 0.032), Vector3(0.05, 0.01, 0.008)], 0.005, "#b9bcbd r0.35 m0.85", drawer)
		box(Vector3(0.35, 0.006, 0.36), Vector3(0, -0.055, -0.19), "#c9bd9e r0.8", drawer)
		_fill(i, drawer)
		_drawers.append(drawer)
		handle("Open the drawer", Vector3(0.38, 0.14, 0.05), Vector3(0, 0, 0.015), func(_player: Player) -> void: _slide(i, not _open[i]), drawer).name = "Handle"
	_light(true)
	set_process(false)


func _fill(i: int, drawer: Node3D) -> void:
	match i:
		0:
			for k: int in 9:
				var pencil := tube([Vector3(-0.08, 0, 0), Vector3(0.08, 0, 0)], 0.0038, "#e0b43a r0.5", drawer)
				pencil.position = Vector3(0.004 * (k % 3), -0.047 + 0.004 * (k % 2), -0.06 - k * 0.011)
		1:
			for k: int in 6:
				box(Vector3(0.14, 0.004, 0.09), Vector3(0.002 * (k % 3), -0.048 + k * 0.004, -0.13), "#e6dfc9 r0.8" if k < 5 else "#7f94a4 r0.7", drawer)
			box(Vector3(0.008, 0.028, 0.093), Vector3(-0.03, -0.037, -0.13), "#a85f3a r0.8", drawer)
		2:
			part(Shapes.sphere(Vector3(0.2, 0.09, 0.2), Blocks.material("#8a7fa0 r1.0")), Vector3(0, -0.02, -0.15), drawer)
			for side: float in [-1.0, 1.0]:
				cylinder(0.018, 0.012, Vector3(side * 0.045, 0.02, -0.16), "#3d3650 r1.0", drawer)


func capture() -> Variant:
	return {"lit": is_lit, "open": _open, "next": _next}


func restore(state: Variant) -> void:
	_light(bool((state as Dictionary).get("lit", true)))
	_next = int((state as Dictionary).get("next", 0)) % LETTERS
	var saved: Array = (state as Dictionary).get("open", [])
	for i: int in mini(saved.size(), 3):
		if bool(saved[i]):
			_slide(i, true, true)


func _light(now: bool) -> void:
	is_lit = now
	_bulb.set_surface_override_material(0, Blocks.material("#ffdca0 g3" if now else "#efe8d4 r0.4"))
	_lamp_handle.prompt = "Turn off the lamp" if now else "Turn on the lamp"


func _slide(i: int, now: bool, instant := false) -> void:
	_open[i] = now
	(_drawers[i].get_node(^"Handle") as Interactable).prompt = "Close the drawer" if now else "Open the drawer"
	if instant:
		_drawers[i].position.z = 0.57 if now else 0.31
		return
	noise("lab_life_drawer_out" if now else "lab_life_drawer_in", _drawers[i].position, -10.0, 1.1)
	create_tween().tween_property(_drawers[i], ^"position:z", 0.57 if now else 0.31, 0.4).set_trans(Tween.TRANS_SINE)
	if now:
		say(DRAWERS[i][0], 5.0)


func _process(delta: float) -> void:
	_drum.rotate_x(delta * 5.0)
	if away() > 12.0:
		_voice.quiet()
		set_process(false)
