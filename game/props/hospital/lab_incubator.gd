class_name HospitalLabIncubator
extends Prop
## Where Miss Vale's cultures live, at body heat. They have names, and grow into
## things: more so if somebody talks to them, and only while nobody looks.
## The origin is on the ground.

## Name, what she writes about it, its color, and the shapes it goes through.
const CULTURES: Array[Array] = [
	["Harold", "Came off a doorknob. Very polite.", "#e88a3c", [0, 3, 14, 11]],
	["Dolores", "From the piano in the lounge. Has opinions.", "#3a5ad8", [0, 1, 12, 9]],
	["The Twins", "Do not separate them. We tried.", "#e06a8c", [0, 4, 7]],
	["Mr. Pemberton", "Slow, but his edges are excellent.", "#b8a87c", [0, 2, 5]],
	["Baby", "New on Tuesday. Everybody wants to hold it.", "#f4efe2", [0, 15, 10]],
	["No name yet", "Found on the elevator button.", "#a02a3a", [0, 13, 6]],
]
const KIND_WORDS: Array[String] = ["\"Good evening,\" you say.", "You say it is looking well.", "You tell it about the elevator.", "You ask if it is warm enough.", "You hum a little."]
const AGARS: Array[Color] = [Color("d8a858"), Color("e4cc94"), Color("d8a858"), Color("8a3024"), Color("7a2a20"), Color("e4cc94")]
const DISH := 0.074

var stages: Array[int] = [0, 1, 0, 0, 0, 0]
var heard: Array[bool] = [false, false, false, false, false, false]
var chosen := 0

var _station: PropStation
var _door: Node3D
var _dishes: Array[Node3D] = []
var _looks: Array[ShaderMaterial] = []
var _said := 0
var _waiting := false


func _ready() -> void:
	remember()
	_make_dishes()
	_make_door()
	_station = station("Look in on the cultures", "[A] [D]  Look at another      [Space]  Say something kind      [Esc]  Shut the door", Vector3(0.7, 0.72, 0.2), Vector3(0, 1.12, 0.26), Vector3(0, 1.2, 0.86), Vector3(0, 1.1, 0.05))
	_station.field_of_view = 46.0
	_station.began.connect(_open)
	_station.finished.connect(_close)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"left"):
			choose(chosen - 1)
		elif event.is_action_pressed(&"right"):
			choose(chosen + 1)
		elif event.is_action_pressed(&"fire"):
			talk())
	Hospital.listen_to(_door, "loop_hospital_lab_hum", "Six very small voices, all agreeing.")


func capture() -> Dictionary:
	return {"stages": stages, "heard": heard, "seen": true}


## Some time has always gone by between visits.
func restore(state: Dictionary) -> void:
	var saved: Array = state.get("stages", [])
	var talked: Array = state.get("heard", [])
	for i: int in CULTURES.size():
		stages[i] = int(saved[i]) if i < saved.size() else 0
		heard[i] = i < talked.size() and bool(talked[i])
	if bool(state.get("seen", false)):
		grow(heard.duplicate() if heard.has(true) else [false, true, false, false, true, false] as Array[bool])
	_show()


func choose(which: int) -> void:
	chosen = posmod(which, CULTURES.size())
	sound("hospital_lab_glass", _dishes[chosen].position, -22.0, 1.3 + 0.07 * chosen)
	Captions.say(self, "%s. %s" % [CULTURES[chosen][0], CULTURES[chosen][1]], 5.0)
	_present()


func talk() -> void:
	heard[chosen] = true
	Captions.say(self, KIND_WORDS[_said % KIND_WORDS.size()], 3.0)
	_said += 1
	var look := _looks[chosen]
	sound("hospital_lab_please", _dishes[chosen].position, -16.0, 1.1 + 0.08 * chosen)
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(part: float) -> void: look.set_shader_parameter(&"pleased", sin(part * PI)), 0.0, 1.0, 1.4)


## Moves some of them on to the next shape.
func grow(which: Array[bool]) -> void:
	for i: int in CULTURES.size():
		if which[i]:
			stages[i] = (stages[i] + 1) % (CULTURES[i][3] as Array).size()
			heard[i] = false
	_show()


func _open() -> void:
	sound("bowling_glass_door", _door.position, -14.0, 1.3)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_door, "rotation:y", -2.0, 0.5)
	choose(chosen)


func _close() -> void:
	sound("fridge_close", _door.position, -14.0, 1.3)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_door, "rotation:y", 0.0, 0.5)
	for i: int in _dishes.size():
		_dishes[i].position.z = 0.02
	var hospital := Hospital.of(self)
	if hospital == null or _waiting or not heard.has(true):
		return
	_waiting = true
	await get_tree().create_timer(6.0, false).timeout
	hospital.when_unseen(self, Vector3(0, 1.1, 0.25), func() -> void:
		_waiting = false
		if not _station.in_use():
			grow(heard.duplicate() as Array[bool]), 2.5)


func _present() -> void:
	for i: int in _dishes.size():
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_dishes[i], "position:z", 0.1 if i == chosen else 0.02, 0.2)


func _show() -> void:
	for i: int in CULTURES.size():
		var shapes: Array = CULTURES[i][3]
		_looks[i].set_shader_parameter(&"cell", int(shapes[stages[i] % shapes.size()]))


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
		_looks.append(look)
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
	_show()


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
	words("KEEP WARM. SPEAK SOFTLY.", 0.017, Vector3(0.37, 0.365, 0.0185), Color("17307f"), "sign", _door)
