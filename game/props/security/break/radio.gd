extends Prop
## The break room radio. Four stations and the space between them.

const STATIONS: Array[Array] = [
	["", "Off"], ["loop_hotel_radio_music", "A dance band, a long way off."], ["loop_hotel_radio_weather", "The weather, for somewhere else."],
	["loop_hotel_radio_numbers", "Numbers. One of them is 47."], ["loop_radio_static", "Nothing. The guards say this one is the best."],
]

var tuned := 0

var _speaker: AudioStreamPlayer3D
var _needle: MeshInstance3D
var _knob: Node3D
var _dial: MeshInstance3D


func _ready() -> void:
	remember()
	_dial = box(Vector3(0.16, 0.035, 0.002), Vector3(0.06, 0.155, 0.072), "#6a5030 r0.4")
	_needle = box(Vector3(0.003, 0.032, 0.002), Vector3(0, 0.155, 0.0745), "#a8482a r0.4")
	_knob = pivot(Vector3(0.11, 0.075, 0.075))
	cylinder(0.022, 0.02, Vector3.ZERO, "#cfc8ae r0.3", _knob).rotation.x = PI / 2.0
	box(Vector3(0.003, 0.018, 0.003), Vector3(0, 0.01, 0.011), "#15120f r0.3", _knob)
	handle("Turn the dial", Vector3(0.36, 0.24, 0.16), Vector3(0, 0.11, 0.01), func(_player: Player) -> void:
		tune((tuned + 1) % STATIONS.size())
		Captions.say(self, STATIONS[tuned][1])).name = "Dial"
	_speaker = loop("loop_radio_static", Vector3(-0.08, 0.1, 0.07), -14.0, 11.0)
	_show()


func capture() -> Variant:
	return tuned


func restore(state: Variant) -> void:
	tuned = clampi(int(state), 0, STATIONS.size() - 1)
	_show()


func tune(to: int) -> void:
	tuned = to
	sound("security_break_dial", _knob.position, -8.0)
	_show()


func _show() -> void:
	create_tween().tween_property(_knob, "rotation:z", 1.2 - tuned * 0.7, 0.2)
	_needle.position.x = -0.005 + tuned * 0.03
	(_dial.mesh as BoxMesh).material = Blocks.material("#e0a040 g1.2" if tuned > 0 else "#6a5030 r0.4")
	_speaker.stop()
	if tuned > 0:
		_speaker.stream = Sounds.stream(STATIONS[tuned][0])
		_speaker.volume_db = -22.0 if tuned == 4 else -14.0
		_speaker.play()
