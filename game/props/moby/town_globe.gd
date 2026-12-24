class_name MobyTownGlobe
extends Prop
## A globe to spin. It slows, and stops wherever it likes, which is always at sea.

const HIGH := 0.83
const RADIUS := 0.25
## Longitudes with nothing but water in front of a finger near the Line.
const SEAS: Array[Array] = [[-150.0, "The middle of the Pacific. He will be on the Line."], [-25.0, "The Atlantic. Two years out and home."], [75.0, "The Indian Ocean. Round by the Cape and keep going."], [-115.0, "The Off Shore Ground. Nothing there, and plenty of it."]]

var speed := 0.0

var _ball: Node3D
var _spin: AudioStreamPlayer3D
var _pick := -1


func _ready() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = RADIUS
	sphere.height = RADIUS * 2.0
	sphere.radial_segments = 40
	sphere.rings = 20
	var look := StandardMaterial3D.new()
	look.albedo_texture = load("res://art/textures/museum_earth/color.jpg") as Texture2D
	look.albedo_color = Color(0.86, 0.68, 0.44) # Varnish, a hundred winters of it.
	look.roughness = 0.45
	sphere.material = look
	var tilt := pivot(Vector3(0, HIGH, 0))
	tilt.rotation.z = deg_to_rad(23.5)
	_ball = pivot(Vector3.ZERO, tilt)
	part(sphere, Vector3.ZERO, _ball)
	var ring := BowlingAssembly.new()
	var path: Array[Vector3] = []
	for i: int in 33:
		path.append(Vector3(sin(i * TAU / 32.0), cos(i * TAU / 32.0), 0) * (RADIUS + 0.022))
	ring.tube(path, 0.006, "#9a7a3e r0.4 m0.85", 6)
	for side: float in [-1.0, 1.0]:
		ring.cylinder(0.008, 0.05, Vector3(0, side * (RADIUS + 0.01), 0), "#9a7a3e r0.4 m0.85")
	part(ring.build(), Vector3.ZERO, tilt)
	_spin = loop("loop_moby_town_globe", Vector3(0, HIGH, 0), -12.0, 8.0)
	handle("Spin the globe", Vector3(0.52, 0.42, 0.52), Vector3(0, HIGH + 0.08, 0), func(_player: Player) -> void:
		_pick = -1
		speed = randf_range(6.5, 8.5)
		sound("moby_town_nib", Vector3(0, HIGH, 0), -8.0, 0.5)
		if not _spin.playing:
			_spin.play()
		set_process(true))
	set_process(false)
	Blocks.light_from_probes(self)


func _process(delta: float) -> void:
	if _pick < 0:
		speed *= exp(-0.62 * delta)
		_ball.rotate_y(speed * delta)
		_spin.volume_db = lerpf(-34.0, -10.0, clampf(speed / 6.0, 0.0, 1.0))
		if speed < 0.9:
			_pick = randi() % SEAS.size()
		return
	var to := _facing(float(SEAS[_pick][0]))
	var left := fposmod(to - _ball.rotation.y, TAU)
	speed = clampf(left * 0.9, 0.12, 0.9)
	_ball.rotate_y(minf(left, speed * delta))
	_spin.volume_db = -34.0
	if left < 0.01:
		speed = 0.0
		_spin.stop()
		set_process(false)
		Captions.say(self, String(SEAS[_pick][1]))


## The turn that brings a longitude round to +Z. The picture's middle is Greenwich, on -Z.
func _facing(longitude: float) -> float:
	return wrapf(PI - deg_to_rad(longitude), -PI, PI)
