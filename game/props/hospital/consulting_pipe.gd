class_name HospitalConsultingPipe
extends Held
## A briar pipe with soap in it.

const REPLIES: Array[String] = ["Bubbles. He gave up the other thing in 1949.", "", "", "One of them seems to have somewhere to be.", ""]

var _puffs := 0
var _bubbles: CPUParticles3D


func _init() -> void:
	super(&"hospital_consulting_pipe", "Pipe", Vector3(0.05, 0.06, 0.15))
	verb = "Puff"
	on_use = _puff
	mass = 0.05
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape("#4a2412 r0.3")
	add_child(mesh)
	_bubbles = CPUParticles3D.new()
	_bubbles.emitting = false
	_bubbles.one_shot = true
	_bubbles.amount = 14
	_bubbles.lifetime = 4.0
	_bubbles.explosiveness = 0.75
	_bubbles.local_coords = false
	_bubbles.direction = Vector3(0, 1, -0.35)
	_bubbles.spread = 24.0
	_bubbles.initial_velocity_min = 0.22
	_bubbles.initial_velocity_max = 0.5
	_bubbles.gravity = Vector3(0, 0.03, 0)
	_bubbles.damping_min = 0.08
	_bubbles.damping_max = 0.14
	_bubbles.scale_amount_min = 0.35
	_bubbles.scale_amount_max = 1.3
	var ball := Shapes.sphere(Vector3.ONE * 0.036, Blocks.material("#d8ecff r0.03 a0.28"), 14)
	_bubbles.mesh = ball
	_bubbles.position = Vector3(0, 0.05, -0.05)
	add_child(_bubbles)
	pose = Transform3D(Basis.from_euler(Vector3(0.1, 0.45, 0)), Vector3(0.12, -0.22, -0.4))


## The bowl is toward -Z, and the stem comes back to +Z.
static func shape(wood: String) -> ArrayMesh:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.013, 0.003), Vector2(0.018, 0.018), Vector2(0.0165, 0.044), Vector2(0.0125, 0.044), Vector2(0.012, 0.012), Vector2(0, 0.011)], Vector3(0, 0, -0.05), wood)
	made.tube([Vector3(0, 0.012, -0.038), Vector3(0, 0.017, -0.01), Vector3(0, 0.024, 0.012)], 0.0062, wood, 9)
	made.tube([Vector3(0, 0.0235, 0.01), Vector3(0, 0.032, 0.045), Vector3(0, 0.034, 0.078)], 0.0042, "#101112 r0.25", 8)
	made.tube([Vector3(0, 0.0215, 0.004), Vector3(0, 0.0245, 0.0125)], 0.0068, "#b58a3e r0.32 m0.85", 10)
	return made.build()


func _puff(player: Player) -> void:
	Sounds.play(player, "hospital_consulting_bubble", Vector3(0, 1.5, -0.3), -8.0, randf_range(0.85, 1.2))
	_bubbles.restart()
	_bubbles.emitting = true
	var reply := REPLIES[_puffs % REPLIES.size()]
	_puffs += 1
	if not reply.is_empty():
		Captions.say(self, reply)
