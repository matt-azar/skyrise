extends HospitalConsultingProp
## Dr. Farrow's wire recorder. It starts by itself when a test begins, and speaks for
## him. Left alone, it plays his dictation.

const TAPES: Array[String] = ["tape_glasses", "tape_quill", "tape_liver", "tape_moss", "tape_lionel", "tape_chair"]
const LID := 0.14

var _voice: Voice
var _reels: Array[Node3D] = []
var _whir: AudioStreamPlayer3D
var _lamp: MeshInstance3D
var _play: Interactable
var _next := 0
var _is_dictating := false
var _was_done := false


func _ready() -> void:
	remember()
	add_to_group(VOICE)
	_voice = Voice.add_to(self, Vector3(0, 0.16, 0.1), 2.0)
	_voice.earshot = 18.0
	_voice.unit_size = 7.0
	_voice.max_distance = 40.0
	_voice.said.connect(_fell_silent)
	_whir = loop("loop_hospital_consulting_reels", Vector3(0, 0.16, 0), -24.0, 5.0)
	for side: int in 2:
		var reel := pivot(Vector3(-0.095 + side * 0.19, LID + 0.004, -0.045))
		var made := BowlingAssembly.new()
		made.cylinder(0.072, 0.004, Vector3(0, 0.002, 0), STEEL, Vector3.ZERO, 26)
		made.cylinder(0.046 if side == 0 else 0.058, 0.016, Vector3(0, 0.011, 0), "#6a3a20 r0.4 m0.3", Vector3.ZERO, 24)
		made.cylinder(0.072, 0.003, Vector3(0, 0.021, 0), STEEL, Vector3.ZERO, 26)
		for i: int in 3:
			made.cylinder(0.014, 0.0035, Vector3(sin(TAU * i / 3.0) * 0.045, 0.0213, cos(TAU * i / 3.0) * 0.045), "#2a2624 r0.6", Vector3.ZERO, 14)
		made.cylinder(0.009, 0.026, Vector3(0, 0.015, 0), BRASS, Vector3.ZERO, 12)
		part(made.build(), Vector3.ZERO, reel)
		_reels.append(reel)
	var deck := BowlingAssembly.new()
	deck.rounded(Vector3(0.05, 0.022, 0.03), 0.005, Vector3(0, LID + 0.011, 0.045), "#101112 r0.35")
	for i: int in 3:
		deck.rounded(Vector3(0.036, 0.014, 0.022), 0.004, Vector3(-0.12 + i * 0.045, LID + 0.007, 0.1), ["#ece9de r0.3", "#17307f r0.25", "#5a1a14 r0.35"][i])
	deck.cylinder(0.014, 0.016, Vector3(0.12, LID + 0.008, 0.09), "#101112 r0.35", Vector3.ZERO, 18)
	deck.text("DR. E. FARROW", 0.014, Vector3(-0.095, 0.075, 0.1415), "#e2c98c r0.5", "sign")
	part(deck.build(), Vector3.ZERO)
	_lamp = ball(0.006, Vector3(0.12, LID + 0.003, 0.045), "#3a1510 r0.3")
	set_process(false)
	_play = handle("Play Dr. Farrow's dictation", Vector3(0.4, 0.14, 0.3), Vector3(0, 0.18, 0), func(_player: Player) -> void:
		sound("radio_tape_clunk", Vector3(-0.1, LID, 0.1), -12.0, 1.2)
		if _voice.is_speaking():
			hush()
			return
		speak("hospital_consulting/" + TAPES[_next % TAPES.size()])
		_next += 1
		_is_dictating = true
		_play.prompt = "Stop the recorder")
	Hospital.listen_to(self, "loop_hospital_consulting_heard_line", "Everything he will say tomorrow, very small.")
	FloorManager.when_complete(func() -> void:
		var hospital := Hospital.of(self)
		if hospital != null:
			hospital.charted.connect(_on_charted)
			hospital.news.connect(_on_news))


## Says a line at once, whatever was being said.
func speak(line: String) -> void:
	_is_dictating = false
	_voice.speak(line)
	if not _whir.playing:
		_whir.play()
	_lamp.mesh.surface_set_material(0, Blocks.material("#ff5a30 r0.3 g2.5"))
	_play.prompt = "Stop the recorder"
	set_process(true)


func hush() -> void:
	if _voice.is_speaking():
		_voice.quiet()
	_fell_silent("")


func _fell_silent(_line: String) -> void:
	_whir.stop()
	set_process(false)
	_is_dictating = false
	_lamp.mesh.surface_set_material(0, Blocks.material("#3a1510 r0.3"))
	_play.prompt = "Play Dr. Farrow's dictation"


func _process(delta: float) -> void:
	_reels[0].rotation.y += delta * 2.6
	_reels[1].rotation.y += delta * 2.1


## Once all five of his tests are on the chart, he has something to say about it.
func _on_charted(_test: String) -> void:
	var hospital := Hospital.of(self)
	var done := 0
	for test: String in ["measure", "eyes", "hearing", "reflexes", "pressure"]:
		done += 1 if not hospital.result(test).is_empty() else 0
	if done < 5:
		_was_done = false
	elif not _was_done:
		_was_done = true
		await get_tree().create_timer(7.0, false).timeout
		if is_inside_tree():
			speak("hospital_consulting/all_done")
			hospital.remark("Took a lollipop, or was told to.")


func _on_news(what: StringName, _about: Dictionary) -> void:
	if what == &"consulting_glasses":
		speak("hospital_consulting/glasses_back")


func capture() -> Variant:
	return {"next": _next, "done": _was_done}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	_next = int(saved.get("next", 0))
	_was_done = bool(saved.get("done", false))
