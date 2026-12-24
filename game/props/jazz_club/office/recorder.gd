class_name LullOfficeRecorder
extends Prop
## A wire recorder with Gus's memos on it, and room at the end for whoever is listening.

const MEMOS := 4

var next := 1

var _spools: Array[Node3D] = []
var _voice: Voice
var _key: Node3D
var _speed := 0.0
var _use: Interactable


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		var spool := pivot(Vector3(side * 0.075, 0.672, -0.05))
		cylinder(0.045, 0.004, Vector3(0, 0.001, 0), "#c9c8c4 r0.25 m1", spool)
		cylinder(0.02 + 0.012 * (0.5 - side * 0.5), 0.016, Vector3(0, 0.01, 0), "#8a7a5a r0.35 m0.8", spool)
		cylinder(0.045, 0.002, Vector3(0, 0.019, 0), "#c9c8c4 r0.25 m1", spool)
		for i: int in 3:
			cylinder(0.009, 0.001, Vector3(cos(i * TAU / 3.0) * 0.03, 0.0206, sin(i * TAU / 3.0) * 0.03), "#17191c r0.5", spool)
		_spools.append(spool)
	tube([Vector3(-0.075, 0.682, -0.02), Vector3(0.0, 0.682, 0.022), Vector3(0.075, 0.682, -0.02)], 0.0006, "#c9c8c4 r0.25 m1")
	rounded(Vector3(0.05, 0.022, 0.022), 0.005, Vector3(0, 0.677, 0.024), "#17191c r0.3")
	_key = pivot(Vector3(0.0, 0.671, 0.058))
	rounded(Vector3(0.034, 0.012, 0.018), 0.004, Vector3(0, 0.003, 0), "#8a2a24 r0.35", _key)
	words("MEMOS", 0.012, Vector3(-0.08, 0.63, 0.0805), Color("ece2c6"), "sign").visibility_range_end = 4.0
	_voice = Voice.add_to(self, Vector3(0.05, 0.62, 0.12))
	_voice.said.connect(func(_line: String) -> void: _stop())
	_use = handle("Play a memo", Vector3(0.32, 0.16, 0.26), Vector3(0, 0.64, -0.02), func(_by: Player) -> void: play())
	set_process(false)


func play() -> void:
	sound("jazz_office_click", _key.position, -6.0, 0.8)
	if _voice.is_speaking():
		_voice.quiet()
		_stop()
		return
	_key.position.y = 0.667
	_use.prompt = "Stop the memo"
	_speed = 3.5
	set_process(true)
	_voice.speak("jazz_office/memo_%d" % next)
	next = next % MEMOS + 1


func _stop() -> void:
	_key.position.y = 0.671
	_use.prompt = "Play a memo"
	_speed = 0.0
	set_process(false)


func _process(delta: float) -> void:
	_spools[0].rotation.y -= _speed * delta
	_spools[1].rotation.y -= _speed * delta * 0.7


func capture() -> Variant:
	return next


func restore(state: Variant) -> void:
	next = clampi(int(state), 1, MEMOS)
