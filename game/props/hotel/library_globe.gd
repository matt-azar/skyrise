extends Prop
## A floor globe. Spin it, and it stops with a finger's width of somewhere on top.

const CENTER := Vector3(0, 0.86, 0)
## Longitude each place ends at, going east from -180.
const PLACES: Array[Array] = [
	[-150.0, "The Pacific Ocean. The varnish is worn here."],
	[-125.0, "The Pacific Ocean. Somebody has marked a small island in pen with the number 23."],
	[-80.0, "North America. There is a pinhole at New York."],
	[-35.0, "South America."],
	[-12.0, "The Atlantic Ocean."],
	[25.0, "Africa. The Nile has been painted over in a brighter blue."],
	[60.0, "Europe. The borders are from about 1920."],
	[110.0, "Asia. A pencil line runs from here to San Francisco."],
	[155.0, "Australia."],
	[181.0, "The International Date Line."],
]

var _axis: Node3D
var _ball: Node3D
var _speed := 0.0


func _ready() -> void:
	remember()
	_axis = pivot(CENTER)
	_axis.rotation.z = -0.41
	var mesh := SphereMesh.new()
	mesh.radius = 0.25
	mesh.height = 0.5
	mesh.radial_segments = 48
	mesh.rings = 24
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = load("res://art/textures/hotel_library/globe.jpg") as Texture2D
	paper.roughness = 0.35
	mesh.material = paper
	_ball = part(mesh, Vector3.ZERO, _axis)
	var ring: Array[Vector3] = []
	for i: int in 25:
		var angle := -PI / 2.0 + PI * i / 24.0
		ring.append(Vector3(cos(angle), sin(angle), 0) * 0.272)
	tube(ring, 0.008, "hotel_gold", _axis)
	for y: float in [-0.262, 0.262]:
		ball(0.016, Vector3(0, y, 0), "hotel_gold", _axis)
	handle("Spin the globe", Vector3(0.52, 0.52, 0.52), CENTER, func(_player: Player) -> void:
		_speed = minf(_speed + randf_range(3.5, 6.0), 14.0)
		sound("hotel_lib_globe", CENTER, -8.0)
		set_process(true))
	set_process(false)


func capture() -> Variant:
	return _ball.rotation.y


func restore(state: Variant) -> void:
	_ball.rotation.y = float(state)


func _process(delta: float) -> void:
	_ball.rotate_y(_speed * delta)
	_speed = move_toward(_speed * exp(-0.55 * delta), 0.0, delta * 0.35)
	if _speed == 0.0:
		set_process(false)
		Captions.say(self, place_at(facing_longitude()))


## The longitude turned toward the nearest eyes.
func facing_longitude() -> float:
	var camera := get_viewport().get_camera_3d()
	var way := _ball.to_local(camera.global_position) if camera != null else Vector3.BACK
	# A sphere mesh starts its texture at +Z and runs toward +X, so its middle is at -Z.
	return rad_to_deg(wrapf(atan2(way.x, way.z), 0.0, TAU)) - 180.0


static func place_at(longitude: float) -> String:
	for place: Array in PLACES:
		if longitude < place[0]:
			return place[1]
	return PLACES[0][1]
