extends Prop
## The shoe-shine chair: sit up in it, or stand before it and shine your own.

## What to use, its strokes, and where it waits.
const STEPS: Array[Array] = [["Brush off the dust", 5, Vector3(0.3, 0.34, 0.42)], ["Work in the polish", 5, Vector3(-0.3, 0.33, 0.42)], ["Brush to a shine", 8, Vector3(0.3, 0.34, 0.42)], ["Snap the cloth", 6, Vector3(-0.3, 0.36, 0.2)]]
const OXFORD := "res://art/models/costume_oxford/costume_oxford.gltf"
const SHOE := Vector3(0, 0.475, 0.56)
const LEATHER: Array[String] = ["#4a3326 r0.85", "#3a261b r0.7", "#241611 r0.6", "#1f120d r0.22", "#1c100b r0.06"]

var shined := false

var _station: PropStation
var _tools: Array[Node3D] = []
var _shoe: Node3D
var _leather: MeshInstance3D
var _step := 0
var _strokes := 0
var _side := 1.0


func _ready() -> void:
	remember()
	_shoe = pivot(SHOE)
	_shoe.rotation.x = 0.18
	var model := (load(OXFORD) as PackedScene).instantiate()
	_leather = part((model.get_child(0) as MeshInstance3D).mesh, Vector3(0, -0.034, 0), _shoe)
	model.free()
	_polish(LEATHER[0])
	var brush := pivot(STEPS[0][2])
	rounded(Vector3(0.055, 0.026, 0.16), 0.01, Vector3(0, 0.028, 0), "#7a4a2a r0.4", brush)
	box(Vector3(0.045, 0.024, 0.145), Vector3(0, 0.006, 0), "#1a1512 r0.95", brush)
	var tin := pivot(STEPS[1][2])
	cylinder(0.034, 0.02, Vector3(0, 0.004, 0), "#c77a55 r0.3 m0.9", tin)
	cylinder(0.03, 0.002, Vector3(0, 0.015, 0), "#1c0f0a r0.3", tin)
	var cloth := pivot(STEPS[3][2])
	rounded(Vector3(0.14, 0.012, 0.09), 0.005, Vector3.ZERO, "#d9694f r0.95", cloth)
	_tools = [brush, tin, brush, cloth]
	_station = station("Shine your shoes", "", Vector3(0.44, 0.4, 0.44), Vector3(0, 0.4, 0.62), Vector3(0, 0.98, 0.98), Vector3(0, 0.42, 0.5))
	_station.began.connect(func() -> void:
		_step = 0
		_strokes = 0
		_polish(LEATHER[0])
		_say())
	_station.finished.connect(func() -> void: _rest())
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_held():
			stroke())
	if shined:
		_polish(LEATHER[4])


func capture() -> Variant:
	return shined


func restore(state: Variant) -> void:
	shined = bool(state)
	_polish(LEATHER[4 if shined else 0])


func stroke() -> void:
	if _step >= STEPS.size():
		return
	var tool := _tools[_step]
	_strokes += 1
	_side = -_side
	sound(["subway_brush", "bowling_paper", "subway_brush", "subway_snap"][_step], SHOE, -8.0, randf_range(0.93, 1.07))
	var way := create_tween().set_trans(Tween.TRANS_SINE)
	way.tween_property(tool, ^"position", SHOE + Vector3(0.035 * _side, 0.075 if _step != 1 else 0.06, 0.03 + 0.06 * _side), 0.13)
	if _strokes >= int(STEPS[_step][1]):
		way.tween_property(tool, ^"position", STEPS[_step][2], 0.25)
		_step += 1
		_strokes = 0
		_polish(LEATHER[_step])
		if _step == STEPS.size():
			shined = true
			fact("jazz_shine")
			Captions.say(self, "Your shoes are clean.")
	_say()


func _polish(leather: String) -> void:
	_leather.set_surface_override_material(0, Blocks.material(leather))


func _rest() -> void:
	for i: int in STEPS.size():
		_tools[i].position = STEPS[i][2]


func _say() -> void:
	_station.say_hint(("[Space]  %s     [Esc]  Step away" % STEPS[_step][0]) if _step < STEPS.size() else "[Esc]  Step away")
