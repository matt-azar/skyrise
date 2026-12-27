extends Prop
## Dr. Calloway's dictation machine, with a tape still in it.

const LINES: Array[String] = ["basalt", "orange", "quakes", "meteorite"]

var _reels: Array[Node3D] = []
var _voice: Voice
var _next := 0
var _handle: Interactable


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		var reel := pivot(Vector3(side * 0.075, 0.09, -0.03))
		part(MoonLabParts.of("recorder", "Reel"), Vector3.ZERO, reel)
		_reels.append(reel)
	_voice = Voice.add_to(self, Vector3(0, 0.1, 0.1), 0.0)
	_voice.said.connect(func(_id: String) -> void: _stop())
	_handle = handle("Play the tape", Vector3(0.36, 0.16, 0.28), Vector3(0, 0.07, 0), func(_player: Player) -> void: _press())
	set_process(false)


func _press() -> void:
	sound("click", Vector3(0.1, 0.1, 0.1), -8.0, 0.8)
	if _voice.is_speaking():
		_voice.quiet()
		_stop()
		return
	_voice.speak("moon_lab/" + LINES[_next])
	_next = (_next + 1) % LINES.size()
	_handle.prompt = "Stop the tape"
	set_process(true)


func _stop() -> void:
	set_process(false)
	_handle.prompt = "Play the tape"


func _process(delta: float) -> void:
	for reel: Node3D in _reels:
		reel.rotation.y += delta * 2.4
