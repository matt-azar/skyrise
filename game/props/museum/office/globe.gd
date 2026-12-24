extends Prop
## A standing globe that spins when pushed.

const RADIUS := 0.26

var _ball: Node3D
var _speed := 0.0
var _rub: AudioStreamPlayer3D


func _ready() -> void:
	var tilt := pivot(Vector3(0, 0.86, 0))
	tilt.rotation_degrees.z = -23.4
	_ball = pivot(Vector3.ZERO, tilt)
	var mesh := SphereMesh.new()
	mesh.radius = RADIUS
	mesh.height = RADIUS * 2.0
	mesh.radial_segments = 48
	mesh.rings = 24
	mesh.material = Blocks.material("museum_off_world")
	part(mesh, Vector3.ZERO, _ball)
	var ring: Array[Vector3] = []
	for i: int in 25:
		var angle := PI * i / 24.0 - PI / 2.0
		ring.append(Vector3(cos(angle), sin(angle), 0) * (RADIUS + 0.03))
	tube(ring, 0.011, "museum_brass", tilt)
	for side: float in [-1.0, 1.0]:
		cylinder(0.01, 0.05, Vector3(0, side * (RADIUS + 0.012), 0), "museum_brass", tilt)
	handle("Spin the globe", Vector3.ONE * RADIUS * 2.2, Vector3(0, 0.86, 0), func(_player: Player) -> void: spin())
	_rub = loop("loop_museum_off_shelves", Vector3(0, 0.86, 0), -26.0, 6.0)
	_rub.pitch_scale = 2.0
	set_process(false)


func spin() -> void:
	_speed = minf(_speed + 5.0, 14.0)
	if not _rub.playing:
		_rub.play()
	set_process(true)


func _process(delta: float) -> void:
	_ball.rotate_object_local(Vector3.UP, _speed * delta)
	_speed *= exp(-0.45 * delta)
	_rub.volume_db = linear_to_db(clampf(_speed / 14.0, 0.01, 1.0)) - 20.0
	if _speed < 0.08:
		_speed = 0.0
		_rub.stop()
		set_process(false)
