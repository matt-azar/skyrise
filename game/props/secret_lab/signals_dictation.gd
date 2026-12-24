extends Prop
## Dr. Halasz's dictation machine. Five belts, played in order.

const LINES := 5

var at := 0
var _voice: Voice
var _belt: Node3D
var _run: AudioStreamPlayer3D
var _button: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	part(LabSignalsKit.panel("dictation"), Vector3(0, 0.055, 0.1255))
	_belt = pivot(Vector3(0, 0.128, 0.0))
	var drum := cylinder(0.034, 0.16, Vector3.ZERO, "#7a2f55 r0.3", _belt)
	drum.rotation.z = PI / 2.0
	for x: float in [-0.085, 0.085]:
		cylinder(0.038, 0.008, Vector3(x, 0, 0), "#b9bcbd r0.3 m0.85", _belt).rotation.z = PI / 2.0
	box(Vector3(0.002, 0.012, 0.035), Vector3(0.03, 0.034, 0), "#e6dfc9 r0.9", _belt)
	_button = LabSignalsKit.button(self, Vector3(-0.045, 0.087, 0.1245), 0.01, "#e4dfcd r0.4", self)
	LabSignalsKit.button(self, Vector3(0.045, 0.087, 0.1245), 0.01, "#8d8b80 r0.4", self)
	_voice = Voice.add_to(self, Vector3(0, 0.1, 0.1), -2.0)
	_voice.said.connect(func(_id: String) -> void: _stop())
	_run = loop("loop_lab_signals_belt", Vector3(0, 0.1, 0), -20.0, 5.0)
	_handle = handle("", Vector3(0.28, 0.2, 0.26), Vector3(0, 0.1, 0), func(_player: Player) -> void:
		LabSignalsKit.push(_button, 0.004)
		sound("lab_signals_button", Vector3(0, 0.1, 0.1), -8.0, 1.2)
		if _voice.is_speaking():
			_voice.quiet()
			_stop()
			return
		at = at % LINES + 1
		_voice.speak("lab_signals/belt_%d" % at)
		_run.play()
		_handle.prompt = "Stop the dictation"
		set_process(true))
	_stop()


func _stop() -> void:
	_run.stop()
	_handle.prompt = "Play Dr. Halasz's dictation, belt %d" % (at % LINES + 1)
	set_process(false)


func _process(delta: float) -> void:
	_belt.rotation.x += delta * 2.4
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or player.global_position.distance_to(global_position) > 14.0:
		_voice.quiet()
		_stop()


func capture() -> Variant:
	return at


func restore(state: Variant) -> void:
	at = int(state)
	_stop()
