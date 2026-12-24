class_name HospitalNightBoard
extends Prop
## Peg Dunleavy's cord board. A lamp lights: plug a blue cord in under it, pull the key
## to hear who it is, take the red cord to whoever they want, push the key to ring, and
## pull both down when the little lamps say they have hung up. Someone who is not at
## his telephone is called over the loudspeakers, and answers from wherever he is.
##
## Nobody can be cut off, and the night waits if the operator gets up in the middle.

signal shift_ended

enum { QUIET, LIT, PLUGGED, ASKING, ASKED, ACROSS, RINGING, TALKING, OVER }

const DATA := "res://data/hospital/night_calls.json"
const COLUMNS := 9
const PAIRS := 4
const FACE := Vector3(0, 1.28, -0.117)
const SHELF := Vector3(0, 0.7835, 0.27)
const GAP := Vector2(0.1375, 0.19)
const BLUE := "#1c3fa0 r0.35"
const RED := "#8a2018 r0.35"
const LAMP := "#ffcf70 g4"
const PAGE_X := 0.57

## Makes every wait shorter, for tests.
var pace := 1.0
var state := QUIET
var shifts := 0
## How many calls of this shift are done.
var done := 0
var astray := 0
## What was written down for each call of this shift.
var log_lines: Array = []

var _facts: Dictionary = {}
var _from := -1
var _to := -1
var _pair := 0
var _in_hand := false
var _is_idle := false # The player looked in on a line that did not ring.
var _paged := false
var _outcome := ""
var _lines: Array = []
var _wait := 0.0
var _cursor := 13

var _station: PropStation
var _voice: Voice
var _ring_mark: MeshInstance3D
var _call_lamp: MeshInstance3D
var _over_lamps: Array[MeshInstance3D] = []
var _plugs: Array = [] # [[blue, red], ...]
var _cords: Array = [] # [[blue, red], ...], null while they are down
var _keys: Array[Node3D] = []
var _page_key: Node3D
var _slip: Node3D
var _slip_words: Label3D

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(DATA)
	return _data


func _ready() -> void:
	remember()
	for half: int in 2:
		HospitalNight.picture(self, "board_%d" % (half + 1), Rect2(0, 0, 1024, 1008), Vector2(0.65, 0.64), FACE + Vector3(-0.325 + half * 0.65, 0, 0))
	HospitalNight.picture(self, "panels", HospitalNight.PANELS.keys, Vector2(1.3, 0.26), SHELF).rotation.x = -PI / 2.0
	for i: int in PAIRS:
		_make_pair(i)
	_page_key = _lever(Vector3(PAGE_X, SHELF.y, SHELF.z + 0.01), "#c02018 r0.3")
	_call_lamp = ball(0.014, Vector3.ZERO, LAMP)
	_call_lamp.visible = false
	for side: float in [-1.0, 1.0]:
		var over := ball(0.009, Vector3.ZERO, LAMP)
		over.visible = false
		_over_lamps.append(over)
	var circle: Array[Vector3] = []
	for i: int in 25:
		circle.append(Vector3(cos(TAU * i / 24.0), sin(TAU * i / 24.0), 0) * 0.024)
	_ring_mark = tube(circle, 0.0022, "#fff0c0 g1.6")
	_ring_mark.visible = false
	_make_slip()
	_voice = Voice.add_to(self, Vector3(0, 1.3, 0.5), -4.0)
	_voice.earshot = 4.0
	_station = station("Work the switchboard", "", Vector3(1.46, 0.86, 0.36), Vector3(0, 1.22, 0.06), Vector3(0, 1.44, 0.66), Vector3(0, 1.165, -0.1))
	_station.wants_mouse = true
	_station.began.connect(_sit)
	_station.finished.connect(_stand)
	_station.pressed.connect(_on_pressed)
	Hospital.listen_to(self, "loop_hotel_static", "Everyone in the building, not saying anything.")
	set_process(false)


func capture() -> Variant:
	return {"shifts": shifts, "done": done, "log": log_lines}


func restore(saved: Variant) -> void:
	var from: Dictionary = saved if saved is Dictionary else {}
	shifts = int(from.get("shifts", 0))
	done = clampi(int(from.get("done", 0)), 0, (data().calls as Array).size())
	log_lines = (from.get("log", []) as Array).duplicate(true)


static func jack_of(id: String) -> int:
	var jacks: Array = data().jacks
	for i: int in jacks.size():
		if jacks[i][0] == id:
			return i
	return -1


static func id_of(jack: int) -> String:
	return data().jacks[jack][0]


static func place(jack: int) -> Vector3:
	return FACE + Vector3((jack % COLUMNS - 4) * GAP.x, (1 - jack / COLUMNS) * GAP.y, 0)


# --- A night's calls


func _sit() -> void:
	_ring_mark.visible = true
	_point(_cursor)
	set_process(true)
	sound("hotel_receiver_up", Vector3(0, 1.2, 0.4), -16.0, 1.3)
	if done >= (data().calls as Array).size():
		_show_slip()
	elif state == QUIET:
		_wait = 1.2
	_hint()


func _stand() -> void:
	set_process(false)
	_ring_mark.visible = false
	_slip.visible = false
	if not is_inside_tree():
		return
	_voice.quiet()
	if state == OVER:
		pull_cords()
	_is_idle = false
	if state != QUIET and state != LIT: # The cords come down by themselves, and the call waits.
		_drop_cords()
		state = QUIET
		_call_lamp.visible = false


## A new night. Miss Moss may choose somebody else this time.
func start_shift() -> void:
	_drop_cords()
	_slip.visible = false
	state = QUIET
	done = 0
	astray = 0
	log_lines.clear()
	_wait = 1.5
	_hint()


func _process(delta: float) -> void:
	delta *= pace
	if state == QUIET and not _is_idle and done < (data().calls as Array).size():
		_wait -= delta
		if _wait <= 0.0:
			_light_up()
	elif state in [ASKING, TALKING, RINGING]:
		if _voice.is_speaking() and pace <= 1.0:
			return
		_wait -= delta
		if _wait <= 0.0:
			_next_line()


func _light_up() -> void:
	_facts = data().calls[done]
	_from = jack_of(_facts.from)
	_to = -1
	_paged = false
	_outcome = ""
	state = LIT
	_light(_from)
	sound("hospital_night_buzz", place(_from), -20.0, 1.4)
	_hint()


func _light(jack: int) -> void:
	_call_lamp.position = place(jack) + Vector3(0, 0.0495, 0.003)
	_call_lamp.visible = true


## Says the next thing on the line, or goes on to what follows it.
func _next_line() -> void:
	if not _lines.is_empty():
		_speak(_lines.pop_front())
		return
	match state:
		ASKING:
			if _is_idle:
				state = OVER
			elif _facts.has("stay"): # Nobody is wanted. The operator only has to stay.
				_lines = (_facts.stay as Array).duplicate()
				state = TALKING
				_wait = 2.0
			else:
				state = ASKED
				_in_hand = true
				_point(_cursor)
		RINGING:
			_answered()
		TALKING:
			state = OVER
			_show_over(true)
			sound("hotel_relay", Vector3(_pair_x(_pair), SHELF.y, 0.1), -14.0)
	_hint()


func _speak(line: String) -> void:
	if line.begins_with("sound:"):
		var id := line.trim_prefix("sound:")
		sound(id, Vector3(0, 1.3, 0.4), -8.0)
		_wait = Sounds.stream(id).get_length() + 0.3
		Captions.say(self, "(A piano, played very carefully.)" if id.ends_with("piano") else "(A steam whistle.)", _wait)
	elif line.begins_with("("):
		Captions.say(self, line, 3.0)
		_wait = 3.0
	else:
		_voice.speak("hospital_night/" + line)
		_wait = 0.35 if pace <= 1.0 else 1.0


# --- What the operator does


## Does what makes sense at a jack: answer it, plug in the red cord, or pull a cord out.
func act(jack: int) -> void:
	if _slip.visible:
		start_shift()
		return
	match state:
		LIT when jack == _from:
			_plug(0, jack)
			_call_lamp.visible = false
			state = PLUGGED
		QUIET, LIT:
			_look_in(jack)
		PLUGGED:
			pull_key()
		ASKED, ACROSS:
			if jack == _from:
				Captions.say(self, "They are on this line already.", 1.8)
				return
			if state == ACROSS:
				_unplug_red()
			_to = jack
			_in_hand = false
			_plug(1, jack)
			state = ACROSS
		OVER:
			pull_cords()
		TALKING:
			if _facts.has("stay") and not _is_idle:
				Captions.say(self, "There is nobody to put through. Only stay.", 2.5)
	_hint()


## The key of the pair in use: toward you to listen, away to ring, or down with the cords.
func pull_key() -> void:
	match state:
		PLUGGED:
			_tilt(_keys[_pair], 0.5)
			state = ASKING
			_lines = (_facts.ask as Array).duplicate()
			_wait = 0.4
		ACROSS:
			_tilt(_keys[_pair], -0.5, true)
			state = RINGING
			_lines = []
			sound("hotel_ringback", FACE, -14.0)
			_wait = 2.6
		ASKED:
			_lines = (_facts.ask as Array).duplicate()
			state = ASKING
			_wait = 0.0
		OVER:
			pull_cords()
	_hint()


## The red key: calls whoever is wanted over the loudspeakers.
func page() -> void:
	_tilt(_page_key, 0.5, true)
	if _paged or not _facts.has("page") or state not in [ASKED, ACROSS]:
		Captions.say(self, "Nobody needs finding just now.", 1.8)
		return
	_paged = true
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.page("hospital_night/" + String(_facts.page))
	else:
		_voice.speak("hospital_night/" + String(_facts.page))
	if state == ACROSS:
		_unplug_red()
		state = ASKED
		_in_hand = true
	var found := jack_of(_facts.found)
	await get_tree().create_timer(6.5 / pace, false).timeout
	if is_inside_tree() and _paged and state in [ASKED, ACROSS]:
		_light(found)
		sound("hospital_night_buzz", place(found), -18.0, 1.5)
		_hint()
	else:
		_paged = false


func pull_cords() -> void:
	if state != OVER:
		return
	sound("hotel_unplug", place(_from), -6.0)
	_drop_cords()
	if _is_idle:
		_is_idle = false
		state = LIT if _call_lamp.visible else QUIET
		if state == LIT:
			_from = jack_of(_facts.from)
		_hint()
		return
	if _facts.has("stay"):
		Captions.say(self, "(The lamp over bed 9 is dark. There is no bulb in it.)", 4.0)
	_write_down()
	state = QUIET
	_wait = 2.4
	done += 1
	if done >= (data().calls as Array).size():
		_end_shift()
	_hint()


func _look_in(jack: int) -> void:
	_is_idle = true
	_pair = done % PAIRS
	_from = jack
	_plug(0, jack)
	_tilt(_keys[_pair], 0.5)
	state = ASKING
	_lines = [data().idle[id_of(jack)]]
	_wait = 0.4


func _answered() -> void:
	var id := id_of(_to)
	_tilt(_keys[_pair], 0.5)
	if _facts.has("any"):
		var answers: Dictionary = _facts.any
		_outcome = id if answers.has(id) else "else"
		_lines = (answers.get(id, _facts["else"]) as Array).duplicate()
	elif id == String(_facts.to) and not _facts.has("page") or _paged and id == String(_facts.get("found", "")):
		_lines = (_facts.talk as Array).duplicate()
		_call_lamp.visible = false
	else: # Somebody else picks up, and the cord comes back.
		if id != String(_facts.to):
			astray += 1
		_speak(data().idle[id])
		_unplug_red()
		state = ASKED
		_in_hand = true
		_point(_cursor)
		return
	state = TALKING
	_wait = 0.3


func _write_down() -> void:
	var hospital := Hospital.of(self)
	var line := String((_facts.logs as Dictionary)[_outcome]) if _facts.has("logs") else String(_facts.log)
	log_lines.append([hospital.clock_time() if hospital != null else "4:00", line])


func _end_shift() -> void:
	shifts += 1
	fact("hospital_night_shift")
	HospitalNight.tell(self, &"switchboard", {"astray": astray})
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.remark("Worked the switchboard. Nobody was cut off.")
	_show_slip()
	shift_ended.emit()


func _show_slip() -> void:
	var text := "THE BOARD, TONIGHT\n\n"
	for entry: Array in log_lines:
		text += "%s  %s\n" % [entry[0], entry[1]]
	text += "\nCut off: nobody." if astray == 0 else "\nCut off: nobody. Introduced by accident: %d." % astray
	_slip_words.text = text + "\nYou can have my chair any night.  Peg"
	_slip.visible = true
	sound("page", _slip.position, -8.0)


func _hint() -> void:
	var text := ""
	if _slip.visible:
		text = "[E]  Start another night      [Q]  Get up"
	else:
		match state:
			QUIET:
				text = "All quiet.  Click a jack, or [WASD] and [E], to look in on a line      [Q]  Get up"
			LIT:
				text = "Click the jack under the lamp, or [WASD] and [E]      [Q]  Get up"
			PLUGGED:
				text = "[Space]  Pull the key and answer"
			ASKED:
				text = "[E]  Red cord to who they want      [Space]  Ask again"
				if _facts.has("page"):
					text += "      [P]  Page him"
			ACROSS:
				text = "[Space]  Push the key and ring      [E]  Another jack"
			OVER:
				text = "[Space]  Pull the cords down"
			RINGING:
				text = "Ringing"
			TALKING:
				text = "You may listen. Peg calls it checking the line." if not _facts.has("stay") else "Stay on the line"
	_station.say_hint(text)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse(event as InputEventMouse)
	elif event is InputEventKey and event.is_pressed() and not event.is_echo() and (event as InputEventKey).physical_keycode in [KEY_SPACE, KEY_P]:
		if (event as InputEventKey).physical_keycode == KEY_P:
			page()
		elif _slip.visible:
			start_shift()
		else:
			pull_key()
	elif event.is_action_pressed(&"extra"):
		_station.leave()
	elif event.is_action_pressed(&"interact"):
		act(_cursor)
	else:
		var row := _cursor / COLUMNS
		var column := _cursor % COLUMNS
		if event.is_action_pressed(&"left"):
			column = maxi(column - 1, 0)
		elif event.is_action_pressed(&"right"):
			column = mini(column + 1, COLUMNS - 1)
		elif event.is_action_pressed(&"forward"):
			row = maxi(row - 1, 0)
		elif event.is_action_pressed(&"back"):
			row = mini(row + 1, 2)
		else:
			return
		_point(row * COLUMNS + column)


func _mouse(event: InputEventMouse) -> void:
	var camera := get_viewport().get_camera_3d()
	var from := camera.project_ray_origin(event.position)
	var way := camera.project_ray_normal(event.position)
	var click := event as InputEventMouseButton
	var is_click := click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT
	var on_face: Variant = Plane(global_basis.z.normalized(), to_global(FACE)).intersects_ray(from, way)
	if on_face != null:
		var at := to_local(on_face) - FACE
		var column := roundi(at.x / GAP.x) + 4
		var row := roundi(1.0 - at.y / GAP.y)
		if at.y > -0.31 and column >= 0 and column < COLUMNS and row >= 0 and row < 3:
			_point(row * COLUMNS + column)
			if is_click:
				act(_cursor)
			return
	if not is_click:
		return
	var on_shelf: Variant = Plane(global_basis.y.normalized(), to_global(SHELF)).intersects_ray(from, way)
	if on_shelf != null and absf(to_local(on_shelf).x - PAGE_X) < 0.07:
		page()
	elif _slip.visible:
		start_shift()
	else:
		pull_key()


# --- Moving parts


func _point(jack: int) -> void:
	_cursor = jack
	_ring_mark.position = place(jack) + Vector3(0, 0, 0.004)
	if _in_hand and state == ASKED:
		(_plugs[_pair][1] as Node3D).transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + 0.35), place(jack) + Vector3(0, -0.015, 0.12))
		_draw_cord(1)


func _pair_x(which: int) -> float:
	return (which - 1.5) * 0.24


func _make_pair(i: int) -> void:
	var x := _pair_x(i)
	var both: Array[Node3D] = []
	for which: int in 2:
		var paint := BLUE if which == 0 else RED
		var plug := pivot(_rest_at(i, which))
		cylinder(0.0085, 0.042, Vector3(0, 0.021, 0), paint, plug)
		cylinder(0.0095, 0.004, Vector3(0, 0.042, 0), "#b58a3e r0.32 m0.85", plug)
		lathe([Vector2(0.0055, 0), Vector2(0.0055, 0.018), Vector2(0.0038, 0.02), Vector2(0.005, 0.025), Vector2(0, 0.032)], Vector3(0, 0.044, 0), "#c9a050 r0.25 m0.9", plug)
		both.append(plug)
	_plugs.append(both)
	_cords.append([null, null])
	_keys.append(_lever(Vector3(x, SHELF.y, SHELF.z + 0.045), "#efe6cc r0.3"))


## A key that tips toward the operator and away.
func _lever(at: Vector3, paint: String) -> Node3D:
	var lever := pivot(at)
	cylinder(0.004, 0.035, Vector3(0, 0.0175, 0), "chrome", lever)
	rounded(Vector3(0.016, 0.03, 0.013), 0.005, Vector3(0, 0.044, 0), paint, lever)
	return lever


func _make_slip() -> void:
	_slip = pivot(Vector3(0, 1.27, 0.12))
	_slip.rotation.x = -0.4
	box(Vector3(0.52, 0.4, 0.002), Vector3.ZERO, "#efe6cc r0.85", _slip)
	box(Vector3(0.52, 0.012, 0.0022), Vector3(0, 0.185, 0.0005), "#17307f r0.4", _slip)
	_slip_words = words("", 0.0165, Vector3(0, -0.005, 0.003), HospitalNight.INK, "typed", _slip)
	_slip_words.width = 1880
	_slip_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_slip_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_slip.visible = false


func _rest_at(pair: int, which: int) -> Vector3:
	return Vector3(_pair_x(pair), SHELF.y, -0.03 + which * 0.07)


func _tilt(lever: Node3D, turn: float, springs_back := false) -> void:
	sound("hospital_night_key", lever.position, -8.0)
	var move := create_tween()
	move.tween_property(lever, "rotation:x", turn, 0.07)
	if springs_back:
		move.tween_interval(0.35)
		move.tween_property(lever, "rotation:x", 0.0, 0.1)


func _plug(which: int, jack: int) -> void:
	if which == 0 and not _is_idle:
		_pair = done % PAIRS
	(_plugs[_pair][which] as Node3D).transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), place(jack) + Vector3(0, 0, 0.046))
	_draw_cord(which)
	sound("hotel_plug", place(jack), -6.0, randf_range(0.95, 1.05))


func _unplug_red() -> void:
	sound("hotel_unplug", place(_to), -10.0)
	_to = -1
	_lower(_pair, 1)


func _drop_cords() -> void:
	for pair: int in PAIRS:
		for which: int in 2:
			_lower(pair, which)
		if _keys[pair].rotation.x != 0.0:
			_tilt(_keys[pair], 0.0)
	_in_hand = false
	if is_inside_tree():
		_show_over(false)


func _lower(pair: int, which: int) -> void:
	(_plugs[pair][which] as Node3D).transform = Transform3D(Basis.IDENTITY, _rest_at(pair, which))
	if _cords[pair][which] != null:
		(_cords[pair][which] as Node).queue_free()
		_cords[pair][which] = null


func _show_over(now: bool) -> void:
	for side: int in 2:
		_over_lamps[side].position = Vector3(_pair_x(_pair) - 0.022 + side * 0.044, SHELF.y + 0.003, 0.105)
		_over_lamps[side].visible = now and (side == 0 or _to >= 0)


func _draw_cord(which: int) -> void:
	if _cords[_pair][which] != null:
		(_cords[_pair][which] as Node).queue_free()
	var from := _rest_at(_pair, which)
	var plug := (_plugs[_pair][which] as Node3D).transform
	var leaves := plug.origin - plug.basis.y * 0.1 - Vector3(0, 0.05, 0)
	var path: Array[Vector3] = []
	for i: int in 15:
		path.append(from.bezier_interpolate(from + Vector3(0, 0.1, 0.05), leaves, plug.origin, i / 14.0))
	_cords[_pair][which] = tube(path, 0.0052, (BLUE if which == 0 else RED).replace("r0.35", "r0.9"))
