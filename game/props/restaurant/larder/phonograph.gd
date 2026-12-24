extends Prop
## Gaspard's wax cylinders. He would not write a letter, but he would talk to a horn.

const LINES: Array[String] = ["oyster", "ice", "lobsters", "sea", "guest"]

var next := 0

var _cylinder: Node3D
var _crackle: AudioStreamPlayer3D
var _voice: Voice
var _playing := 0.0
var _handle: Interactable


func _ready() -> void:
	remember()
	_cylinder = pivot(Vector3(-0.02, 0.19, 0.06))
	lathe([Vector2(0, -0.055), Vector2(0.029, -0.055), Vector2(0.029, 0.055), Vector2(0, 0.055)], Vector3.ZERO, "#3a2a1c r0.35", _cylinder).rotation.z = PI / 2.0
	for i: int in 3:
		box(Vector3(0.11, 0.0008, 0.002), Vector3(0, sin(i * 2.1) * 0.0292, cos(i * 2.1) * 0.0292), "#6a5236 r0.4", _cylinder).rotation.x = -i * 2.1
	_crackle = loop("loop_haunted_attic_cylinder", Vector3(0, 0.4, 0.2), -20.0, 9.0)
	_voice = Voice.add_to(self, Vector3(0, 0.42, 0.22), 2.0)
	_handle = handle("Play Gaspard's cylinder", Vector3(0.4, 0.5, 0.42), Vector3(0, 0.28, 0.08), func(_player: Player) -> void:
		if _playing > 0.0:
			_stop()
		else:
			play_next())
	set_process(false)
	Blocks.light_from_probes(self)


func play_next() -> void:
	sound("hotel_needle", Vector3(0, 0.2, 0.05), -12.0)
	_crackle.play()
	var id := "restaurant_larder/" + LINES[next % LINES.size()]
	next += 1
	_playing = 4.0 + Voice.text_of(id).length() * 0.075
	_handle.prompt = "Stop the cylinder"
	set_process(true)
	await get_tree().create_timer(0.9, false).timeout
	if _playing > 0.0:
		_voice.speak(id)


func _stop() -> void:
	_playing = 0.0
	_voice.stop()
	_crackle.stop()
	_handle.prompt = "Play Gaspard's cylinder"
	set_process(false)


func _process(delta: float) -> void:
	_cylinder.rotation.x += delta * 7.0
	_playing -= delta
	if _playing <= 0.0:
		_stop()


func capture() -> Dictionary:
	return {"next": next}


func restore(state: Dictionary) -> void:
	next = int(state.get("next", 0))
