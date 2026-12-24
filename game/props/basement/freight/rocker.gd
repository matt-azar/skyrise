extends Prop
## A rocking horse. Sit on it or push it, and it rocks for a while.

var _body: Node3D
var _swing := 0.0
var _speed := 0.0
var _seat: Seat


func _ready() -> void:
	_body = pivot(Vector3.ZERO)
	var m := FreightMesh.new()
	var coat := "#8f8a80"
	m.look(0.0, 0.5).ball(Vector3(0.3, 0.32, 0.78), Vector3(0, 0.42, 0), coat, Vector3.ZERO, 14)
	m.prism([[0.0, 0.0], [0.2, -0.06], [0.24, 0.12], [0.34, 0.34], [0.46, 0.3], [0.5, 0.38], [0.36, 0.5], [0.3, 0.56], [0.18, 0.5], [0.04, 0.24]], 0.15, Vector3(0, 0.58, -0.18), coat, Vector3(0, 90, 0))
	m.look(0.0, 0.9).prism([[0.02, 0.2], [0.16, 0.5], [0.28, 0.6], [0.2, 0.62], [0.08, 0.54], [-0.06, 0.24]], 0.06, Vector3(0, 0.58, -0.18), "#2a2320", Vector3(0, 90, 0))
	m.tube([Vector3(0, 0.66, 0.36), Vector3(0, 0.62, 0.5), Vector3(0, 0.42, 0.54)], 0.04, "#2a2320", 6)
	m.look(0.0, 0.4).box(Vector3(0.32, 0.05, 0.26), Vector3(0, 0.71, 0.06), "#7a2a2a")
	for x: float in [-0.13, 0.13]:
		for z: float in [-0.27, 0.27]:
			m.look(0.0, 0.5).tube([Vector3(x, 0.55, z), Vector3(x * 1.4, 0.1, z * 1.5)], 0.035, coat, 6)
		var bow: Array[Vector3] = []
		for i: int in 9:
			var angle := lerpf(-0.62, 0.62, i / 8.0)
			bow.append(Vector3(x * 1.45, 0.04 + 1.15 * (1.0 - cos(angle)), sin(angle) * 1.15))
		m.look(0.0, 0.5).tube(bow, 0.028, "#8f2f22", 6)
		m.look(0.0, 0.1).ball(Vector3.ONE * 0.03, Vector3(x * 0.55, 1.0, -0.47), "#0f0e0e", Vector3.ZERO, 6)
	part(m.mesh(), Vector3.ZERO, _body)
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
