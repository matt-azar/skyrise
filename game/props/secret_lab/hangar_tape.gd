class_name LabHangarTape
extends Prop
## A reel-to-reel recorder with two dictated notes from the crew.

const LINES: Array[String] = ["vail_tape", "rourke_tape"]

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
		LabHangarKit.model(reel, "reel_small" if x < 0 else "reel_large")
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
	_handle.prompt = "Stop the tape" if _voice.is_speaking() else "Play the tape"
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
