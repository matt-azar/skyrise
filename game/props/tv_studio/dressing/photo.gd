extends Prop
## A picture frame left face down. Stood up, it shows the news desk, lit and empty.

var standing := false

var _frame: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_frame = pivot(Vector3(0, 0.008, 0.06))
	rounded(Vector3(0.24, 0.19, 0.014), 0.005, Vector3(0, 0.095, 0), "#b08a45 r0.3 m1", _frame)
	box(Vector3(0.21, 0.16, 0.002), Vector3(0, 0.095, 0.0075), "#e2d8c2 r0.8", _frame)
	# The picture: a desk under three bands, two lamps, one chair.
	box(Vector3(0.184, 0.134, 0.001), Vector3(0, 0.095, 0.009), "#1a2238 r0.5", _frame)
	for i: int in 3:
		box(Vector3(0.184, 0.007, 0.001), Vector3(0, 0.125 + i * 0.009, 0.0096), ["#2f6f73 r0.5", "#c79a3a r0.5", "#c9652a r0.5"][i], _frame)
	part(Shapes.sphere(Vector3(0.036, 0.036, 0.001), Blocks.material("#d06a28 r0.4"), 16), Vector3(-0.055, 0.13, 0.0102), _frame)
	rounded(Vector3(0.028, 0.04, 0.001), 0.0004, Vector3(0, 0.087, 0.0098), "#3a3c44 r0.6", _frame)
	rounded(Vector3(0.12, 0.032, 0.001), 0.0004, Vector3(0, 0.055, 0.0104), "#8a5a34 r0.6", _frame)
	box(Vector3(0.13, 0.004, 0.001), Vector3(0, 0.072, 0.0108), "#d9cfb8 r0.6", _frame)
	var leg := rounded(Vector3(0.05, 0.15, 0.005), 0.002, Vector3(0, 0.075, -0.035), "#14213d r0.8", _frame)
	leg.rotation.x = 0.35
	TvWeld.all(self)
	_handle = handle("", Vector3(0.26, 0.2, 0.22), Vector3(0, 0.09, 0), func(_player: Player) -> void:
		_stand(not standing)
		sound("tv_star_card", Vector3.ZERO, -10.0, 0.7))
	_stand(false, true)


func capture() -> Variant:
	return standing


func restore(state: Variant) -> void:
	_stand(bool(state), true)


func _stand(now: bool, instant := false) -> void:
	standing = now
	_handle.prompt = "Lay the picture face down" if now else "Stand the picture up"
	var angle := -0.2 if now else PI / 2.0 + 0.02
	if instant:
		_frame.rotation.x = angle
		_frame.position.z = 0.0 if now else -0.09
		return
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_frame, "rotation:x", angle, 0.45)
	tween.tween_property(_frame, "position:z", 0.0 if now else -0.09, 0.45)
