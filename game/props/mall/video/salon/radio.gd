extends "res://game/props/mall/video/shop.gd"
## The salon's radio. Three stations, one of them mostly weather.

const STATIONS: Array[Array] = [["OFF", ""], ["98.1", "loop_muzak"], ["102.6", "loop_mall_v_salon"], ["540", "loop_mall_v_static"]]

var playing := 0

var _sound: AudioStreamPlayer3D
var _voice: Voice
var _dial: Label3D
var _needle: MeshInstance3D
var _next_line := 0
var _left := 4.0


func _ready() -> void:
	remember()
	_dial = words("OFF", 0.024, Vector3(-0.09, 0.155, 0.058), Color(2.0, 1.1, 0.4), "terminal")
	_needle = box(Vector3(0.003, 0.03, 0.003), Vector3(0.02, 0.155, 0.058), "#ff5030 r0.4 g1")
	_sound = loop("loop_muzak", Vector3(0, 0.1, 0.05), -13.0, 13.0)
	_voice = Voice.add_to(self, Vector3(0, 0.1, 0.1), -6.0)
	_voice.earshot = 5.0
	handle("Change the station", Vector3(0.42, 0.24, 0.16), Vector3(0, 0.12, 0), func(_player: Player) -> void:
		sound("click", Vector3(0.15, 0.1, 0.05), -8.0)
		tune((playing + 1) % STATIONS.size()))


func capture() -> Variant:
	return playing


func restore(state: Variant) -> void:
	tune(int(state))


func tune(to: int) -> void:
	playing = to
	_dial.text = STATIONS[to][0]
	_needle.position.x = 0.02 + to * 0.04
	_sound.stop()
	_voice.quiet()
	_left = 3.0
	if to > 0:
		_sound.stream = Sounds.stream(STATIONS[to][1])
		_sound.play(randf() * 10.0)


func _process(delta: float) -> void:
	if playing != 3 or _voice.is_speaking() or not is_near(8.0):
		return
	_left -= delta
	if _left <= 0.0:
		_left = 5.0
		_voice.speak("mall_video/radio_%d" % (_next_line % 4 + 1))
		_next_line += 1
