extends "res://game/props/mall/video/shop.gd"
## A globe on a floor stand. Spin it and it stops somewhere.

const STOPS: Array[String] = ["Your finger lands in the sea. It usually does.", "Your finger lands on a town with one bakery.", "Your finger lands here. You spin it again.", "Your finger lands on the crease.", "Your finger lands on a mountain. It is bumpy.", "Your finger lands on somebody's house."]

var _ball: Node3D
var _speed := 0.0


func _ready() -> void:
	var tilt := pivot(Vector3(0, 0.98, 0))
	tilt.rotation.z = -0.41
	_ball = pivot(Vector3.ZERO, tilt)
	var mesh := SphereMesh.new()
	mesh.radius = 0.24
	mesh.height = 0.48
	mesh.radial_segments = 40
	mesh.rings = 20
	mesh.material = paper("travel_map", 0.06, 0.35)
	part(mesh, Vector3.ZERO, _ball)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.262
	ring.outer_radius = 0.278
	ring.rings = 40
	ring.ring_segments = 8
	ring.material = Blocks.material("brass")
	part(ring, Vector3.ZERO, tilt).rotation.x = PI / 2.0
	for y: float in [-0.25, 0.25]:
		cylinder(0.008, 0.04, Vector3(0, y, 0), "brass", tilt)
	handle("Spin the globe", Vector3(0.54, 0.54, 0.54), Vector3(0, 0.98, 0), func(_player: Player) -> void:
		_speed = randf_range(9.0, 13.0)
		sound("mall_v_rack", Vector3(0, 1, 0), -12.0, 0.7)
		set_process(true))
	set_process(false)


func _process(delta: float) -> void:
	_ball.rotation.y += _speed * delta
	_speed = move_toward(_speed * exp(-0.35 * delta), 0.0, delta * 1.2)
	if _speed <= 0.01:
		set_process(false)
		if is_near(4.0):
			Captions.say(self, STOPS.pick_random())
