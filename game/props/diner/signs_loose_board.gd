extends Prop
## A board in the fence that hangs by one nail. Behind it is a hole in the painted sky,
## with a real window in it, and tonight's real city.

const SAID: Array[String] = ["Cold air, and a great many lights. None of them are painted.", "Somebody out there is up late too."]

var is_open := false

var _board: Node3D
var _handle: Interactable
var _looked := 0


func _ready() -> void:
	remember()
	_board = pivot(Vector3(0, 1.72, 0.02))
	rounded(Vector3(0.4, 1.66, 0.026), 0.004, Vector3(0, -0.8, 0), "#6e5a44 r0.9", _board)
	for y: float in [-0.3, -0.62, -1.2]: # Gaps in the paint
		box(Vector3(0.36, 0.09, 0.0275), Vector3(0.01, y, 0), "#80a39c r0.85", _board)
	ball(0.012, Vector3(0, 0, 0.018), "#59605f r0.5 m0.6", _board)
	_handle = handle("", Vector3(0.4, 1.6, 0.05), Vector3(0, -0.8, 0.01), func(_player: Player) -> void: _swing(not is_open), _board)
	_swing(false, true)


func _swing(now: bool, at_once := false) -> void:
	is_open = now
	_handle.prompt = "Let the board hang" if now else "Push the loose board aside"
	var angle := 0.62 if now else 0.035
	if at_once:
		_board.rotation.z = angle
		return
	sound("diner_signs_board", Vector3(0, 1.2, 0.05), -8.0)
	create_tween().tween_property(_board, "rotation:z", angle, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if now:
		Captions.say(self, SAID[mini(_looked, SAID.size() - 1)])
		_looked += 1


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)
