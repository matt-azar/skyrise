extends Prop
## A small radio with one station.

var playing := false

var _music: AudioStreamPlayer3D
var _dial: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_music = loop("loop_muzak", Vector3(0, 0.08, 0), -10.0, 16.0)
	_dial = box(Vector3(0.1, 0.022, 0.002), Vector3(0.055, 0.115, 0.0415), "#ffb550 g2.2")
	_handle = handle("", Vector3(0.27, 0.2, 0.12), Vector3(0, 0.09, 0), func(_player: Player) -> void:
		sound("click", Vector3(0, 0.1, 0.04), -8.0, 1.2)
		_play(not playing)
		if playing:
			fact("kitchen_radio"))
	_play(false)


func _play(now: bool) -> void:
	playing = now
	_dial.visible = now
	_handle.prompt = "Turn off the radio" if now else "Turn on the radio"
	if now:
		_music.play()
	else:
		_music.stop()


func capture() -> Variant:
	return playing


func restore(state: Variant) -> void:
	_play(bool(state))
