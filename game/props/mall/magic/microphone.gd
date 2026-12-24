extends Prop
## Public address. Four announcements, a chime before each, and every storey
## hears them. One of them is for whoever is holding the microphone.

const Kit := preload("res://game/props/mall/magic/kit.gd")
const SAYINGS: Array[String] = ["found", "santa", "report", "closing"]

var _station: PropStation
var _voices: Array[Voice] = []
var _lamp: MeshInstance3D
var _busy := false


func _ready() -> void:
	var join := Kit.Join.new()
	join.rounded(Vector3(0.22, 0.05, 0.18), 0.012, Vector3(0, 0.025, 0), "#2a2c30 r0.4")
	join.tube([Vector3(0, 0.04, -0.03), Vector3(0, 0.2, -0.03), Vector3(0, 0.29, 0.02), Vector3(0, 0.31, 0.07)], 0.007, "chrome")
	join.ball(Vector3(0.045, 0.045, 0.055), Vector3(0, 0.313, 0.09), "#141416 r0.9")
	join.rounded(Vector3(0.05, 0.014, 0.03), 0.005, Vector3(0.05, 0.055, 0.05), "#e2bda4 r0.5")
	part(join.done(), Vector3.ZERO)
	_lamp = ball(0.009, Vector3(-0.07, 0.054, 0.05), "#401010 r0.3")
	for i: int in 2:
		var voice := Voice.add_to(self, Vector3.ZERO, 2.0)
		voice.name = "Hall%d" % i
		voice.set_as_top_level(true)
		voice.earshot = 80.0
		voice.max_distance = 70.0
		voice.unit_size = 9.0
		_voices.append(voice)
	_station = station("Speak to the mall", "", Vector3(0.34, 0.42, 0.3), Vector3(0, 0.2, 0.05), Vector3(0, 0.6, 0.66), Vector3(0, 0.2, -0.2))
	_station.began.connect(func() -> void:
		_station.say_hint("[Esc]  Let go of the button")
		Captions.offer(self, ["We have found something of yours.", "Santa is in the building.", "Will whoever has the microphone...", "We are closing."]))
	_station.finished.connect(func() -> void:
		if is_inside_tree():
			Captions.offer(self, []))
	_station.pressed.connect(func(event: InputEvent) -> void:
		var which := Captions.picked(event)
		if which >= 0 and which < SAYINGS.size() and not _busy:
			_say(SAYINGS[which]))


func _say(id: String) -> void:
	_busy = true
	var floors := FloorManager.containing(self)
	var origin := floors.floor_root.global_position if floors != null else Vector3.ZERO
	_lamp.mesh = Shapes.sphere(Vector3.ONE * 0.018, Blocks.material("#ff3020 g3"))
	for i: int in 2: # Hung over the atrium, high and low.
		_voices[i].global_position = origin + Vector3(0, 5.5 + i * 7.0, 8.4)
	Sounds.play(_voices[1], "mall_magic_chime", Vector3.ZERO, -2.0)
	await get_tree().create_timer(2.2, false).timeout
	_voices[1].speak("mall_magic/" + id)
	await _voices[1].said
	_lamp.mesh = Shapes.sphere(Vector3.ONE * 0.018, Blocks.material("#401010 r0.3"))
	_busy = false
	fact("mall_announcement:" + id)
	if id == "report":
		await get_tree().create_timer(3.0, false).timeout
		get_tree().call_group(&"mall_magic_phone", &"start_ringing")
