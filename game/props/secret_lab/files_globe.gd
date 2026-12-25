extends Prop
## A globe that spins.

var _ball: Node3D
var _speed := 0.0


func _ready() -> void:
	var tilt := pivot(Vector3(0, 0.84, 0))
	tilt.rotation.z = deg_to_rad(-23.4)
	var brass := LabFilesArt.new()
	var arc: Array[Vector3] = []
	for i: int in 17:
		var a := -PI / 2 + PI * i / 16
		arc.append(Vector3(cos(a) * 0.2, sin(a) * 0.2, 0))
	brass.tube(arc, 0.007, "#b08d4a r0.3 m0.85", 8)
	for side: float in [-1.0, 1.0]:
		brass.cylinder(0.008, 0.035, Vector3(0, side * 0.188, 0), "#b08d4a r0.3 m0.85", Vector3.ZERO, 10)
	part(brass.build(), Vector3.ZERO, tilt)
	part(_neck(), Vector3.ZERO)
	_ball = pivot(Vector3.ZERO, tilt)
	var world := SphereMesh.new()
	world.radius = 0.175
	world.height = 0.35
	world.radial_segments = 40
	world.rings = 22
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://art/textures/lab_files/globe.webp") as Texture2D
	paint.roughness = 0.4
	world.material = paint
	part(world, Vector3.ZERO, _ball)
	handle("Spin the globe", Vector3.ONE * 0.38, Vector3(0, 0.84, 0), func(_player: Player) -> void:
		_speed = randf_range(9.0, 13.0)
		sound("lab_files_globe", Vector3(0, 0.84, 0), -8.0)
		set_process(true)).name = "Globe"
	set_process(false)
	Blocks.light_from_probes(self)


func _neck() -> ArrayMesh:
	var art := LabFilesArt.new()
	art.tube([Vector3(0, 0.6, 0), Vector3(0.02, 0.64, 0), Vector3(0.07, 0.66, 0)], 0.012, "#b08d4a r0.3 m0.85", 10)
	return art.build()


func _process(delta: float) -> void:
	_ball.rotation.y += _speed * delta
	_speed = move_toward(_speed, 0.0, delta * (0.7 + _speed * 0.32))
	if _speed <= 0.0:
		set_process(false)
