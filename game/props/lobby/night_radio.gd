extends Prop
## The night guard's radio. One turn of the knob finds a station, the next loses it.

const HEARD: Array[String] = ["", "loop_radio_lonely", "loop_radio_static"]
const LOUDNESS: Array[float] = [-80.0, -12.0, -24.0]
const PROMPTS: Array[String] = ["Switch on the radio", "Turn the knob", "Switch off the radio"]

var tuned := 0

var _speaker: AudioStreamPlayer3D
var _knob: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	Blocks.light_from_probes(self)
	_speaker = loop("loop_radio_static", Vector3(0, 0.15, 0.09), -24.0, 12.0)
	_knob = cylinder(0.016, 0.024, Vector3(0.09, 0.04, 0.084), "#1c1512 r0.35")
	box(Vector3(0.003, 0.002, 0.012), Vector3(0, 0.0125, -0.008), "#d8d0bc r0.4", _knob)
	_knob.rotation.x = PI / 2.0
	_handle = handle("", Vector3(0.32, 0.26, 0.22), Vector3(0, 0.12, 0.02), func(_player: Player) -> void:
		tuned = (tuned + 1) % HEARD.size()
		sound("click", _knob.position, -12.0)
		_show())
	_show()


func capture() -> Variant:
	return tuned


func restore(state: Variant) -> void:
	tuned = clampi(int(state), 0, HEARD.size() - 1)
	_show()


func _show() -> void:
	_handle.prompt = PROMPTS[tuned]
	_knob.rotation.z = tuned * 0.9
	_speaker.stop()
	if tuned > 0:
		_speaker.stream = Sounds.stream(HEARD[tuned])
		_speaker.volume_db = LOUDNESS[tuned]
		_speaker.play()
