extends Prop
## A public fountain. The lion runs until somebody shuts him up. A cup or a can fills here.

const SPOUT := Vector3(0, 1.18, 0.315)

var running := true

var _stream: MeshInstance3D
var _noise: AudioStreamPlayer3D
var _tap: Interactable


func _ready() -> void:
	remember()
	var water := "#7f97a6 r0.06 a0.72"
	box(Vector3(0.86, 0.004, 0.4), Vector3(0, 0.46, 0.25), "#33505a r0.04 a0.86")
	_stream = tube([SPOUT, SPOUT + Vector3(0, -0.04, 0.03), SPOUT + Vector3(0, -0.2, 0.05), SPOUT + Vector3(0, -0.72, 0.06)], 0.011, water)
	_noise = loop("loop_rome_forum_water", Vector3(0, 0.5, 0.3), -12.0, 8.0)
	_noise.autoplay = true
	_tap = handle("", Vector3(0.36, 0.4, 0.3), Vector3(0, 1.22, 0.2), func(_player: Player) -> void:
		_run(not running)
		sound("click", SPOUT, -12.0, 0.7))
	handle("Drink from the trough", Vector3(0.8, 0.12, 0.4), Vector3(0, 0.5, 0.26), func(player: Player) -> void:
		var held := Hands.of(player).item
		if held != null and held.data.has("water"):
			held.data["water"] = 1.0
			Hands.of(player).describe()
			sound("hotel_splash", Vector3(0, 0.5, 0.3), -12.0, 1.3)
			return
		sound("hotel_splash", Vector3(0, 0.5, 0.3), -14.0, 1.4)
		Captions.say(self, "The water is cold and tastes of bronze."))
	_run(true)


func capture() -> bool:
	return running


func restore(state: Variant) -> void:
	_run(bool(state))


func _run(now: bool) -> void:
	running = now
	_stream.visible = now
	_tap.prompt = "Stop the lion's mouth" if now else "Let the lion speak"
	if now and _noise.is_inside_tree():
		_noise.play()
	else:
		_noise.stop()
