extends Prop
## The break room radio. Turning the knob goes round the stations.

const STATIONS: Array[String] = ["", "loop_hotel_radio_music", "loop_hotel_radio_weather", "loop_hotel_static", "loop_hotel_radio_numbers"]
const SAYS: Array[String] = ["", "A dance band.", "The weather. Rain until Friday.", "Static.", "A voice reading numbers."]

var tuned := 0

var _speaker: AudioStreamPlayer3D
var _knob: MeshInstance3D


func _ready() -> void:
	remember()
	_speaker = loop("loop_hotel_static", Vector3(0, 0.15, 0.1), -10.0, 13.0)
	_knob = cylinder(0.018, 0.026, Vector3(0.099, 0.044, 0.09), "#1c1512 r0.35")
	box(Vector3(0.003, 0.002, 0.014), Vector3(0, 0.0135, -0.009), "#d8d0bc r0.4", _knob)
	_knob.rotation.x = PI / 2.0
	handle("Turn the radio's knob", Vector3(0.36, 0.3, 0.26), Vector3(0, 0.13, 0.03), func(_player: Player) -> void:
		tuned = (tuned + 1) % STATIONS.size()
		sound("click", Vector3(0.09, 0.05, 0.1), -12.0)
		_play()
		if tuned > 0:
			Captions.say(self, SAYS[tuned]))
	Basement.of(self).power_changed.connect(func(_on: bool) -> void: _play())


func capture() -> Variant:
	return tuned


func restore(state: Variant) -> void:
	tuned = int(state)
	_play()


func _play() -> void:
	_knob.rotation.z = tuned * 0.9
	_speaker.stop()
	if tuned > 0 and Basement.of(self).power():
		_speaker.stream = Sounds.stream(STATIONS[tuned])
		_speaker.play()
