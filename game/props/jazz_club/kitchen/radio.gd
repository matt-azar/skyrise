class_name LullKitchenRadio
extends Prop
## A small wireless on the shelf: a dance band, then talk, then off.

const LINES: Array[String] = ["radio_weather", "radio_time", "radio_recipe", "radio_dedication"]

enum { OFF, MUSIC, TALK }

var mode := OFF

var _music: AudioStreamPlayer3D
var _hiss: AudioStreamPlayer3D
var _voice: Voice
var _dial: MeshInstance3D
var _knob: Node3D
var _next := 0


func _ready() -> void:
	remember()
	_dial = part(PenthouseLarder.disc(0.045, 0.006, "#ffdca0 r0.4 g1.2"), Vector3(0.075, 0.1, 0.082))
	_dial.rotation.x = PI / 2.0
	for i: int in 9:
		var way := Vector2.from_angle(PI * (0.1 + 0.8 * i / 8.0))
		box(Vector3(0.0018, 0.009, 0.001), Vector3(0.075 + way.x * 0.036, 0.1 + way.y * 0.036, 0.0856), "#2a1a12 r0.8").rotation.z = way.angle() - PI / 2.0
	_knob = pivot(Vector3(0.075, 0.1, 0.086))
	box(Vector3(0.0028, 0.036, 0.002), Vector3(0, 0.016, 0), "#c02a18 r0.5", _knob)
	cylinder(0.012, 0.016, Vector3(0, 0, 0.006), "#d9694f r0.35", _knob).rotation.x = PI / 2.0
	_music = loop("loop_hotel_dance_band", Vector3(0, 0.1, 0.1), -13.0, 12.0)
	_hiss = loop("loop_hotel_static", Vector3(0, 0.1, 0.1), -28.0, 8.0)
	_voice = Voice.add_to(self, Vector3(0, 0.1, 0.1), -8.0)
	_voice.earshot = 6.0
	_voice.said.connect(func(_id: String) -> void:
		await get_tree().create_timer(4.0, false).timeout
		if is_inside_tree() and mode == TALK and not _voice.is_speaking():
			_read_out())
	handle("Turn the radio knob", Vector3(0.32, 0.22, 0.18), Vector3(0, 0.1, 0.03), func(_player: Player) -> void:
		sound("switch", Vector3(0, 0.1, 0.1), -14.0, 1.1)
		tune((mode + 1) % 3))
	Blocks.light_from_probes(self)
	tune(OFF)


func tune(to: int) -> void:
	mode = to
	_dial.visible = mode != OFF
	_knob.rotation.z = [1.2, 0.4, -0.7][mode]
	if _voice.is_speaking():
		_voice.quiet()
	_music.stop()
	_hiss.stop()
	if mode != OFF:
		_hiss.play()
	if mode == MUSIC:
		_music.play()
	elif mode == TALK:
		_read_out()


func _read_out() -> void:
	_voice.speak("jazz_kitchen/" + LINES[_next])
	_next = (_next + 1) % LINES.size()


func capture() -> Variant:
	return mode


func restore(state: Variant) -> void:
	tune(int(state))
