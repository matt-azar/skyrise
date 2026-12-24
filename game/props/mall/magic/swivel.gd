extends Prop
## An office chair that turns with whoever sits in it, and coasts when they go.

const Kit := preload("res://game/props/mall/magic/kit.gd")

@export var color := "#1f8a86 r0.8"

var _top: Node3D
var _seat: Seat
var _spin := 0.0
var _last := 0.0


func _ready() -> void:
	_top = pivot(Vector3(0, 0.42, 0))
	var join := Kit.Join.new()
	join.rounded(Vector3(0.5, 0.09, 0.48), 0.035, Vector3(0, 0.045, 0), color)
	join.rounded(Vector3(0.46, 0.5, 0.08), 0.035, Vector3(0, 0.42, -0.25), color, Vector3(-0.12, 0, 0))
	join.box(Vector3(0.05, 0.3, 0.03), Vector3(0, 0.12, -0.27), "#1d1f24 r0.5")
	for side: float in [-1.0, 1.0]:
		join.rounded(Vector3(0.05, 0.03, 0.26), 0.012, Vector3(side * 0.28, 0.25, 0.0), "#1d1f24 r0.5")
		join.box(Vector3(0.03, 0.22, 0.04), Vector3(side * 0.28, 0.13, -0.02), "#1d1f24 r0.5")
	part(join.done(), Vector3.ZERO, _top).visibility_range_end = 0.0
	_seat = find_children("*", "Seat", true, false)[0] as Seat
	_seat.used.connect(func(_player: Player) -> void:
		_spin = 0.0
		set_process(true))
	set_process(false)


func _process(delta: float) -> void:
	if _seat.sitter != null:
		var now := wrapf(_seat.sitter.yaw + PI - global_rotation.y, -PI, PI)
		_top.rotation.y = lerp_angle(_top.rotation.y, now, 1.0 - exp(-9.0 * delta))
		_spin = lerpf(_spin, wrapf(_top.rotation.y - _last, -PI, PI) / maxf(delta, 0.001), 0.3)
		_last = _top.rotation.y
		if absf(_spin) > 5.0 and randf() < delta * 3.0:
			sound("creak", Vector3(0, 0.4, 0), -20.0, 1.9)
		return
	_top.rotation.y += _spin * delta
	_spin = move_toward(_spin, 0.0, delta * 1.6)
	if _spin == 0.0:
		set_process(false)
