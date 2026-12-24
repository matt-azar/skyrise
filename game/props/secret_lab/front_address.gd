class_name LabFrontAddress
extends Prop
## The public address system: a panel of four buttons, and the voice of the Annex
## in the airlock's and passages' horns (props in the group `lab_front_horns`).
## What happens elsewhere on the floor is announced once the player is back in them.

const GROUP := &"lab_front_address"
const BUTTONS: Array[String] = ["Sound the chime", "Speak to the building", "Play music", "Repeat the last announcement"]
const IDLE := 8
const FIRST := 25.0
const APART := 95.0

var is_music := false
var last := "pa_1"
## Lines that wait for the player to come back.
var waiting: Array[String] = []

var _ear: Node3D
var _voice: Voice
var _music: AudioStreamPlayer3D
var _klaxon: AudioStreamPlayer3D
var _caps: Array[MeshInstance3D] = []
var _until := FIRST
var _next := 0
var _is_alarm := false
var _chimes := 0


## Has the voice say a line from data/voices/lab_front.json now, after a chime if `chime`.
static func say(from: Node, id: String, chime := false) -> void:
	var system := from.get_tree().get_first_node_in_group(GROUP) as LabFrontAddress
	if system != null:
		system.announce(id, chime)


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	part(LabFrontKit.picture("address"), Vector3(0, 0, 0.081))
	for i: int in 4:
		var at := Vector3(-0.108 + i * 0.072, -0.018, 0.09)
		_caps.append(cylinder(0.017, 0.018, at, ["#e4dfcd r0.35", "#a81f6b r0.4", "#e4dfcd r0.35", "#e4dfcd r0.35"][i]))
		_caps[i].rotation.x = PI / 2.0
		handle(BUTTONS[i], Vector3(0.062, 0.09, 0.05), at, _press.bind(i))
	_ear = Node3D.new()
	_ear.top_level = true
	add_child(_ear)
	_voice = Voice.add_to(_ear, Vector3.ZERO, 0.0)
	_voice.earshot = 12.0
	_music = loop("loop_lab_front_music", Vector3.ZERO, -15.0, 20.0, _ear)
	_klaxon = loop("loop_lab_front_klaxon", Vector3.ZERO, -11.0, 30.0, _ear)
	var clock := Timer.new()
	clock.wait_time = 0.5
	clock.autostart = true
	clock.timeout.connect(_tick)
	add_child(clock)
	FloorManager.when_complete(_join)


func capture() -> Dictionary:
	return {"music": is_music, "next": _next}


func restore(state: Dictionary) -> void:
	_next = int(state.get("next", 0))
	_play_music(bool(state.get("music", false)))


func _join() -> void:
	_tick()
	var lab := SecretLab.of(self)
	if lab == null:
		return
	lab.news.connect(_on_news)
	lab.stamped.connect(func(_id: String) -> void:
		if lab.is_cleared():
			waiting.append("pa_cleared"))


func _on_news(what: StringName, about: Dictionary) -> void:
	match what:
		&"alarm":
			_is_alarm = bool(about.get("on", false))
			_klaxon.playing = _is_alarm
			_voice.quiet()
			waiting.clear()
			if _is_alarm:
				await get_tree().create_timer(3.0, false).timeout
				if _is_alarm:
					announce("pa_alarm_on")
			else:
				announce("pa_alarm_off")
		&"field":
			_later("pa_field" if bool(about.get("on", false)) else "pa_field_off", ["pa_field", "pa_field_off"])
		&"flight":
			_later("pa_away" if bool(about.get("away", false)) else "pa_back", ["pa_away", "pa_back"])
		&"signal":
			if bool(about.get("sent", false)):
				_later("pa_signal", ["pa_signal"])


## Keeps a line for when the player can hear it. It replaces older news of the same thing.
func _later(id: String, instead_of: Array) -> void:
	waiting.assign(waiting.filter(func(line: String) -> bool: return line not in instead_of))
	waiting.append(id)


## The airlock and both passages.
static func is_in_halls(player: Player, base: float) -> bool:
	var at := player.global_position
	if absf(at.y - base) > 2.0:
		return false
	return (at.z > -2.3 and at.z < 1.3 and absf(at.x) > 2.0) or (at.x > -9.5 and at.x < -4.5 and at.z >= 1.3 and at.z < 7.3)


func _tick() -> void:
	var player := LabFrontKit.player(self)
	if player == null:
		return
	var least := INF
	for horn: Node in get_tree().get_nodes_in_group(&"lab_front_horns"):
		var away := (horn as Node3D).global_position.distance_squared_to(player.global_position)
		if away < least:
			least = away
			_ear.global_position = (horn as Node3D).global_position
	var here := is_in_halls(player, global_position.y - position.y)
	if not here or player.station != null or _voice.is_speaking() or _is_alarm:
		return
	_until -= 0.5
	if not waiting.is_empty():
		announce(waiting.pop_front(), true)
	elif _until <= 0.0:
		_next += 1
		announce("pa_%d" % ((_next - 1) % IDLE + 1), true)


func announce(id: String, chime := false) -> void:
	_until = APART * randf_range(0.8, 1.4)
	last = id
	_chimes += 1
	var mine := _chimes
	_music.volume_db = -26.0
	if chime:
		Sounds.play(_ear, "lab_front_chime", Vector3.ZERO, -10.0)
		_voice.line = "" # Nothing is said over the chime.
		await get_tree().create_timer(1.9, false).timeout
		if mine != _chimes:
			return
	_voice.speak("lab_front/" + id)
	await _voice.said
	if mine == _chimes:
		_music.volume_db = -15.0


func _press(_player: Player, i: int) -> void:
	var push := create_tween()
	push.tween_property(_caps[i], "position:z", 0.083, 0.05)
	push.tween_property(_caps[i], "position:z", 0.09, 0.15)
	sound("lab_front_button", _caps[i].position, -8.0)
	match i:
		0:
			Sounds.play(_ear, "lab_front_chime", Vector3.ZERO, -6.0)
		1:
			_voice.quiet()
			Sounds.play(_ear, "lab_front_feedback", Vector3.ZERO, -12.0)
			Captions.say(self, "(Your breathing, on every speaker.)", 2.4)
			_chimes += 1
			var mine := _chimes
			await get_tree().create_timer(2.8, false).timeout
			if mine == _chimes:
				announce("pa_echo")
		2:
			_play_music(not is_music)
		3:
			announce(last)


func _play_music(now: bool) -> void:
	is_music = now
	_music.playing = now
	_caps[2].set_surface_override_material(0, Blocks.material("#ffb347 r0.35 g1.4") if now else null)
