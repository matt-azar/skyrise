extends Prop
## Miss Vale's dictating machine. She talks to it all night, about everybody.
## The origin is on the desk.

const LINES: Array[String] = ["dictation_1", "dictation_2", "dictation_3"]

var next := 0

var _voice: Voice
var _reels: Array[Node3D] = []
var _handle: Interactable
var _hiss: AudioStreamPlayer3D
var _lamp: StandardMaterial3D


func _ready() -> void:
	remember()
	HospitalLab.hide_far.call_deferred(self)
	part(HospitalLab.joined([
		[Blocks.rounded_mesh(Vector3(0.3, 0.1, 0.24), 0.018, HospitalLab.COBALT), Vector3(0, 0.054, 0)],
		[Blocks.rounded_mesh(Vector3(0.27, 0.006, 0.17), 0.002, HospitalLab.STEEL), Vector3(0, 0.106, -0.022)],
		[Blocks.rounded_mesh(Vector3(0.05, 0.016, 0.03), 0.004, HospitalLab.ENAMEL), Vector3(0, 0.113, 0.035)],
		[Blocks.box_mesh(Vector3(0.12, 0.05, 0.002), "#c8b890 r0.9"), Vector3(-0.06, 0.055, 0.1205)],
	]), Vector3.ZERO)
	for i: int in 3:
		rounded(Vector3(0.024, 0.01, 0.018), 0.003, Vector3(0.05 + 0.03 * i, 0.108, 0.088), HospitalLab.ENAMEL if i > 0 else "#a02a20 r0.3")
	for side: float in [-1.0, 1.0]:
		var reel := pivot(Vector3(side * 0.068, 0.112, -0.03))
		var pieces: Array[Array] = [
			[Blocks.cylinder_mesh(Vector3(0.112, 0.004, 0.112), "#e8e2cc r0.35"), Vector3.ZERO],
			[Blocks.cylinder_mesh(Vector3(0.085 if side < 0.0 else 0.06, 0.008, 0.085 if side < 0.0 else 0.06), "#5a2a18 r0.35"), Vector3(0, 0.005, 0)],
			[Blocks.cylinder_mesh(Vector3(0.022, 0.014, 0.022), HospitalLab.STEEL), Vector3(0, 0.009, 0)],
		]
		for i: int in 3:
			var way := TAU * i / 3.0
			pieces.append([Blocks.cylinder_mesh(Vector3(0.016, 0.001, 0.016), HospitalLab.BLACK), Vector3(cos(way) * 0.036, 0.0095, sin(way) * 0.036)])
		part(HospitalLab.joined(pieces), Vector3.ZERO, reel)
		_reels.append(reel)
	var eye := ball(0.006, Vector3(0.1, 0.065, 0.12), "#ff7030 r0.3 g0.1")
	_lamp = eye.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
	eye.material_override = _lamp
	words("O. VALE", 0.014, Vector3(0.085, 0.04, 0.1215), Color("ece9de"), "sign")
	_voice = Voice.add_to(self, Vector3(0, 0.1, 0.1), -4.0)
	_voice.earshot = 6.0
	_voice.said.connect(func(_id: String) -> void: _run(false))
	_hiss = loop("loop_film_tail", Vector3.ZERO, -32.0, 4.0)
	_handle = handle("Play Miss Vale's dictation", Vector3(0.32, 0.16, 0.26), Vector3(0, 0.08, 0), func(_player: Player) -> void: play())
	set_process(false)


func capture() -> int:
	return next


func restore(state: Variant) -> void:
	next = posmod(int(state), LINES.size())


func play() -> void:
	sound("switch", Vector3(0, 0.1, 0.08), -12.0, 1.1)
	if _voice.is_speaking():
		_voice.quiet()
		_run(false)
		return
	_run(true)
	_voice.speak("hospital_lab/" + LINES[next])
	next = (next + 1) % LINES.size()


func _run(now: bool) -> void:
	set_process(now)
	_handle.prompt = "Stop the dictation" if now else "Play Miss Vale's dictation"
	_lamp.emission_energy_multiplier = 2.2 if now else 0.1
	if now:
		_hiss.play()
	else:
		_hiss.stop()


func _process(delta: float) -> void:
	for reel: Node3D in _reels:
		reel.rotation.y -= delta * 2.6
