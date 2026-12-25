extends Prop
## A globe of the Moon that can be given a push. The far side was filled in from
## orbit, and somebody has put a pin in the very edge of the near one.

const MIDDLE := Vector3(0, 0.24, 0)
const RADIUS := 0.15

var _ball: Node3D
var _speed := 0.0


func _ready() -> void:
	_ball = pivot(MIDDLE)
	var sphere := SphereMesh.new()
	sphere.radius = RADIUS
	sphere.height = RADIUS * 2.0
	sphere.radial_segments = 40
	sphere.rings = 20
	var look := StandardMaterial3D.new()
	look.albedo_texture = load("res://art/textures/museum_moon/color.jpg")
	look.roughness = 0.6
	sphere.material = look
	part(sphere, Vector3.ZERO, _ball)
	var pin := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(88.0)) * RADIUS
	ball(0.006, pin * 1.05, "#d2571e r0.4", _ball)
	var arc: Array[Vector3] = []
	for i: int in 15:
		var turn := PI * i / 14.0
		arc.append(MIDDLE + Vector3(sin(turn) * 0.168, cos(turn) * 0.168, 0))
	tube(arc, 0.005, "#b4b9bb r0.38 m0.75")
	handle("Spin the Moon", Vector3(0.36, 0.4, 0.36), MIDDLE, func(_who: Player) -> void:
		_speed = minf(_speed + 3.0, 9.0)
		sound("moon_control_detent", MIDDLE, -12.0)
		set_process(true))
	set_process(false)


func _process(delta: float) -> void:
	_ball.rotation.y += _speed * delta
	_speed *= exp(-0.5 * delta)
	if _speed < 0.02:
		set_process(false)
