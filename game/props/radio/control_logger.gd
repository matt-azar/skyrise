extends Prop
## The logger records everything the station says, day and night. Asked, it
## plays back the last voice that went out, a little slow.

const REELS: Array[Vector3] = [Vector3(-0.115, 1.68, 0.3), Vector3(0.125, 1.68, 0.3)]
const FIRST_LINE := "radio_mic/blank_1"

var last := FIRST_LINE

var _reels: Array[Node3D] = []
var _voice: Voice
var _handle: Interactable
var _air: RadioAir


func _ready() -> void:
	remember()
	for i: int in REELS.size():
		var reel := pivot(REELS[i])
		var plate := cylinder(0.1, 0.004, Vector3(0, 0, 0.008), "#c9c2b2 r0.3 m0.8", reel)
		plate.rotation.x = PI / 2.0
		cylinder([0.09, 0.055][i], 0.01, Vector3.ZERO, "#3a2418 r0.4", reel).rotation.x = PI / 2.0
		for arm: int in 3:
			var turn := TAU * arm / 3.0
			cylinder(0.021, 0.001, Vector3(sin(turn) * 0.062, cos(turn) * 0.062, 0.0105), "#241a14 r0.6", reel).rotation.x = PI / 2.0
		cylinder(0.02, 0.008, Vector3(0, 0, 0.013), "#b8532a r0.4", reel).rotation.x = PI / 2.0
		_reels.append(reel)
	_voice = Voice.add_to(self, Vector3(0, 1.4, 0.35), -4.0)
	_voice.pitch_scale = 0.86
	_voice.said.connect(func(_line: String) -> void: _show())
	_handle = handle("", Vector3(0.5, 0.42, 0.08), Vector3(0, 1.63, 0.3), func(_player: Player) -> void:
		sound("radio_deck_switch", REELS[0], -8.0, 0.8)
		if _voice.is_speaking():
			_voice.quiet()
		else:
			_voice.speak(last)
		_show())
	_show()
	FloorManager.when_complete(_connect)


func _connect() -> void:
	_air = RadioAir.on(self)
	if _air != null:
		_air.aired.connect(func(_kind: StringName, id: String) -> void:
			if id.contains("/") and not _voice.is_speaking():
				last = id)


func _show() -> void:
	_handle.prompt = "Stop the logger" if _voice.is_speaking() else "Play back the logger"
	set_process(_voice.is_speaking())


func _process(delta: float) -> void:
	_reels[0].rotation.z += delta * 1.6
	_reels[1].rotation.z += delta * 2.6


func capture() -> Variant:
	return last


func restore(state: Variant) -> void:
	last = String(state)
	if Voice.text_of(last).is_empty():
		last = FIRST_LINE
