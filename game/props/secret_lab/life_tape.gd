class_name LabLifeTape
extends LabLife
## A reel-to-reel recorder on a cart. Dr. Okafor recorded Specimen 9's bedtime, so
## that it would not have to go without.

const REELS: Array[Vector3] = [Vector3(-0.105, 0.98, -0.035), Vector3(0.105, 0.98, -0.035)]
const LINES := 3

var _spin: Array[Node3D] = []
var _voice: Voice
var _hiss: AudioStreamPlayer3D
var _handle: Interactable
var _line := 0
var _is_running := false


func _ready() -> void:
	remember()
	for i: int in 2:
		var reel := pivot(REELS[i])
		cylinder(0.088, 0.003, Vector3(0, 0.012, 0), "#c9c6ba r0.35", reel)
		cylinder(0.062 if i == 0 else 0.04, 0.012, Vector3(0, 0.005, 0), "#4a3428 r0.4", reel)
		for spoke: int in 3:
			var hole := cylinder(0.018, 0.0008, Vector3(cos(TAU * spoke / 3.0), 0, sin(TAU * spoke / 3.0)) * 0.05 + Vector3(0, 0.0138, 0), "#6a5548 r0.5", reel)
			hole.name = "Hole%d" % spoke
		cylinder(0.012, 0.012, Vector3(0, 0.017, 0), "#7f8486 r0.4 m0.8", reel)
		_spin.append(reel)
	_voice = Voice.add_to(self, Vector3(0, 0.95, 0.1), -2.0)
	_voice.said.connect(func(_id: String) -> void: _next())
	_hiss = loop("loop_lab_life_tape", Vector3(0, 0.95, 0), -16.0, 8.0)
	_handle = handle("Play the bedtime tape", Vector3(0.46, 0.2, 0.36), Vector3(0, 0.99, 0), func(_player: Player) -> void:
		sound("lab_life_tape", Vector3(0, 0.95, 0.1), -6.0)
		if _is_running:
			_stop()
		else:
			_start())
	set_process(false)


func capture() -> Variant:
	return _line


func restore(state: Variant) -> void:
	_line = int(state) % LINES


func _start() -> void:
	_is_running = true
	_handle.prompt = "Stop the tape"
	_hiss.play()
	_voice.speak("lab_life/bedtime_%d" % (_line + 1))
	_line = (_line + 1) % LINES
	set_process(true)
	after(7.0, func() -> void:
		if _is_running and nine() != null:
			nine().bedtime())


func _next() -> void:
	if _is_running:
		sound("lab_life_tape", Vector3(0, 0.95, 0.1), -8.0, 0.9)
		_stop()


func _stop() -> void:
	_is_running = false
	_handle.prompt = "Play the bedtime tape"
	_hiss.stop()
	_voice.quiet()
	set_process(false)


func _process(delta: float) -> void:
	_spin[0].rotate_y(delta * 2.1)
	_spin[1].rotate_y(delta * 2.9)
	if away() > 14.0:
		_stop()
