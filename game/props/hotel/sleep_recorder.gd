class_name HotelSleepRecorder
extends HotelStory
## Dr. Quill's sessions on a wire recorder. The last one seems to have been
## made today.

const SESSIONS: Array[int] = [4, 4, 4, 4, 5]
const REELS: Array[Vector3] = [Vector3(-0.115, 0.158, -0.02), Vector3(0.115, 0.158, -0.02)]

var session := 0
var playing := false

var _voice: Voice
var _reels: Array[Node3D] = []
var _needle: Node3D
var _eye: MeshInstance3D
var _hiss: AudioStreamPlayer3D
var _label: Label3D
var _play: Interactable
var _line := 0


func _ready() -> void:
	for at: Vector3 in REELS:
		var reel := pivot(at)
		cylinder(0.072, 0.004, Vector3(0, 0.002, 0), "chrome", reel)
		cylinder(0.05, 0.016, Vector3(0, 0.012, 0), "#6a4a30 r0.35 m0.8", reel)
		cylinder(0.072, 0.003, Vector3(0, 0.022, 0), "chrome", reel)
		for i: int in 3:
			var hole := cylinder(0.016, 0.0032, Vector3(cos(TAU * i / 3.0) * 0.044, 0.0222, sin(TAU * i / 3.0) * 0.044), "marble_black", reel)
			hole.scale.y = 1.02
		cylinder(0.008, 0.02, Vector3(0, 0.03, 0), "hotel_brass", reel)
		_reels.append(reel)
	_needle = pivot(Vector3(0, 0.055, 0.1595))
	box(Vector3(0.002, 0.034, 0.001), Vector3(0, 0.017, 0), "#c02818 r0.5", _needle)
	_eye = ball(0.007, Vector3(0.17, 0.1, 0.157), "#ff5030 g2")
	_label = words("", 0.02, Vector3(0, 0.122, 0.1585), Color("e9cf94"), "typed")
	_play = handle("", Vector3(0.3, 0.1, 0.26), Vector3(-0.06, 0.18, 0.0), func(_by: Player) -> void:
		if playing:
			stop()
		else:
			start())
	handle("Next session", Vector3(0.12, 0.11, 0.12), Vector3(0.17, 0.08, 0.15), func(_by: Player) -> void: _next())
	_hiss = loop("loop_hotel_wire", Vector3(0, 0.1, 0.1), -24.0, 7.0)
	_voice = Voice.add_to(self, Vector3(0, 0.1, 0.15))
	_voice.said.connect(_on_said)
	begin_story()
	_show_kept()
	stop()


func _show_kept() -> void:
	session = count("session") % SESSIONS.size()
	_label.text = "SESSION %d" % (session + 1)


func start() -> void:
	playing = true
	_line = 0
	sound("button", Vector3(0, 0.12, 0.1), -14.0)
	_hiss.play()
	_play.prompt = "Stop the recording"
	_eye.show()
	set_process(true)
	_speak()


func stop() -> void:
	if playing:
		sound("button", Vector3(0, 0.12, 0.1), -14.0, 0.8)
		_voice.quiet()
	playing = false
	_hiss.stop()
	_play.prompt = "Play session %d" % (session + 1)
	_eye.hide()
	set_process(false)


func _next() -> void:
	stop()
	kept["session"] = (session + 1) % SESSIONS.size()
	_show_kept()
	_play.prompt = "Play session %d" % (session + 1)
	sound("hotel_wind", Vector3(0, 0.12, 0), -18.0, 1.6)
	for reel: Node3D in _reels:
		create_tween().tween_property(reel, "rotation:y", -TAU * 4.0, 1.1).as_relative()


func _left() -> void:
	stop()


func _speak() -> void:
	_voice.speak("hotel_stories/quill_%d_%d" % [session + 1, _line + 1])


func _on_said(_id: String) -> void:
	await pause(0.9)
	if not playing or _voice.is_speaking():
		return
	_line += 1
	if _line < SESSIONS[session]:
		_speak()
	else:
		tally("heard")
		stop()


func _process(delta: float) -> void:
	for i: int in 2:
		_reels[i].rotation.y += delta * (2.2 if i == 0 else 2.6)
	var loud := randf_range(0.2, 1.0) if _voice.is_speaking() else 0.08
	_needle.rotation.z = lerpf(_needle.rotation.z, 0.8 - 1.5 * loud, 8.0 * delta)
