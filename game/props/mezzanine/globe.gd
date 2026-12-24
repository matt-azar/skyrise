extends Prop
## A floor globe that spins and slows to a stop.

const MIDDLE := Vector3(0, 0.78, 0)
const START := -0.62

var _ball: Node3D
var _spin: Tween


func _ready() -> void:
	var axis := pivot(MIDDLE)
	axis.rotation.z = -0.41
	_ball = pivot(Vector3.ZERO, axis)
	var round_mesh := SphereMesh.new()
	round_mesh.radius = 0.235
	round_mesh.height = 0.47
	round_mesh.radial_segments = 40
	round_mesh.rings = 20
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = load("res://art/mezzanine/globe.jpg")
	skin.roughness = 0.4
	round_mesh.material = skin
	part(round_mesh, Vector3.ZERO, _ball)
	_ball.rotation.y = START
	var ring: Array[Vector3] = []
	for i: int in 25:
		ring.append(Vector3(sin(i * PI / 24.0) * 0.255, cos(i * PI / 24.0) * 0.255, 0))
	tube(ring, 0.007, "#a9854a r0.32 m1", axis)
	cylinder(0.012, 0.53, Vector3.ZERO, "#a9854a r0.32 m1", axis)
	handle("Spin the globe", Vector3(0.5, 0.5, 0.5), MIDDLE, func(_player: Player) -> void: push())


func push() -> void:
	if _spin != null:
		_spin.kill()
	sound("mezzanine/globe", MIDDLE, -6.0, randf_range(0.9, 1.1))
	_ball.rotation.y = fposmod(_ball.rotation.y, TAU)
	_spin = create_tween().set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_spin.tween_property(_ball, "rotation:y", _ball.rotation.y + randf_range(2.5, 4.0) * TAU, 5.0)
