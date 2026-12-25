extends CasinoVowsProp
## The suite's curtains, the only ones in the casino, on a motor.

const HALF := 7.72
const HIGH := 3.44
const OPEN := 0.115 ## How much of its width a gathered curtain keeps.

var drawn := false

var _halves: Array[Node3D] = []
var _handle: Interactable
var _motor: AudioStreamPlayer3D
var _tween: Tween


func _ready() -> void:
	remember()
	join_remote(&"curtains")
	for side: float in [-1.0, 1.0]:
		var half := pivot(Vector3(side * HALF, HIGH + 0.05, 0))
		half.rotation.y = 0.0 if side < 0.0 else PI
		part(pleated(HALF + 0.03, HIGH, 44, 0.05, cloth("#c8452f r0.7")), Vector3.ZERO, half)
		_halves.append(half)
	_motor = loop("loop_tv_servo", Vector3(0, HIGH, 0), -14.0, 12.0)
	_handle = handle("", Vector3(0.9, 2.2, 0.2), Vector3(-7.2, 1.3, 0.1), func(_player: Player) -> void: draw_to(not drawn))
	draw_to(false, true)


func capture() -> Variant:
	return drawn


func restore(state: Variant) -> void:
	draw_to(bool(state), true)


func work() -> void:
	draw_to(not drawn)


func is_working() -> bool:
	return not drawn


func draw_to(now: bool, instant := false) -> void:
	drawn = now
	_handle.prompt = "Open the curtains" if now else "Close the curtains"
	tell_panel()
	if _tween != null:
		_tween.kill()
	if instant:
		for half: Node3D in _halves:
			half.scale.x = 1.0 if now else OPEN
		return
	sound("curtain", Vector3(0, HIGH, 0), -8.0)
	_motor.play()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for half: Node3D in _halves:
		_tween.tween_property(half, "scale:x", 1.0 if now else OPEN, 3.2)
	_tween.chain().tween_callback(_motor.stop)
