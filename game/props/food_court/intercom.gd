extends Prop
## The manager's microphone. The whole floor hears it.

const SAYINGS: Array[String] = ["cleanup", "lost_child", "closing", "special"]

var _station: PropStation
var _voices: Array[Voice] = []
var _lamp: MeshInstance3D
var _said := 0
var _busy := false


func _ready() -> void:
	tube([Vector3(0, 0.03, 0), Vector3(0, 0.18, 0.0), Vector3(0, 0.27, 0.05), Vector3(0, 0.3, 0.11)], 0.007, "#2a2c30 r0.4 m0.5")
	ball(0.022, Vector3(0, 0.3, 0.12), "#141416 r0.9")
	_lamp = ball(0.008, Vector3(0.06, 0.052, 0.05), "#401010 r0.3")
	for at: Vector3 in [Vector3(-14, 3.2, 8), Vector3(14, 3.2, 8)]:
		var voice := Voice.add_to(self, Vector3.ZERO, 0.0)
		voice.set_as_top_level(true)
		voice.earshot = 60.0
		voice.set_meta(&"at", at)
		_voices.append(voice)
	_station = station("Speak to the floor", "", Vector3(0.3, 0.4, 0.3), Vector3(0, 0.2, 0.05), Vector3(0, 0.62, 0.62), Vector3(0, 0.18, -0.3))
	_station.began.connect(_offer)
	_station.finished.connect(func() -> void:
		if is_inside_tree():
			Captions.offer(self, []))
	_station.pressed.connect(func(event: InputEvent) -> void:
		var which := Captions.picked(event)
		if which >= 0 and which < SAYINGS.size() and not _busy:
			_say(SAYINGS[which]))


func _offer() -> void:
	_station.say_hint("[Esc]  Let go of the button")
	Captions.offer(self, ["Cleanup by the soda machine.", "We have found a child.", "We are closing.", "Today's special."])


func _say(id: String) -> void:
	_busy = true
	_said += 1
	var floors := FloorManager.containing(self)
	for voice: Voice in _voices:
		voice.global_position = (voice.get_meta(&"at") as Vector3) + (floors.floor_root.global_position if floors != null else Vector3.ZERO)
	_voices[_said % 2].speak("food_court/" + id)
	_lamp.mesh = Shapes.sphere(Vector3.ONE * 0.016, Blocks.material("#ff3020 g3"))
	await _voices[_said % 2].said
	_lamp.mesh = Shapes.sphere(Vector3.ONE * 0.016, Blocks.material("#401010 r0.3"))
	_busy = false
	if _said == 3:
		await get_tree().create_timer(9.0, false).timeout
		_voices[0].speak("food_court/answer")
