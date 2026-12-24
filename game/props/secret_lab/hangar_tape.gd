class_name LabHangarTape
extends Prop
## A reel-to-reel recorder with three messages from the crew.

const LINES: Array[String] = ["rourke_tape", "vail_tape", "tull_tape"]

var next := 0

var _reels: Array[Node3D] = []
var _voice: Voice
var _key: MeshInstance3D
var _handle: Interactable
var _spin := 0.0


func _ready() -> void:
	remember()
	for x: float in [-0.1, 0.1]:
		var reel := pivot(Vector3(x, 0.105, -0.03))
		var made := BowlingAssembly.new()
		made.cylinder(0.026, 0.012, Vector3.ZERO, LabHangarKit.IVORY, Vector3.ZERO, 18)
		made.cylinder(0.055 if x < 0 else 0.07, 0.009, Vector3.ZERO, "#4a2f22 r0.35", Vector3.ZERO, 24)
		for k: int in 3:
			made.box(Vector3(0.02, 0.003, 0.08), Vector3(sin(TAU * k / 3.0) * 0.045, 0.008, cos(TAU * k / 3.0) * 0.045), LabHangarKit.ALUMINUM, Vector3(0, 120.0 * k, 0))
		made.lathe([Vector2(0.08, 0), Vector2(0.084, 0), Vector2(0.084, 0.003), Vector2(0.08, 0.003), Vector2(0.08, 0)], Vector3(0, 0.0065, 0), LabHangarKit.ALUMINUM, Vector3.ZERO, 26)
		part(made.build(), Vector3.ZERO, reel)
		_reels.append(reel)
	_key = rounded(Vector3(0.05, 0.02, 0.035), 0.005, Vector3(0.0, 0.106, 0.115), LabHangarKit.MAGENTA)
	_voice = Voice.add_to(self, Vector3(0, 0.1, 0))
	_voice.said.connect(func(_id: String) -> void: _label())
	_handle = handle("", Vector3(0.42, 0.16, 0.36), Vector3(0, 0.08, 0), func(_player: Player) -> void:
		sound("office80_tape_key", Vector3(0, 0.1, 0.1), -6.0)
		if _voice.is_speaking():
			_voice.quiet()
		else:
			_voice.speak("lab_hangar/" + LINES[next])
			next = (next + 1) % LINES.size()
		_label())
	_label()


func _label() -> void:
	_handle.prompt = "Stop the tape" if _voice.is_speaking() else "Play the crew's tape"
	_key.position.y = 0.1 if _voice.is_speaking() else 0.106


func _process(delta: float) -> void:
	if not _voice.is_speaking():
		return
	_spin += delta * 2.4
	_reels[0].rotation.y = -_spin
	_reels[1].rotation.y = -_spin * 0.8


func capture() -> Variant:
	return next


func restore(state: Variant) -> void:
	next = int(state) % LINES.size()
