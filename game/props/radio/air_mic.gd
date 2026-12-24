extends Prop
## The announcer's microphone on its spring arm. Stop at it to say something,
## which only counts if the MIC channel is on.

const VOICE := "radio_mic/"
const ARM_AT := Vector3(-0.2, 0.3, -0.18)
const AWAY := 0.0
const CLOSE := 0.6 # The arm's turn when somebody is speaking.
const DRY: Array[String] = [
	"The MIC light is off. You told the furniture.",
	"Nobody heard that. The switch is right there.",
	"Beautifully put. Not broadcast, but beautifully put.",
]
const LINES: Array[Array] = [
	["The station's name.", ["station_id_1", "station_id_2"]],
	["The time.", []],
	["The weather.", ["weather_1", "weather_2"]],
	["Dedicate the next record.", ["dedicate_1", "dedicate_2"]],
	["Sign off.", ["signoff_1", "signoff_2"]],
	["\"Is anyone there?\"", ["anyone_1", "anyone_2", "anyone_3"]],
]
const TIME := 1
const DEDICATE := 3
const ANYONE := 5

var said: Dictionary = {}

var _station: PropStation
var _swing: Node3D
var _lens: MeshInstance3D
var _asked := 0
var _dry := 0
var _air: RadioAir


func _ready() -> void:
	remember()
	_build()
	_station = station("Speak into the microphone", "", Vector3(0.26, 0.34, 0.3), Vector3(-0.02, 0.4, 0.2), Vector3(0.62, 0.64, 0.95), Vector3(0.56, 0.36, -0.6))
	_station.began.connect(_open)
	_station.finished.connect(_close)
	_station.pressed.connect(_on_pressed)
	FloorManager.when_complete(_connect)


func _connect() -> void:
	_air = RadioAir.on(self)
	if _air != null:
		_air.desk_changed.connect(_show)
		_show()


func _build() -> void:
	_swing = pivot(Vector3(ARM_AT.x, 0, ARM_AT.z))
	# Two spring arms up from the post, then the microphone hangs in its cradle.
	tube([Vector3(0, 0.12, 0), Vector3(0.02, 0.5, -0.06)], 0.008, "#2c2a28 r0.4 m0.6", _swing)
	tube([Vector3(0.022, 0.13, 0), Vector3(0.042, 0.5, -0.06)], 0.0035, "chrome", _swing)
	cylinder(0.018, 0.05, Vector3(0.025, 0.5, -0.06), "#b8532a r0.4", _swing).rotation.z = PI / 2.0
	tube([Vector3(0.03, 0.5, -0.06), Vector3(0.18, 0.62, 0.36)], 0.008, "#2c2a28 r0.4 m0.6", _swing)
	tube([Vector3(0.03, 0.522, -0.06), Vector3(0.18, 0.64, 0.34)], 0.0035, "chrome", _swing)
	tube([Vector3(0.18, 0.62, 0.36), Vector3(0.18, 0.55, 0.38)], 0.005, "chrome", _swing)
	tube([Vector3(0.03, 0.49, -0.055), Vector3(0.1, 0.52, 0.16), Vector3(0.175, 0.59, 0.35), Vector3(0.18, 0.5, 0.35), Vector3(0.18, 0.46, 0.375)], 0.0035, "#17130f r0.7", _swing)
	var head := pivot(Vector3(0.18, 0.45, 0.385), _swing)
	head.rotation.x = 0.25
	lathe([Vector2(0, -0.1), Vector2(0.024, -0.1), Vector2(0.031, -0.085), Vector2(0.031, 0.0), Vector2(0.034, 0.004), Vector2(0.034, 0.012), Vector2(0.031, 0.016)],
			Vector3.ZERO, "#c9b48a r0.35 m0.7", head)
	lathe([Vector2(0.033, 0.014), Vector2(0.036, 0.03), Vector2(0.036, 0.066), Vector2(0.028, 0.086), Vector2(0.012, 0.096), Vector2(0, 0.098)],
			Vector3.ZERO, "#1c1a18 r0.95", head)
	for i: int in 4:
		var turn := TAU * (i + 0.5) / 4.0
		tube([Vector3(cos(turn) * 0.033, -0.03, sin(turn) * 0.033), Vector3(cos(turn) * 0.056, 0.0, sin(turn) * 0.056)], 0.0016, "#17130f r0.7", head)
	part(_ring_mesh(0.058, 0.0045), Vector3(0, 0.0, 0), head)
	_lens = ball(0.006, Vector3(0, -0.05, 0.031), "#4a1410 r0.3", head)
	words("108.3", 0.017, Vector3(0, -0.026, 0.0318), Color("#7a2c14"), "round", head)


static func _ring_mesh(radius: float, thick: float) -> ArrayMesh:
	var path := PackedVector3Array()
	for i: int in 25:
		path.append(Vector3(cos(TAU * i / 24.0) * radius, 0, sin(TAU * i / 24.0) * radius))
	return Shapes.tube(path, thick, Blocks.material("#2c2a28 r0.4 m0.6"), 7)


func _open() -> void:
	sound("radio_ctl_spring", ARM_AT, -14.0)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_swing, "rotation:y", CLOSE, 0.6)
	_show()
	_ask()


func _close() -> void:
	if not is_inside_tree():
		return
	Captions.offer(self, [])
	create_tween().set_trans(Tween.TRANS_CUBIC).tween_property(_swing, "rotation:y", AWAY, 0.8)


func _ask() -> void:
	var answers: Array[String] = []
	for line: Array in LINES:
		answers.append(line[0])
	var held := Hands.carried(self)
	if _can_read(held):
		answers.append("Read the %s." % held.title.to_lower())
	Captions.offer(self, answers)


func _show() -> void:
	var on := _air != null and _air.is_open(RadioAir.Channel.MIC)
	_lens.set_surface_override_material(0, Blocks.material("#ff3020 g4" if on else "#4a1410 r0.3"))
	_station.say_hint("[1] - [6]  Speak   [Space]  " + ("Microphone off" if _air != null and _air.switches[RadioAir.Channel.MIC] else "Microphone on"))


func _on_pressed(event: InputEvent) -> void:
	if _air == null:
		return
	if event.is_action_pressed(&"fire"):
		_air.set_switch(RadioAir.Channel.MIC, not _air.switches[RadioAir.Channel.MIC])
		sound("radio_ctl_button", Vector3.ZERO, -6.0)
		return
	var which := Captions.picked(event)
	if which < 0 or _air.voice(RadioAir.Channel.MIC).is_speaking():
		return
	if which < LINES.size():
		speak(which)
	elif which == LINES.size() and _can_read(Hands.carried(self)):
		_read_bulletin(Hands.carried(self))


## Says one of LINES, a different way each time.
func speak(which: int) -> void:
	var line := "time_" + spoken_time(Time.get_time_dict_from_system()) if which == TIME else ""
	if line.is_empty():
		var ways: Array = LINES[which][1]
		var turn := int(said.get(str(which), 0))
		line = ways[turn % ways.size()]
		said[str(which)] = turn + 1
	await _broadcast(VOICE + line, &"voice")
	if not is_inside_tree() or not _air.is_open(RadioAir.Channel.MIC):
		return
	if which == DEDICATE:
		Facts.put("radio.dedicated", line)
	elif which == ANYONE:
		_asked += 1
		if _asked >= 3:
			_answer()


## Wire bulletins, and pages typed in the newsroom.
func _can_read(held: Held) -> bool:
	return held != null and (String(held.id).begins_with("bulletin:") or held.id == &"page:typed")


func _read_bulletin(held: Held) -> void:
	var line := String(held.data.get("line", ""))
	if line.is_empty() or Voice.text_of(line).is_empty():
		Captions.say(self, String(held.data.get("text", "The page is blank. You read it anyway.")))
		return
	await _broadcast(line, &"bulletin")


## Speaks, and points out afterward if nobody could have heard.
func _broadcast(line: String, kind: StringName) -> void:
	Captions.offer(self, [])
	var voice := _air.say(RadioAir.Channel.MIC, line, kind, to_global(Vector3(0, 0.45, 0.2)))
	await voice.said
	if not is_inside_tree():
		return
	if not _air.is_open(RadioAir.Channel.MIC):
		Captions.say(self, DRY[_dry % DRY.size()])
		_dry += 1
	if _station.in_use():
		_ask()


## After the third time of asking.
func _answer() -> void:
	var line := "ivy_yes" if not Facts.has("radio.answered") else "ivy_near"
	Facts.put("radio.answered", true)
	await get_tree().create_timer(3.5, false).timeout
	if is_inside_tree() and not _air.voice(RadioAir.Channel.MIC).is_speaking():
		_asked = 0
		_air.say(RadioAir.Channel.MIC, VOICE + line, &"voice", to_global(Vector3(0, 0.45, 0.2)))


## The recording for a time of day: the hour on a 12-hour clock, then which
## part of it.
static func spoken_time(now: Dictionary) -> String:
	var part_of := 3
	for i: int in 3:
		if int(now.minute) < [8, 23, 38][i]:
			part_of = i
			break
	return "%d_%d" % [int(now.hour) % 12, part_of]


func capture() -> Variant:
	return said


func restore(state: Variant) -> void:
	said = state
