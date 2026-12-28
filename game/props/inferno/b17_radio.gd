class_name InfernoB17Radio
extends Prop
## The radio of the one real office on B17. Whoever works there left it on.

var is_on := true

var _speaker: AudioStreamPlayer3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_speaker = loop("loop_hotel_radio_music", Vector3(0, 0.15, 0.1), -15.0, 9.0)
	_handle = handle("", Vector3(0.36, 0.3, 0.26), Vector3(0, 0.13, 0.03), func(_player: Player) -> void:
		sound("click", Vector3(0.09, 0.05, 0.1), -12.0)
		turn(not is_on))
	turn(true)


func turn(now: bool) -> void:
	is_on = now
	_handle.prompt = "Turn off the radio" if is_on else "Turn on the radio"
	if is_on:
		_speaker.play()
	else:
		_speaker.stop()


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	turn(bool(state))
