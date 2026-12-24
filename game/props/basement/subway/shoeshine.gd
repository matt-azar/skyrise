extends Prop
## The shoeshine stand: a chair to sit in, and a box to shine shoes from.

const STEPS: Array[String] = ["Brush", "Polish", "Brush again", "Cloth"]
const STROKES := 6

var _station: PropStation
var _brush: Node3D
var _shoe: MeshInstance3D
var _strokes := 0
var _side := 1.0


func _ready() -> void:
	_shoe = rounded(Vector3(0.1, 0.09, 0.27), 0.04, Vector3(0, 0.47, 0.62), "#2a201c r0.7")
	_brush = pivot(Vector3(0.1, 0.56, 0.62))
	rounded(Vector3(0.06, 0.03, 0.16), 0.01, Vector3(0, 0.02, 0), "subway_varnish", _brush)
	box(Vector3(0.05, 0.02, 0.15), Vector3(0, 0, 0), "#1a1512 r0.95", _brush)
	words("SHINE", 0.16, Vector3(0, 2.2, -0.34), Color("d9b45e"), "serif_bold")
	_station = station("Shine your shoes", "", Vector3(0.5, 0.5, 0.5), Vector3(0, 0.35, 0.75), Vector3(0, 1.15, 1.2), Vector3(0, 0.45, 0.55))
	_station.began.connect(func() -> void:
		_strokes = 0
		_say())
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_held():
			_stroke())


func _say() -> void:
	@warning_ignore("integer_division")
	var step := _strokes / STROKES
	_station.say_hint("%s     [Esc]  Leave" % ("[Space]  " + STEPS[step] if step < STEPS.size() else "They shine."))


func _stroke() -> void:
	@warning_ignore("integer_division")
	var step := _strokes / STROKES
	if step >= STEPS.size():
		return
	_strokes += 1
	_side = -_side
	sound("subway_snap" if step == 3 else "subway_brush", Vector3(0, 0.5, 0.6), -6.0, randf_range(0.93, 1.07))
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_brush, ^"position", Vector3(0.05 * _side, 0.56 - 0.01 * absf(_side), 0.62 + 0.08 * _side), 0.16)
	_shoe.material_override = Blocks.material(["#2a201c r0.7", "#2a201c r0.55", "#241a17 r0.35", "#1e1512 r0.2", "#1a100e r0.07"][clampi(roundi(float(_strokes) / STROKES), 0, 4)])
	if _strokes == STROKES * STEPS.size():
		Captions.say(self, "You can see the lamps in them, and the vault, and the bench behind you.")
		fact("subway_shoeshine")
	_say()
