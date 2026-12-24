extends HospitalConsultingProp
## The doctor's swivel chair. It begins with its back to the room. Whenever nobody is
## looking it turns, a little late, to face the visitor. It is not unfriendly. The
## stethoscope hears somebody sitting there.

const TURNS_AT := 0.5 ## Radians out before it bothers.

var _top: Node3D
var _seat: Seat


func _ready() -> void:
	_top = pivot(Vector3.ZERO)
	var made := BowlingAssembly.new()
	made.cylinder(0.07, 0.02, Vector3(0, 0.405, 0), STEEL)
	made.rounded(Vector3(0.52, 0.1, 0.5), 0.042, Vector3(0, 0.465, 0), "#4c1712 r0.5")
	made.rounded(Vector3(0.5, 0.62, 0.1), 0.042, Vector3(0, 0.86, -0.25), "#4c1712 r0.5", Vector3(-7, 0, 0))
	made.rounded(Vector3(0.48, 0.6, 0.02), 0.008, Vector3(0, 0.86, -0.305), BIRCH, Vector3(-7, 0, 0))
	for row: int in 3: # Buttons
		for i: int in 3:
			made.ball(Vector3(0.02, 0.02, 0.012), Vector3((i - 1) * 0.14, 0.72 + row * 0.14, -0.213 - row * 0.017), "#3a100c r0.5")
	for side: float in [-1.0, 1.0]:
		made.tube([Vector3(side * 0.24, 0.45, -0.1), Vector3(side * 0.3, 0.47, -0.08), Vector3(side * 0.305, 0.66, -0.06)], 0.012, STEEL)
		made.rounded(Vector3(0.055, 0.035, 0.34), 0.015, Vector3(side * 0.3, 0.68, 0.0), BIRCH)
	part(made.build(), Vector3.ZERO, _top)
	_seat = Seat.new()
	_seat.name = "Seat1"
	_seat.size = Vector3(0.56, 1.0, 0.56)
	_seat.position = Vector3(0, 0.515, 0)
	_top.add_child(_seat)
	_top.rotation.y = PI / 2.0 # Toward the window.
	Hospital.listen_to(self, "loop_hospital_consulting_heard_company", "A heart. Slow, and pleased to have company.")
	var timer := Timer.new()
	timer.wait_time = 1.7
	timer.timeout.connect(_consider)
	add_child(timer)
	timer.start()


func _consider() -> void:
	var hospital := Hospital.of(self)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if hospital == null or player == null or _seat.sitter != null or hospital.player_place() != "consulting":
		return
	if hospital.is_watched(to_global(Vector3(0, 0.9, 0))) or hospital.is_watched(to_global(Vector3(0, 0.5, 0))):
		return
	face(player.global_position)


func face(at: Vector3) -> void:
	var way := to_local(at)
	var goal := atan2(way.x, way.z)
	if way.length() < 1.0 or absf(angle_difference(_top.rotation.y, goal)) < TURNS_AT:
		return
	_top.rotation.y = goal
	sound("hospital_consulting_swivel", Vector3(0, 0.45, 0), -13.0, randf_range(0.9, 1.05))


func facing() -> float:
	return _top.rotation.y
