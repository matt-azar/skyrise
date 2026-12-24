extends Prop
## A prop telephone. It is not connected to anything.

var _receiver: Node3D
var _rest: Transform3D
var _handle: Interactable
var _is_up := false


func _ready() -> void:
	const SHELL := "#c9652a r0.3"
	AtticKit.cut(self, [Vector2(-0.1, 0), Vector2(0.1, 0), Vector2(0.095, 0.03), Vector2(0.02, 0.095), Vector2(-0.05, 0.1), Vector2(-0.09, 0.05)], 0.19, Vector3.ZERO, SHELL, Vector3(0, -PI / 2.0, 0))
	for side: float in [-1.0, 1.0]:
		AtticKit.rounded(self, Vector3(0.02, 0.05, 0.03), 0.006, Vector3(side * 0.05, 0.11, -0.03), SHELL)
	AtticKit.fuse(self)
	var dial := pivot(Vector3(0, 0.066, 0.052))
	dial.rotation.x = -0.86
	AtticKit.lathe(dial, [Vector2(0.056, 0), Vector2(0.056, 0.006), Vector2(0, 0.008)], Vector3.ZERO, "#e2d8c2 r0.3")
	for i: int in 10:
		var angle := 0.6 + i * 0.5
		AtticKit.lathe(dial, [Vector2(0.008, 0), Vector2(0.008, 0.002), Vector2(0, 0.0021)], Vector3(cos(angle) * 0.04, 0.0072, sin(angle) * 0.04), "#14213d r0.5", Vector3.ZERO, 10)
	AtticKit.fuse(dial)
	_receiver = pivot(Vector3(0, 0.142, -0.03))
	AtticKit.tube(_receiver, [Vector3(-0.09, 0, 0), Vector3(-0.05, 0.02, 0), Vector3(0.05, 0.02, 0), Vector3(0.09, 0, 0)], 0.013, SHELL)
	for side: float in [-1.0, 1.0]:
		AtticKit.lathe(_receiver, [Vector2(0, -0.026), Vector2(0.028, -0.024), Vector2(0.03, -0.006), Vector2(0.014, 0.01), Vector2(0, 0.012)], Vector3(side * 0.095, 0, 0), SHELL, Vector3.ZERO, 16)
	AtticKit.fuse(_receiver)
	_rest = _receiver.transform
	_handle = handle("Pick up the phone", Vector3(0.28, 0.22, 0.26), Vector3(0, 0.1, 0), func(_by: Player) -> void:
		if _is_up:
			_hang_up()
		else:
			_lift())
	handle("Read the tag", Vector3(0.1, 0.06, 0.06), Vector3(0.14, 0.03, 0.08), func(_by: Player) -> void:
		Captions.say(self, "PROP. NOT CONNECTED."))
	box(Vector3(0.07, 0.002, 0.035), Vector3(0.14, 0.003, 0.08), "#e8dcae r0.9")


func _lift() -> void:
	_is_up = true
	_handle.prompt = "Hang up"
	sound("tv_attic_phone_up", Vector3.UP * 0.1, -4.0)
	create_tween().tween_property(_receiver, "transform", Transform3D(Basis.from_euler(Vector3(0.5, 0.35, 0.9)), Vector3(0.06, 0.32, 0.1)), 0.3).set_trans(Tween.TRANS_SINE)


func _hang_up() -> void:
	_is_up = false
	_handle.prompt = "Pick up the phone"
	sound("tv_attic_phone_up", Vector3.UP * 0.1, -5.0, 0.85)
	create_tween().tween_property(_receiver, "transform", _rest, 0.25).set_trans(Tween.TRANS_SINE)
