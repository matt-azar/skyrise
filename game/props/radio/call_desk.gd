class_name RadioCallDesk
extends Prop
## The call-in line. People ring about what is on the air, and sometimes for no
## reason. If the desk has PHONE open, everyone hears them; if not, only the
## headset does.
##
## Lines 1 to 3 ring. Line 4 is not connected.

enum Lamp {OFF, RINGING, TALKING, HELD}

const LINES := 4
const FOUR := RadioCallers.FOUR
const HEADSET_AT := Vector3(-0.03, 0.8, 0.06)
const FACE := Vector3(0.0, 0.82, -0.02) ## The middle of the phone's sloping top.
const TILT := 0.36
const DRAWER_AT := Vector3(0.49, 0.61, 0.318)
const LOOKS: Dictionary[Lamp, String] = {
	Lamp.OFF: "#8d7c5a r0.35", Lamp.RINGING: "#ffb04a g2.6", Lamp.TALKING: "#ffd27a g1.8", Lamp.HELD: "#ff9a3a g1.6",
}
const COLD := "#dfeaff g2.0"
const BLINK := 0.3
## Blinks a line rings, and waits on hold, before they give up.
const RING_BLINKS := 100
const HOLD_BLINKS := 500
const HANDSET_DB := -1.0

var callers := RadioCallers.new()
## One for each line: {"lamp", "caller", "node", "blinks"}.
var lines: Array[Dictionary] = []
## The line being talked on, or -1.
var active := -1
var lamp_on := true
var recording := true
## Voice lines of the last call, for playing back. Empty strings are gaps.
var tape: Array[String] = []

var drawer_open := false

var _air: RadioAir
var _station: PropStation
var _handset: Voice
var _buttons: Array[MeshInstance3D] = []
var _headset: Node3D
var _light: OmniLight3D
var _bulb: MeshInstance3D
var _lamp_handle: Interactable
var _reels: Array[Node3D] = []
var _tape_lamp: MeshInstance3D
var _tape_handle: Interactable
var _log: Document
var _voucher: Document
var _drawer: Node3D
var _drawer_handle: Interactable
var _music: AudioStreamPlayer3D
var _clock: Timer # Blinks the lamps.
var _ring: Timer # Brings the next call.
var _beat: Timer # The pause before the next step of a conversation.
var _step := Callable()
var _queue: Array[String] = []
var _speaking := ""
var _choices: Array = []
var _topic := ""
var _blink := 0
var _playing_back := false


func _ready() -> void:
	remember()
	for line: int in LINES:
		lines.append({"lamp": Lamp.OFF, "caller": {}, "node": "", "blinks": 0})
	_build_phone()
	_build_tape()
	_build_lamp()
	_build_papers()
	_build_drawer()
	_handset = Voice.add_to(self, HEADSET_AT, HANDSET_DB)
	_handset.unit_size = 1.2
	_handset.max_distance = 7.0
	_handset.earshot = 3.5
	_handset.said.connect(_on_said)
	_music = loop("loop_radio_hold", HEADSET_AT, -16.0, 6.0)
	_station = station("Answer the phones", "", Vector3(0.36, 0.2, 0.34), Vector3(0, 0.84, 0.0),
			Vector3(0.03, 1.12, 0.3), Vector3(0.03, 0.805, -0.04))
	_station.field_of_view = 48.0
	_station.event_name = &"device_used"
	_station.began.connect(_sit_down)
	_station.finished.connect(_step_away)
	_station.pressed.connect(_on_pressed)
	_clock = _timer(BLINK, false, _tick)
	_ring = _timer(20.0, true, _bring_call)
	_beat = _timer(1.0, true, _take_step)
	_clock.start()
	_ring.start(randf_range(12.0, 22.0))
	_show_reels()
	FloorManager.when_complete(_find_air)


func on_air() -> bool:
	return _air != null and active != FOUR and _air.is_open(RadioAir.Channel.PHONE)


func is_ringing(line: int) -> bool:
	return lines[line].lamp == Lamp.RINGING


## Lights a line with a caller on it. Tests and other props may call it.
func ring(line: int, id: String) -> void:
	lines[line] = {"lamp": Lamp.RINGING, "caller": callers.find(id), "node": "start", "blinks": 0}
	_show_lamps()


## Presses a line's button.
func pick_up(line: int) -> void:
	if active >= 0:
		return
	_stop_tape()
	if line == FOUR and lines[line].lamp == Lamp.OFF and _four_answers():
		ring(line, String(callers.on_four().id))
	sound("radio_phone_pick", HEADSET_AT, -6.0)
	var picked: Dictionary = lines[line]
	if picked.lamp == Lamp.OFF:
		_dead_line(line)
		return
	var resumed: bool = picked.lamp == Lamp.HELD
	active = line
	picked.lamp = Lamp.TALKING
	picked.blinks = 0
	if not resumed:
		tape.clear()
	_show_all()
	if not resumed:
		_after(0.7, _enter.bind(String(picked.node)))
	elif (picked.caller as Dictionary).has("held"):
		_queue.assign([String(picked.caller.held)])
		_after(0.5, _speak_next)
	else:
		_after(0.5, _offer)


func hold() -> void:
	if active < 0 or active == FOUR: # Nobody puts line 4 on hold.
		return
	sound("radio_phone_pick", HEADSET_AT, -10.0, 1.2)
	lines[active].lamp = Lamp.HELD
	lines[active].blinks = 0
	_let_go()


## Ends the call. They call back another time, unless they had finished.
func hang_up() -> void:
	if active < 0:
		return
	sound("radio_phone_down", HEADSET_AT, -6.0)
	_close(false)


func set_lamp(now: bool) -> void:
	lamp_on = now
	_light.visible = now
	_bulb.material_override = Blocks.material("#ffd9a0 g2.2" if now else "#d8c8a4 r0.4")
	_lamp_handle.prompt = "Lamp " + ("off" if now else "on")


## Runs the last call again from the tape.
func play_back() -> void:
	if _playing_back:
		_stop_tape()
		return
	if active >= 0:
		return
	sound("click", Vector3(-0.47, 0.85, 0), -8.0)
	if tape.is_empty():
		Captions.say(self, "(Nothing on it but the room.)")
		return
	_playing_back = true
	_queue.assign(tape)
	_show_reels()
	_after(0.8, _play_next)


func capture() -> Variant:
	return {"callers": callers.capture(), "lamp": lamp_on, "tape": tape, "drawer": drawer_open}


func restore(state: Variant) -> void:
	callers.restore(state.get("callers", {}))
	tape.assign(state.get("tape", []))
	set_lamp(bool(state.get("lamp", true)))
	_slide_drawer(bool(state.get("drawer", false)), true)
	_update_log()


func _process(delta: float) -> void:
	for reel: Node3D in _reels:
		reel.rotate_y(-delta * 1.6)


func _find_air() -> void:
	_air = RadioAir.on(self)
	if _air != null:
		_air.aired.connect(_on_aired)
		_air.voice(RadioAir.Channel.PHONE).said.connect(_on_said)
		_air.desk_changed.connect(_show_music)


func _exit_tree() -> void:
	if _air != null and is_instance_valid(_air) and _air.is_inside_tree() and (active >= 0 or _music_on_air()):
		_air.stop(RadioAir.Channel.PHONE)


# Calls coming in

func _on_aired(kind: StringName, id: String) -> void:
	if kind == &"call":
		return
	_topic = RadioCallers.topic_of(kind, id)
	# People need a moment to find the phone.
	if _free_line() >= 0 and (_ring.is_stopped() or _ring.time_left > 12.0):
		_ring.start(randf_range(5.0, 11.0))


func _bring_call() -> void:
	_ring.start(randf_range(20.0, 40.0))
	if callers.four_is_due() and lines[FOUR].lamp == Lamp.OFF and active < 0:
		ring(FOUR, String(callers.on_four().id))
		return
	var line := _free_line()
	var ringing := lines.filter(func(one: Dictionary) -> bool: return one.lamp == Lamp.RINGING).size()
	if line < 0 or ringing >= 2:
		return
	var busy: Array[String] = []
	for one: Dictionary in lines:
		if not (one.caller as Dictionary).is_empty():
			busy.append(one.caller.id)
	var caller := callers.next(_topic, busy)
	_topic = ""
	if not caller.is_empty():
		ring(line, String(caller.id))


func _free_line() -> int:
	var free: Array[int] = []
	for line: int in FOUR:
		if lines[line].lamp == Lamp.OFF:
			free.append(line)
	return free.pick_random() if not free.is_empty() else -1


## Blinks the lamps, rings, and lets people get tired of waiting.
func _tick() -> void:
	_blink += 1
	var waiting := false
	for line: int in LINES:
		var one: Dictionary = lines[line]
		if one.lamp != Lamp.RINGING and one.lamp != Lamp.HELD:
			continue
		waiting = true
		one.blinks += 1
		if one.lamp == Lamp.RINGING:
			if one.blinks % 10 == 1 and active < 0:
				sound("radio_phone_ring", FACE, -22.0 if line == FOUR else -15.0, 0.84 if line == FOUR else 1.0 + line * 0.03)
			if one.blinks > RING_BLINKS:
				_clear(line)
		elif one.blinks > HOLD_BLINKS:
			callers.close(one.caller, line, "", false)
			_clear(line)
			_update_log()
			_show_music()
	if waiting:
		_show_lamps()


func _clear(line: int) -> void:
	lines[line] = {"lamp": Lamp.OFF, "caller": {}, "node": "", "blinks": 0}
	_show_lamps()
	_show_hint()


# Talking

func _dead_line(line: int) -> void:
	if line == FOUR:
		sound("radio_phone_four", HEADSET_AT, -8.0)
		Captions.say(self, "(No tone. Not even the sound of no tone.)", 4.0)
	else:
		sound("radio_phone_tone", HEADSET_AT, -16.0)
		Captions.say(self, "(Just the tone.)", 1.8)


## With the transmitter off, or once she has called, line 4 is always there.
func _four_answers() -> bool:
	return callers.four_calls > 0 or _is_so("dark")


func _enter(id: String) -> void:
	if active < 0:
		return
	lines[active].node = id
	_choices = []
	_queue.clear()
	var node := _node()
	for says: Variant in node.says:
		if says is String:
			_queue.append(says)
		elif _is_so(String(says["if"])):
			_queue.append(String(says.say))
	if id == "echoes":
		_queue.append_array(_echoes())
	_speak_next()


## Up to three things the player has said, the latest last.
func _echoes() -> Array[String]:
	return callers.remembered.slice(maxi(callers.remembered.size() - 3, 0))


func _node() -> Dictionary:
	return (lines[active].caller as Dictionary).nodes[lines[active].node]


func _speak_next() -> void:
	if active < 0:
		return
	if _queue.is_empty():
		_after_words()
		return
	var id := "radio_calls/" + String(_queue.pop_front())
	tape.append(id if active != FOUR else "")
	_speaking = id
	if on_air():
		_air.say(RadioAir.Channel.PHONE, id, &"call", to_global(HEADSET_AT))
	else:
		_handset.speak(id)


func _on_said(id: String) -> void:
	if id != _speaking:
		return
	_speaking = ""
	if _playing_back:
		_after(0.5, _play_next)
	elif active >= 0:
		var slow: bool = active == FOUR
		_after(0.7 if slow else 0.25, _speak_next)


func _after_words() -> void:
	var node := _node()
	if node.has("answers"):
		_offer()
	elif node.has("to"):
		_enter(String(node.to))
	else:
		sound("radio_phone_tone" if active != FOUR else "radio_phone_down", HEADSET_AT, -14.0)
		_close(true)


func _offer() -> void:
	if active < 0:
		return
	_choices = _node().get("answers", [])
	Captions.offer(self, _choices.map(func(one: Dictionary) -> String: return one.text))


func _answer(which: int) -> void:
	var choice: Dictionary = _choices[which]
	_choices = []
	Captions.offer(self, [])
	var words := String(choice.text)
	Captions.say(self, words if words.begins_with("(") else "“%s”" % words, 1.5)
	tape.append("me:" + words)
	if choice.has("echo"):
		callers.remember(String(choice.echo))
	_after(2.4 if active == FOUR else 1.5, _enter.bind(String(choice.to)))


func _close(whole: bool) -> void:
	var line := active
	var caller: Dictionary = lines[line].caller
	callers.close(caller, line, String(_node().get("log", "")), whole)
	if whole:
		Facts.put("radio_call:" + String(caller.id), true, ["radio_call"])
	_clear(line)
	_let_go()
	_update_log()
	if _ring.is_stopped() or _ring.time_left < 8.0:
		_ring.start(randf_range(12.0, 25.0))


## Stops talking, whatever happens to the caller.
func _let_go() -> void:
	_beat.stop()
	_step = Callable()
	_queue.clear()
	_choices = []
	_speaking = ""
	active = -1
	_quiet()
	_show_all()


func _quiet() -> void:
	if _handset.is_speaking():
		_handset.quiet()
	if _air != null:
		var voice := _air.voice(RadioAir.Channel.PHONE)
		if voice.is_speaking():
			voice.quiet()
	if is_inside_tree():
		Captions.offer(self, [])


func _is_so(what: String) -> bool:
	if what.begins_with("!"):
		return not _is_so(what.substr(1))
	if what.begins_with("fact:"):
		return Facts.has(what.substr(5))
	match what:
		"on_air":
			return _air != null and _air.is_open(RadioAir.Channel.PHONE)
		"dark":
			return _air != null and not _air.carrier
		"record":
			return _playing_record()
		"quiet":
			return not _playing_record() and not _is_so("dark")
		"lamp":
			return lamp_on
		"tape":
			return recording
		"holding":
			return Hands.carried(self) != null
		"seated":
			var player := get_tree().get_first_node_in_group(&"player") as Player
			return player != null and player.seat != null
		"on_hold":
			return lines.any(func(one: Dictionary) -> bool: return one.lamp == Lamp.HELD)
		"door_open":
			return _lobby_door_open()
	return false


func _playing_record() -> bool:
	return _air != null and _air.carrier and (_air.is_busy(RadioAir.Channel.DECK_A) or _air.is_busy(RadioAir.Channel.DECK_B))


## The door from this room to the lobby, which the caller on 4 keeps an eye on.
func _lobby_door_open() -> bool:
	var floors := FloorManager.containing(self)
	if floors == null:
		return false
	for node: Node in floors.floor_root.find_children("*", "Door", true, false):
		var at := floors.floor_root.to_local((node as Node3D).global_position)
		if Vector2(at.x + 8.0, at.z - 2.9).length() < 0.8:
			return (node as Door).is_open
	return false


# The player

func _slide_drawer(now: bool, instant := false) -> void:
	drawer_open = now
	_drawer_handle.prompt = "Close drawer" if now else "Open drawer"
	_voucher.enabled = now
	var goal := DRAWER_AT.z + (0.3 if now else 0.0)
	if instant:
		_drawer.position.z = goal
		return
	sound("door_open" if now else "door_close", DRAWER_AT, -16.0, 1.5)
	create_tween().tween_property(_drawer, ^"position:z", goal, 0.35).set_trans(Tween.TRANS_SINE)


func _sit_down() -> void:
	_headset.visible = false
	_show_all()


## Leaving in the middle puts them on hold. They may still be there after.
func _step_away() -> void:
	if not is_inside_tree():
		return
	_headset.visible = true
	if active == FOUR:
		hang_up()
	elif active >= 0:
		hold()
	else:
		_quiet()
	_show_all()


func _on_pressed(event: InputEvent) -> void:
	var which := Captions.picked(event)
	if active < 0:
		if which >= 0 and which < LINES and _beat.is_stopped():
			pick_up(which)
	elif which >= 0 and which < _choices.size():
		_answer(which)
	elif event.is_action_pressed(&"extra"):
		hang_up()
	elif event is InputEventKey and event.is_pressed() and not event.is_echo() \
			and (event as InputEventKey).physical_keycode == KEY_H:
		hold()


# The tape

func _play_next() -> void:
	if not _playing_back:
		return
	if _queue.is_empty():
		_stop_tape()
		return
	var id := String(_queue.pop_front())
	if id.is_empty(): # Line 4 leaves nothing on a tape.
		Captions.say(self, "(Tape hiss. A chair creaks.)", 2.2)
		_after(2.4, _play_next)
	elif id.begins_with("me:"):
		Captions.say(self, "(Your voice.) " + id.substr(3), 1.8)
		_after(1.9, _play_next)
	else:
		_speaking = id
		_handset.speak(id)


func _stop_tape() -> void:
	if not _playing_back:
		return
	_playing_back = false
	_speaking = ""
	_queue.clear()
	_beat.stop()
	if _handset.is_speaking():
		_handset.quiet()
	sound("click", Vector3(-0.47, 0.85, 0), -10.0, 0.8)
	_show_reels()


# Showing it

func _show_all() -> void:
	_show_lamps()
	_show_hint()
	_show_reels()
	_show_music()


func _show_hint() -> void:
	if not _station.in_use():
		return
	if active == FOUR:
		_station.say_hint("[Q]  Hang up")
	elif active >= 0:
		_station.say_hint("[H]  Hold      [Q]  Hang up")
	else:
		_station.say_hint("[1] [2] [3] [4]  Pick up a line")


func _show_lamps() -> void:
	for line: int in LINES:
		var lamp_now: Lamp = lines[line].lamp
		var lit := lamp_now == Lamp.TALKING or (lamp_now == Lamp.RINGING and _blink % 4 < 2) \
				or (lamp_now == Lamp.HELD and _blink % 2 == 0)
		var look := LOOKS[lamp_now] if lit else LOOKS[Lamp.OFF]
		_buttons[line].material_override = Blocks.material(COLD if lit and line == FOUR else look)


func _show_reels() -> void:
	var turning := _playing_back or (active >= 0 and recording)
	set_process(turning)
	_tape_lamp.material_override = Blocks.material("#ff3a20 g2.4" if active >= 0 and recording else "#4a1410 r0.3")
	_tape_handle.prompt = "Stop the tape" if _playing_back else "Play back the last call"


## People on hold hear a waltz. If PHONE is open, so does everyone.
func _show_music() -> void:
	if not is_inside_tree():
		return
	var held := active < 0 and lines.any(func(one: Dictionary) -> bool: return one.lamp == Lamp.HELD)
	var out := held and _air != null and _air.is_open(RadioAir.Channel.PHONE)
	if out and not _music_on_air():
		_air.play(RadioAir.Channel.PHONE, Sounds.stream("loop_radio_hold"), &"call", "hold", to_global(HEADSET_AT))
	elif not out and _music_on_air():
		_air.stop(RadioAir.Channel.PHONE)
	if held and not out:
		if not _music.playing:
			_music.play()
	else:
		_music.stop()


func _music_on_air() -> bool:
	return _air != null and _air.speaker(RadioAir.Channel.PHONE).playing


func _update_log() -> void:
	_log.data = _log.data.duplicate()
	_log.data["pages"] = callers.log_pages()
	_log.page = 0
	_log._draw_page()


func _after(seconds: float, step: Callable) -> void:
	_step = step
	_beat.start(seconds)


func _take_step() -> void:
	var step := _step
	_step = Callable()
	if step.is_valid():
		step.call()


func _timer(seconds: float, once: bool, action: Callable) -> Timer:
	var timer := Timer.new()
	timer.wait_time = seconds
	timer.one_shot = once
	timer.timeout.connect(action)
	add_child(timer)
	return timer


# Building it. The desk and the still parts are boxes in the data.

func _build_phone() -> void:
	var face := pivot(FACE)
	face.rotation.x = TILT
	for line: int in LINES:
		var x := 0.006 + line * 0.033
		var button := rounded(Vector3(0.026, 0.02, 0.026), 0.004, Vector3(x, 0.009, -0.075), LOOKS[Lamp.OFF], face)
		_buttons.append(button)
		_flat(str(line + 1), 0.016, Vector3(x, 0.0012, -0.051), Color("3a2a1c"), "bold", face)
	_flat("HALFLIGHT 108.3", 0.012, Vector3(0.055, 0.0012, -0.108), Color("7a4a2c"), "sign", face)
	_flat("HOLD", 0.008, Vector3(-0.034, 0.0012, -0.051), Color("7a2a18"), "sign", face)
	const KEYS := "123456789*0#"
	for key: int in KEYS.length():
		_flat(KEYS[key], 0.012, Vector3(0.022 + (key % 3) * 0.033, 0.0125, -0.02 + (key / 3) * 0.029), Color("2a201a"), "sign", face)
	# The tag tied to line 4, over the edge of the phone.
	var tag := pivot(Vector3(0.237, 0.752, -0.005))
	tag.rotation = Vector3(0.12, -0.16, 0.0)
	box(Vector3(0.13, 0.002, 0.074), Vector3.ZERO, "#e8d6a4 r0.8", tag)
	cylinder(0.004, 0.0024, Vector3(-0.056, 0, -0.027), "#b8532a r0.5", tag)
	_flat("LINE 4", 0.016, Vector3(0.004, 0.0016, -0.022), Color("7a2a18"), "typed", tag)
	_flat("NOT CONNECTED.", 0.014, Vector3(0, 0.0016, 0.002), Color("2a201a"), "typed", tag)
	_flat("DO NOT ANSWER.", 0.014, Vector3(0, 0.0016, 0.021), Color("2a201a"), "typed", tag)
	tube([Vector3(0.112, 0.856, -0.09), Vector3(0.14, 0.853, -0.085), Vector3(0.158, 0.80, -0.06), Vector3(0.177, 0.753, -0.035)], 0.0009, "#c9b48a r0.9")
	# The headset, which goes on the player's head.
	_headset = pivot(Vector3(0.27, 0.745, -0.2))
	var band: Array[Vector3] = []
	for i: int in 13:
		var turn := PI * i / 12.0
		band.append(Vector3(cos(turn) * 0.072, 0.185 + sin(turn) * 0.075, 0.0))
	tube(band, 0.005, "#2a2622 r0.5", _headset)
	for side: float in [-1.0, 1.0]:
		cylinder(0.031, 0.022, Vector3(side * 0.07, 0.165, 0), "#1d1a18 r0.6", _headset).rotation.z = PI / 2.0
		cylinder(0.027, 0.014, Vector3(side * 0.055, 0.165, 0), "radio_orange", _headset).rotation.z = PI / 2.0
	tube([Vector3(-0.078, 0.16, 0), Vector3(-0.085, 0.12, 0.03), Vector3(-0.07, 0.09, 0.075), Vector3(-0.045, 0.085, 0.09)], 0.0025, "chrome", _headset)
	ball(0.009, Vector3(-0.04, 0.085, 0.092), "#141210 r0.9", _headset)


func _build_tape() -> void:
	for x: float in [-0.545, -0.395]:
		var reel := pivot(Vector3(x, 0.868, -0.165))
		cylinder(0.062, 0.003, Vector3.ZERO, "#3a332c r0.35", reel)
		cylinder(0.05 if x < -0.5 else 0.034, 0.008, Vector3(0, 0.004, 0), "#4a2c1c r0.3", reel)
		cylinder(0.062, 0.002, Vector3(0, 0.0095, 0), "#d9d2c0 r0.25 m0.6 a0.45", reel)
		for spoke: int in 3:
			var arm := pivot(Vector3.ZERO, reel)
			arm.rotation.y = TAU * spoke / 3.0
			box(Vector3(0.012, 0.0025, 0.05), Vector3(0, 0.0115, 0.034), "steel", arm)
		cylinder(0.013, 0.014, Vector3(0, 0.008, 0), "chrome", reel)
		_reels.append(reel)
	_tape_lamp = ball(0.006, Vector3(-0.33, 0.862, -0.035), "#4a1410 r0.3")
	_tape_handle = handle("", Vector3(0.38, 0.16, 0.28), Vector3(-0.47, 0.83, -0.13), func(_player: Player) -> void: play_back())


func _build_lamp() -> void:
	_bulb = ball(0.032, Vector3(0.55, 1.055, -0.17), "#ffd9a0 g2.2")
	_light = lamp(Vector3(0.52, 1.03, -0.08), Color("ffc27a"), 0.9, 2.6)
	_lamp_handle = handle("", Vector3(0.22, 0.42, 0.22), Vector3(0.55, 0.95, -0.17), func(_player: Player) -> void:
		sound("click", Vector3(0.55, 0.8, -0.17), -10.0)
		set_lamp(not lamp_on))
	set_lamp(true)


func _build_papers() -> void:
	_paper("notepad", Vector3(-0.25, 0.757, 0.16), 0.06)
	_log = _paper("log", Vector3(0.41, 0.7545, 0.12), -0.08)
	for pinned: Array in [["order", Vector3(-0.32, 1.42, -0.292)], ["contest", Vector3(0.02, 1.42, -0.292)]]:
		var note := _paper(pinned[0], pinned[1], 0.0, false)
		note.rotation.z = -0.03 if pinned[0] == "order" else 0.015


func _build_drawer() -> void:
	const TRAY := "#6a4a30 r0.7"
	_drawer = pivot(DRAWER_AT)
	rounded(Vector3(0.35, 0.16, 0.022), 0.006, Vector3.ZERO, "radio_walnut", _drawer)
	rounded(Vector3(0.12, 0.014, 0.018), 0.006, Vector3(0, 0.02, 0.022), "chrome", _drawer)
	box(Vector3(0.32, 0.008, 0.46), Vector3(0, -0.07, -0.24), TRAY, _drawer)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.01, 0.1, 0.46), Vector3(side * 0.16, -0.025, -0.24), TRAY, _drawer)
	box(Vector3(0.32, 0.1, 0.01), Vector3(0, -0.025, -0.465), TRAY, _drawer)
	for i: int in 4: # Bulbs for the line buttons. One has been taken out of the box.
		ball(0.009, Vector3(0.08 + i * 0.022, -0.057, -0.05), "#e8dcc0 r0.2" if i < 3 else "#3a332c r0.3", _drawer)
	_voucher = _paper("voucher", Vector3(-0.02, -0.064, -0.14), 0.12)
	_voucher.reparent(_drawer, false)
	_drawer_handle = handle("", Vector3(0.35, 0.16, 0.05), Vector3(0, 0, 0.02), func(_player: Player) -> void: _slide_drawer(not drawer_open), _drawer)
	_slide_drawer(false, true)


func _paper(id: String, at: Vector3, turn: float, lying := true) -> Document:
	var note := Document.new()
	note.name = id.to_pascal_case()
	note.text = "radio_phone/" + id
	note.lying = lying
	note.position = at
	note.rotation.y = turn
	add_child(note)
	return note


## Words lying on a surface, their top toward -Z.
func _flat(text: String, height: float, at: Vector3, color: Color, font: String, parent: Node3D) -> void:
	words(text, height, at, color, font, parent).rotation.x = -PI / 2.0
