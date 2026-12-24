extends Prop
## Dr. Calloway's dictation machine, with a tape still in it.

const LINES: Array[String] = ["first", "quakes", "orange", "case", "tonight"]

var _reels: Array[Node3D] = []
var _voice: Voice
var _next := 0
var _handle: Interactable


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		var reel := pivot(Vector3(side * 0.075, 0.09, -0.03))
		cylinder(0.062, 0.006, Vector3.ZERO, "#cfe0dc r0.1 a0.55", reel)
		cylinder(0.05 if side < 0.0 else 0.03, 0.008, Vector3.ZERO, "#4a2e1e r0.5", reel)
		for i: int in 3:
			box(Vector3(0.012, 0.0095, 0.04), Vector3(sin(TAU * i / 3.0), 0, cos(TAU * i / 3.0)) * 0.03, "#b4b9bb r0.3 m0.8", reel).rotation.y = TAU * i / 3.0
		_reels.append(reel)
	cylinder(0.014, 0.014, Vector3(0.12, 0.094, 0.085), "#d2571e r0.5")
	words("I.C.", 0.02, Vector3(-0.12, 0.045, 0.1315), Color("a8371f"), "typed")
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
