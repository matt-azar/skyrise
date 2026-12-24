extends Prop
## The music knob in the manager's office, and the ceiling speakers it feeds.

const GROUP := &"muzak"

var volume := 2

var _speakers: Array[AudioStreamPlayer3D] = []
var _knob: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	_knob = pivot(Vector3(0.1, 0.09, 0.105))
	cylinder(0.028, 0.02, Vector3.ZERO, "#d8d4c8 r0.4", _knob).rotation.x = PI / 2.0
	box(Vector3(0.004, 0.022, 0.004), Vector3(0, 0.014, 0.011), "#a02020", _knob)
	_handle = handle("", Vector3(0.42, 0.2, 0.1), Vector3(0, 0.1, 0.12), func(_player: Player) -> void:
		volume = (volume + 1) % 4
		sound("click", Vector3(0, 0.1, 0.1), -8.0)
		_show())
	for at: Vector3 in [Vector3(-13, 3.4, 8), Vector3(13, 3.4, 8), Vector3(0, 3.4, 9), Vector3(-6, 3.4, -10), Vector3(12, 3.4, -10),
			Vector3(0, 7.4, 3), Vector3(0, 11.4, 3), Vector3(0, 15.4, 3)]: # The last three are up in the mall.
		var speaker := loop("loop_mall_pop", Vector3.ZERO, -20.0, 20.0)
		speaker.set_meta(&"at", at)
		_speakers.append(speaker)
	_show()
	var root := FloorManager.containing(self)
	for speaker: AudioStreamPlayer3D in _speakers:
		speaker.top_level = true
		speaker.global_position = (speaker.get_meta(&"at") as Vector3) + (root.floor_root.global_position if root != null else Vector3.ZERO)


func capture() -> Variant:
	return volume


func restore(state: Variant) -> void:
	volume = int(state)
	_show()


func _show() -> void:
	_knob.rotation.z = 2.0 - volume * 1.2
	_handle.prompt = "Music: " + ["off", "low", "medium", "loud"][volume]
	for speaker: AudioStreamPlayer3D in _speakers:
		speaker.volume_db = [-80.0, -28.0, -21.0, -11.0][volume]
		if volume > 0 and not speaker.playing:
			FloorManager.when_complete(speaker.play)
		elif volume == 0:
			speaker.stop()
