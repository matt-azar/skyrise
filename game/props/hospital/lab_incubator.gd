class_name HospitalLabIncubator
extends Prop
## The incubator, at body heat, with six cultures to read. The origin is on the ground.

## The label, the reading, the color, and which picture of the sheet it is.
const CULTURES: Array[Array] = [
	["Nose swab", "Staphylococcus aureus. Yellow colonies.", "#e0a83c", 0],
	["Ward sink", "Serratia marcescens. Red colonies, 4 mm.", "#c02c34", 1],
	["Open dish", "Penicillium, a mold from the air.", "#4f8f86", 2],
	["Garden soil", "Bacillus mycoides. Branching growth.", "#f0eadc", 3],
	["Throat, bed 3", "Streptococcus. Small gray colonies.", "#d8cfc4", 4],
	["Penicillin test", "Clear zone, 22 mm. Sensitive to penicillin.", "#e6d9a8", 5],
]
const AGARS: Array[Color] = [Color("d8a858"), Color("e4cc94"), Color("d8a858"), Color("b88a48"), Color("7a2a20"), Color("c89a50")]
const DISH := 0.074

var read: Array[bool] = [false, false, false, false, false, false]
var chosen := 0

var _station: PropStation
var _door: Node3D
var _dishes: Array[Node3D] = []


func _ready() -> void:
	remember()
	HospitalLab.hide_far.call_deferred(self)
	_make_dishes()
	_make_door()
	_station = station("Read the cultures", "[A] [D]  Choose a dish      [Space]  Read it      [Esc]  Shut the door", Vector3(0.7, 0.72, 0.2), Vector3(0, 1.12, 0.26), Vector3(0, 1.2, 0.86), Vector3(0, 1.1, 0.05))
	_station.field_of_view = 46.0
	_station.began.connect(_open)
	_station.finished.connect(_close)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"left"):
			choose(chosen - 1)
		elif event.is_action_pressed(&"right"):
			choose(chosen + 1)
		elif event.is_action_pressed(&"fire"):
			examine())


func capture() -> Dictionary:
	return {"read": read}


func restore(state: Dictionary) -> void:
	var saved: Array = state.get("read", [])
	for i: int in read.size():
		read[i] = i < saved.size() and bool(saved[i])


func choose(which: int) -> void:
	chosen = posmod(which, CULTURES.size())
	sound("hospital_lab_glass", _dishes[chosen].position, -22.0, 1.3 + 0.07 * chosen)
	_present()


func examine() -> void:
	Captions.say(self, String(CULTURES[chosen][1]), 4.0)
	var was_done := not read.has(false)
	read[chosen] = true
	var hospital := Hospital.of(self)
	if hospital != null and not was_done and not read.has(false):
		hospital.remark("Read six cultures in the incubator.")


func _open() -> void:
	sound("bowling_glass_door", _door.position, -14.0, 1.3)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_door, "rotation:y", -2.0, 0.5)
	choose(chosen)


func _close() -> void:
	sound("fridge_close", _door.position, -14.0, 1.3)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_door, "rotation:y", 0.0, 0.5)
	for dish: Node3D in _dishes:
		dish.position.z = 0.02


func _present() -> void:
	for i: int in _dishes.size():
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_dishes[i], "position:z", 0.1 if i == chosen else 0.02, 0.2)


func _make_dishes() -> void:
	var sheet := load("res://art/textures/hospital_lab_cultures/shapes.png") as Texture2D
	for i: int in CULTURES.size():
		var at := Vector3((i % 3 - 1) * 0.205, 1.272 - 0.33 * (i / 3), 0.02)
		var dish := pivot(at)
		_dishes.append(dish)
		var tilt := pivot(Vector3.ZERO, dish)
		tilt.rotation.x = -0.2
		var look := HospitalLab.shader("culture")
		look.set_shader_parameter(&"shapes", sheet)
		look.set_shader_parameter(&"color", Color(String(CULTURES[i][2])))
		look.set_shader_parameter(&"agar", AGARS[i])
		look.set_shader_parameter(&"seed", i * 3.7)
		look.set_shader_parameter(&"cell", int(CULTURES[i][3]))
		var face := part(null, Vector3(0, 0, 0.004), tilt)
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * DISH * 2.0
		face.mesh = quad
		face.material_override = look
		part(HospitalLab.joined([
			[Shapes.lathe(PackedVector2Array([Vector2(0, -0.006), Vector2(DISH + 0.002, -0.006), Vector2(DISH + 0.003, 0.012), Vector2(DISH + 0.0005, 0.012), Vector2(DISH, 0.002)]), Blocks.material("#dfe9ec r0.08 a0.55"), 36), HospitalLab.turned(Vector3.ZERO, Vector3(90, 0, 0))],
			[Blocks.rounded_mesh(Vector3(0.09, 0.016, 0.03), 0.004, HospitalLab.STEEL), Vector3(0, -DISH - 0.008, -0.002)],
		]), Vector3.ZERO, tilt)
		box(Vector3(0.15, 0.03, 0.001), Vector3(0, -DISH - 0.034, 0.045), HospitalLab.PAPER, dish)
		words(String(CULTURES[i][0]), 0.023, Vector3(0, -DISH - 0.034, 0.0465), HospitalLab.BLUE_INK, "hand", dish)


func _make_door() -> void:
	_door = pivot(Vector3(-0.37, 1.12, 0.29))
	var parts: Array[Array] = [
		[Blocks.rounded_mesh(Vector3(0.07, 0.8, 0.035), 0.01, HospitalLab.ENAMEL), Vector3(0.035, 0, 0)],
		[Blocks.rounded_mesh(Vector3(0.07, 0.8, 0.035), 0.01, HospitalLab.ENAMEL), Vector3(0.705, 0, 0)],
		[Blocks.rounded_mesh(Vector3(0.62, 0.07, 0.034), 0.01, HospitalLab.ENAMEL), Vector3(0.37, 0.365, 0)],
		[Blocks.rounded_mesh(Vector3(0.62, 0.07, 0.034), 0.01, HospitalLab.ENAMEL), Vector3(0.37, -0.365, 0)],
		[Blocks.box_mesh(Vector3(0.62, 0.68, 0.005), "glass"), Vector3(0.37, 0, 0)],
		[Blocks.rounded_mesh(Vector3(0.016, 0.16, 0.02), 0.006, HospitalLab.STEEL), Vector3(0.705, 0, 0.034)],
	]
	for y: float in [-0.28, 0.28]:
		parts.append([Blocks.cylinder_mesh(Vector3(0.018, 0.07, 0.018), HospitalLab.STEEL), Vector3(0, y, 0.014)])
	part(HospitalLab.joined(parts), Vector3.ZERO, _door)
	words("98.6", 0.022, Vector3(0, 1.612, 0.3035), Color("ece9de"), "sign")
	words("KEEP CLOSED", 0.017, Vector3(0.37, 0.365, 0.0185), Color("17307f"), "sign", _door)
