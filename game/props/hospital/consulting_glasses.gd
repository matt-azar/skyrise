class_name HospitalConsultingGlasses
extends Held
## Dr. Farrow's glasses. They are strong.

const ID := &"hospital_consulting_glasses"

var _sight: HospitalConsultingBlur


func _init() -> void:
	super(ID, "Dr. Farrow's glasses", Vector3(0.14, 0.04, 0.05))
	verb = "Look through them"
	on_use = _look
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape()
	mesh.position.y = 0.02
	add_child(mesh)
	pose = Transform3D(Basis.from_euler(Vector3(0.35, 0.5, 0)), Vector3(0.18, -0.22, -0.45))


## Round, and mended at the hinge. The middle of the lenses is at the origin.
static func shape() -> ArrayMesh:
	var made := BowlingAssembly.new()
	for side: float in [-1.0, 1.0]:
		var rim: Array[Vector3] = []
		for i: int in 17:
			rim.append(Vector3(side * 0.033 + cos(TAU * i / 16.0) * 0.024, sin(TAU * i / 16.0) * 0.022, 0))
		made.tube(rim, 0.0018, "#3a2414 r0.35", 6)
		made.cylinder(0.023, 0.002, Vector3(side * 0.033, 0, 0), "#dcebf5 r0.05 a0.3", Vector3(90, 0, 0), 18)
		made.tube([Vector3(side * 0.057, 0.006, 0), Vector3(side * 0.061, 0.007, -0.02), Vector3(side * 0.06, 0.006, -0.1), Vector3(side * 0.058, -0.012, -0.128)], 0.0016, "#3a2414 r0.35", 6)
	made.tube([Vector3(-0.01, 0.006, 0), Vector3(0, 0.011, 0.002), Vector3(0.01, 0.006, 0)], 0.0018, "#3a2414 r0.35", 6)
	made.cylinder(0.004, 0.012, Vector3(0.06, 0.007, -0.006), "#ece9de r0.9", Vector3(90, 0, 0), 8)
	return made.build()


func _look(player: Player) -> void:
	if is_instance_valid(_sight):
		return
	_sight = HospitalConsultingBlur.new(false)
	player.camera.add_child(_sight)
	_sight.change(2.4, 0.3)
	Captions.say(self, "He can't have seen much of anybody without these.")
	await get_tree().create_timer(3.0, false).timeout
	if is_instance_valid(_sight):
		_sight.queue_free()


func _exit_tree() -> void:
	if is_instance_valid(_sight):
		_sight.queue_free()
