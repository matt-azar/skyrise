extends HospitalConsultingProp
## A globe to spin. It slows down and stops where it likes.

const PLACES: Array[String] = ["The Pacific. It usually is.", "The Pacific again. There is a lot of it.", "Bergen. Raining.", "Somewhere with excellent soup.", "Here. It has never stopped here before."]

var _ball: Node3D
var _speed := 0.0
var _spins := 0


func _ready() -> void:
	var tilt := pivot(Vector3(0, 0.3, 0))
	tilt.rotation.z = -0.4
	_ball = pivot(Vector3.ZERO, tilt)
	var world := SphereMesh.new() # Shapes.sphere has no texture coordinates.
	world.radius = 0.165
	world.height = 0.33
	world.radial_segments = 32
	world.rings = 16
	world.material = Blocks.material("museum_off_world")
	part(world, Vector3.ZERO, _ball)
	for end: float in [-1.0, 1.0]:
		cylinder(0.008, 0.03, Vector3(0, end * 0.175, 0), BRASS, tilt)
	handle("Spin the globe", Vector3(0.36, 0.4, 0.36), Vector3(0, 0.28, 0), func(_player: Player) -> void:
		_speed = minf(_speed + randf_range(5.0, 8.0), 16.0)
		_spins += 1
		sound("hotel_lib_globe", Vector3(0, 0.3, 0), -10.0)
		set_process(true))
	Hospital.listen_to(self, "loop_hospital_consulting_heard_sea", "The sea. All of them.")
	set_process(false)


func _process(delta: float) -> void:
	_ball.rotate_y(_speed * delta)
	_speed = move_toward(_speed, 0.0, delta * (0.6 + _speed * 0.35))
	if _speed <= 0.0:
		set_process(false)
		Captions.say(self, PLACES[(_spins - 1) % PLACES.size()])
