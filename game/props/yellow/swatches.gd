extends YellowProp
## The leasing agent's book of wallpapers. There are thirteen, and they are all this one, a
## little. The one left on top is the one on the walls, though nobody saw it go up.

const SAMPLES: Array[Array] = [
	["Harvest", Color(1.0, 1.0, 1.0)], ["Honey", Color(1.03, 0.97, 0.86)], ["Manila", Color(1.0, 1.02, 1.10)],
	["Morning", Color(1.05, 1.05, 1.0)], ["Late morning", Color(1.04, 1.02, 0.92)], ["Afternoon", Color(1.05, 0.98, 0.84)],
	["Butter", Color(1.06, 1.04, 1.02)], ["Old butter", Color(0.95, 0.98, 0.90)], ["Straw", Color(1.0, 1.0, 0.88)],
	["Not quite cream", Color(1.05, 1.06, 1.22)], ["Lemon, resting", Color(1.0, 1.06, 0.84)], ["Waiting room", Color(0.96, 1.02, 0.98)],
	["Harvest", Color(1.0, 1.0, 1.0)],
]
const SLOWLY := 45.0 # Seconds for the walls to follow.

var page := 0

var _sheet: MeshInstance3D
var _name: Label3D
var _number: Label3D
var _ink: ShaderMaterial
var _tint := Color.WHITE
var _turning: Tween


func _ready() -> void:
	box(Vector3(0.36, 0.022, 0.27), Vector3(0, 0.011, 0), "#5b4630 r0.8")
	for i: int in 5:
		box(Vector3(0.345, 0.0025, 0.255 - i * 0.002), Vector3(0.002 * (i % 2), 0.024 + i * 0.003, 0.002), "#cdb768 r0.9" if i % 2 == 0 else "#bda655 r0.9")
	_sheet = part(Blocks.box_mesh(Vector3(0.34, 0.002, 0.25), "yellow_paper"), Vector3(0, 0.04, 0))
	_sheet.set_meta(&"yellow_own", true)
	_ink = YellowLook.paint(Color.WHITE, 0.03, 0.0)
	_ink.set_shader_parameter(&"face", _print())
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.34, 0.25)
	quad.material = _ink
	_sheet.mesh = quad
	rounded(Vector3(0.15, 0.002, 0.05), 0.001, Vector3(0.075, 0.0415, 0.085), "#efe8cf r0.9")
	_name = label("", 0.015, Vector3(0.075, 0.0432, 0.079))
	_number = label("", 0.010, Vector3(0.075, 0.0432, 0.098), Color("7a6a48"))
	for flat: Label3D in [_name, _number]:
		flat.rotation.x = -PI / 2.0
	var here := station("Look through the wallpapers", "[A] [D]  Turn      [Esc]  Step away", Vector3(0.38, 0.09, 0.3), Vector3(0, 0.03, 0),
			Vector3(0, 0.42, 0.20), Vector3(0, 0.04, 0.0))
	here.pressed.connect(_on_pressed)
	_show()
	FloorManager.when_complete(_recall)
	var whole := yellow()
	if whole != null:
		whole.news.connect(func(what: StringName) -> void:
			if what == &"restored":
				_recall())


## The print as a picture in color, for a small sample.
static func _print() -> Texture2D:
	return preload("res://art/textures/yellow/sample.webp")


func _recall() -> void:
	page = int(yellow().memory.get("sample", 0))
	_tint = SAMPLES[page][1]
	_apply()
	_show()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		turn(1)
	elif event.is_action_pressed(&"left"):
		turn(-1)


func turn(by: int) -> void:
	page = posmod(page + by, SAMPLES.size())
	yellow().memory["sample"] = page
	sound("page", Vector3(0, 0.05, 0), -9.0, randf_range(0.8, 0.9))
	if _turning != null:
		_turning.kill()
	_turning = create_tween().set_trans(Tween.TRANS_SINE)
	_turning.tween_property(_sheet, "position", Vector3(-0.1 * by, 0.09, 0), 0.12)
	_turning.tween_callback(_show)
	_turning.tween_property(_sheet, "position", Vector3(0, 0.04, 0), 0.14)


func _show() -> void:
	_name.text = SAMPLES[page][0]
	_number.text = "No. %d of 13" % (page + 1)
	_ink.set_shader_parameter(&"color", SAMPLES[page][1])


func _process(delta: float) -> void:
	var goal: Color = SAMPLES[page][1]
	if _tint != goal:
		for i: int in 3:
			_tint[i] = move_toward(_tint[i], goal[i], delta * 0.22 / SLOWLY)
		_apply()


func _apply() -> void:
	(Blocks.material("yellow_wall") as ShaderMaterial).set_shader_parameter(&"tint", Vector3(_tint.r, _tint.g, _tint.b))
