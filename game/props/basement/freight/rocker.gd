extends Prop
## A rocking horse. Sit on it or push it, and it rocks for a while.

const MODEL := "res://art/models/basement_rocking_horse/basement_rocking_horse.gltf"

var _body: Node3D
var _swing := 0.0
var _speed := 0.0
var _seat: Seat


func _ready() -> void:
	_body = pivot(Vector3.ZERO)
	_body.add_child((load(MODEL) as PackedScene).instantiate())
	Blocks.add_shape(self, "Solid", Vector3(0.4, 0.8, 1.1), Vector3(0, 0.4, 0))
	handle("Push the horse", Vector3(0.3, 0.55, 0.5), Vector3(0, 0.95, -0.5), func(_player: Player) -> void: _speed += 1.3)
	_seat = Seat.new()
	_seat.position = Vector3(0, 0.72, 0.08)
	_seat.rotation.y = PI
	_seat.size = Vector3(0.44, 1.0, 0.8)
	_seat.used.connect(func(_player: Player) -> void: _speed += 1.6)
	_body.add_child(_seat)


func _process(delta: float) -> void:
	if absf(_speed) < 0.004 and absf(_swing) < 0.004:
		return
	delta = minf(delta, 0.05)
	var before := _swing
	_speed -= _swing * 22.0 * delta
	_speed *= exp(-0.32 * delta)
	_swing += _speed * delta
	if signf(before) != signf(_swing) and absf(_speed) > 0.2:
		sound("freight_creak", Vector3.ZERO, linear_to_db(clampf(absf(_speed), 0.05, 1.0)) - 8.0, 1.0 + 0.08 * signf(_speed))
	_body.rotation.x = _swing * 0.3
	_body.position.z = -_swing * 0.12
