extends Prop
## The training floor's radio. It gets one station, and the station has one tune.

var playing := false

var _music: AudioStreamPlayer3D
var _glow: MeshInstance3D
var _needle: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_music = loop("loop_gym_training_radio", Vector3(0, 0.12, 0.05), -5.0, 26.0)
	_glow = box(Vector3(0.15, 0.034, 0.002), Vector3(0.075, 0.185, 0.0615), "#ffc860 g1.6")
	var scale := BowlingAssembly.new()
	for i: int in 9:
		scale.box(Vector3(0.0012, 0.01, 0.0006), Vector3(0.012 + i * 0.0158, 0.192, 0.063), "#1c2b4a r0.6")
	scale.text("LARK", 0.018, Vector3(0.075, 0.14, 0.0618), "#f1ece0 r0.6", "round")
	part(scale.build(), Vector3.ZERO)
	_needle = box(Vector3(0.002, 0.03, 0.001), Vector3(0.1, 0.185, 0.0635), "#e4572e r0.5")
	_handle = handle("", Vector3(0.36, 0.26, 0.16), Vector3(0, 0.13, 0), func(_player: Player) -> void:
		sound("gym_training_pin", Vector3(0, 0.1, 0.06), -10.0, 0.9)
		_play(not playing)
		if playing:
			fact("gym_radio"))
	_play(false)


func capture() -> Variant:
	return playing


func restore(state: Variant) -> void:
	_play(bool(state))


func _play(now: bool) -> void:
	playing = now
	_glow.visible = now
	_handle.prompt = "Turn off the radio" if now else "Turn on the radio"
	if now:
		_music.play()
	else:
		_music.stop()
