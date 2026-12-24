class_name LullBoothWire
extends Prop
## A wire recorder in its case. Four spools were left with it. The fifth is blank, and
## keeps whatever the player tells it, with every hesitation.

const CASE := Vector3(-0.1, 0.858, 0.0)
const LONGEST := 90
const MORE: Array[String] = ["Say something into it", "Let it listen to the room"]

## The player's own wire: the words, and the second each letter came.
var memo := ""
var times: Array[float] = []

var _wires: Array = []
var _spools: Array[Node3D] = []
var _bulb: MeshInstance3D
var _voice: Voice
var _hum: AudioStreamPlayer3D
var _station: PropStation
var _typing := false
var _typed := ""
var _taken: Array[float] = []
var _clock := 0.0
var _turning := false
var _playing := -1 # The next letter of the memo to be heard.
var _busy_until := -1.0


func _ready() -> void:
	remember()
	_wires = Building.read_json("res://data/jazz_club/booth.json").wires
	for i: int in 2:
		var spool := pivot(CASE + Vector3(-0.09 + i * 0.18, 0.0, -0.035))
		lathe([Vector2(0.066, 0), Vector2(0.067, 0.003), Vector2(0.03, 0.005), Vector2(0.03, 0.02), Vector2(0.067, 0.022), Vector2(0.066, 0.025), Vector2(0, 0.025)], Vector3.ZERO, "#c9c8c4 r0.25 m1", spool)
		cylinder(0.048 - i * 0.012, 0.014, Vector3(0, 0.013, 0), "#a56a45 r0.3 m0.9", spool)
		for j: int in 3:
			cylinder(0.01, 0.002, Vector3(cos(TAU * j / 3.0) * 0.046, 0.0255, sin(TAU * j / 3.0) * 0.046), "#17130f r0.4", spool)
		_spools.append(spool)
	rounded(Vector3(0.05, 0.026, 0.05), 0.006, CASE + Vector3(0, 0.013, 0.02), "#17130f r0.24") # The head.
	for i: int in 3:
		rounded(Vector3(0.036, 0.014, 0.026), 0.004, CASE + Vector3(-0.05 + i * 0.05, 0.008, 0.105), ["#e6dabd r0.5", "#d9694f r0.4", "#e6dabd r0.5"][i])
	_bulb = ball(0.007, CASE + Vector3(0.12, 0.006, 0.1), "#3a1410 r0.3")
	# A little microphone, lying on the table.
	rounded(Vector3(0.05, 0.02, 0.075), 0.008, Vector3(0.24, 0.741, 0.12), "#c9c8c4 r0.3 m1")
	rounded(Vector3(0.04, 0.006, 0.045), 0.003, Vector3(0.24, 0.752, 0.11), "#17130f r0.5")
	tube([Vector3(0.24, 0.738, 0.15), Vector3(0.18, 0.734, 0.19), Vector3(0.12, 0.736, 0.17), Vector3(0.1, 0.8, 0.152)], 0.003, "#1a1714 r0.8")
	_voice = Voice.add_to(self, CASE)
	_hum = loop("loop_jazz_booth_wire", CASE, -18.0, 6.0)
	_station = station("Use the wire recorder", "", Vector3(0.44, 0.16, 0.32), CASE + Vector3(0, 0.0, 0), CASE + Vector3(0, 0.5, 0.42), CASE)
	_station.began.connect(_offer)
	_station.finished.connect(_stop)
	_station.pressed.connect(_on_pressed)
	set_process(false)


func capture() -> Variant:
	return {"memo": memo, "times": times}


func restore(state: Variant) -> void:
	memo = String((state as Dictionary).get("memo", ""))
	times.assign((state as Dictionary).get("times", []))


func titles() -> Array[String]:
	var made: Array[String] = []
	for wire: Dictionary in _wires:
		made.append("Play “%s”" % wire.title)
	made.append("Play your own" if not memo.is_empty() else "Play the blank one")
	made.append_array(MORE)
	return made


func _offer() -> void:
	if not _station.in_use():
		return
	_turn(false)
	Captions.offer(self, titles())
	_station.say_hint("[1] to [%d]  Choose   [Q]  Switch off" % (_wires.size() + 1 + MORE.size()))


func _turn(now: bool) -> void:
	_turning = now
	set_process(now)
	if now:
		_hum.play()
	else:
		_hum.stop()


func _stop() -> void:
	_typing = false
	_playing = -1
	_busy_until = -1.0
	_voice.quiet()
	set_process(false)
	if is_inside_tree() and not is_queued_for_deletion():
		_turn(false)
		_light(false)
		Captions.offer(self, [])


func _light(on: bool) -> void:
	_bulb.set_surface_override_material(0, Blocks.material("#ff4a30 r0.3 g2.6" if on else "#3a1410 r0.3"))


func _on_pressed(event: InputEvent) -> void:
	if _typing:
		_type(event)
		return
	if event.is_action_pressed(&"extra"):
		_station.leave()
		return
	var picked := Captions.picked(event)
	if picked >= 0 and not _turning:
		choose(picked)


func choose(which: int) -> void:
	if which >= _wires.size() + 1 + MORE.size():
		return
	Captions.offer(self, [])
	sound("jazz_booth_switch", CASE, -12.0, 1.2)
	_turn(true)
	_clock = 0.0
	_station.say_hint("[Q]  Switch off")
	if which < _wires.size():
		_voice.speak("jazz_booth/" + String(_wires[which].say))
		_busy_until = INF
	elif which == _wires.size():
		if memo.is_empty():
			Captions.say(self, "(Wire. Then more wire. It is waiting for you.)", 4.0)
			_busy_until = 4.0
		else:
			_playing = 0
	elif which == _wires.size() + 1:
		_typing = true
		_typed = ""
		_taken = []
		_light(true)
		_station.say_hint("Speak by typing.   [Enter]  Stop recording")
		Captions.say(self, "(The red lamp is on. The wire is turning.)", 60.0)
	else:
		_light(true)
		var band := LullBand.of(self)
		var on := band != null and band.playing
		Captions.say(self, "(It listens. The band comes through the glass, small and exact.)" if on else "(It listens. A quiet room, and somebody near the microphone being quiet in it.)", 5.0)
		record("(%s, through a window.)" % LullBooth.tune_title(self, band.tune) if on else "(A quiet room. A chair. Somebody nearly says something.)", [])
		_busy_until = 5.0


## Keeps a memo. `at` has the second each letter came, or is empty for an even pace.
func record(text: String, at: Array[float]) -> void:
	memo = text
	times = at
	while times.size() < memo.length():
		times.append((times[-1] if not times.is_empty() else 0.4) + 0.07)
	fact("jazz_booth_memo")


func _type(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	get_viewport().set_input_as_handled()
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_typing = false
		_light(false)
		if not _typed.strip_edges().is_empty():
			record(_typed, _taken)
			Captions.say(self, "(Got it. It winds back.)", 2.0)
		else:
			Captions.say(self, "(You breathe in. You think better of it.)", 2.5)
		_offer()
		return
	if key.keycode == KEY_BACKSPACE:
		_typed = _typed.left(-1)
		_taken.resize(_typed.length())
	elif key.unicode >= 32 and _typed.length() < LONGEST:
		_typed += char(key.unicode)
		_taken.append(minf(_clock, (_taken[-1] if not _taken.is_empty() else 0.0) + 2.0)) # No pause is longer than two seconds.
		_clock = _taken[-1]
	Captions.say(self, _typed, 60.0)


func _process(delta: float) -> void:
	_clock += delta
	_spools[0].rotation.y -= delta * 2.4
	_spools[1].rotation.y -= delta * 3.1
	if _typing:
		return
	if _playing >= 0:
		while _playing < memo.length() and _clock >= times[_playing] - times[0] + 0.6:
			_playing += 1
			if memo[_playing - 1] != " " and _playing % 2 == 0:
				sound("jazz_booth_mumble", CASE, -9.0, 0.85 + 0.035 * (memo.unicode_at(_playing - 1) % 12))
			Captions.say(self, memo.left(_playing), 4.0)
		if _playing >= memo.length():
			_playing = -1
			_busy_until = _clock + 1.6
		return
	if _busy_until == INF:
		if not _voice.is_speaking():
			_busy_until = _clock + 0.8
	elif _busy_until >= 0.0 and _clock > _busy_until:
		_busy_until = -1.0
		_light(false)
		_offer()
