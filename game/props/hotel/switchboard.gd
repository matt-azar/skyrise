class_name HotelSwitchboard
extends Prop
## A cord board to work. A lamp lights over a guest's jack: plug a cord in to
## hear who they want, plug its partner into that jack, ring, and pull the pair
## when they have hung up. Eighteen calls make a shift.
##
## The mouse and the keyboard both do everything through `act`, `ring_out` and
## `put_back`. Leaving in the middle keeps the shift as it is.

enum { WAITING, ASKED, PLUGGED, RINGING, TALKING, OVER }

const COLUMNS := 7
const PAIRS := 4
const PATIENCE := 75.0
const IDLE_HINT := "Click a lit lamp, or [WASD] and [E], to answer it      [Q]  Leave the board"
const HELD_HINT := "[E]  Plug into the jack they want, or into the caller's to hear it again      [Q]  Put the cord back"
const RING_HINT := "[R]  Ring them      [Q]  Take the cord out"
const OVER_HINT := "[E]  Pull the cords of a finished call"
const MIDDLE := Vector3(0, 1.28, -0.074)
const SLEEVES: Array[String] = ["#7a1c1c r0.4", "#1f4a34 r0.4"]

## Makes every wait shorter, for tests.
var pace := 1.0
var calls: Array[Call] = []
var put_through := 0
var long_way := 0
var rang_off := 0
var on_shift := false
var shifts := 0

var _station: PropStation
var _voice: Voice
var _headset: Node3D
var _cursor := 0
var _ring_mark: MeshInstance3D
var _held: Call
var _ear: Call
var _queue: Array = []
var _next_in := 0.0
var _pairs: Array[Pair] = []
var _bulbs: Dictionary[int, MeshInstance3D] = {}
var _card: Node3D
var _card_words: Label3D
var _blink := 0.0


## One call, from its lamp to its cords being pulled.
class Call:
	var facts: Dictionary
	var from: int
	var to := -1 # The jack its second cord is in.
	var state := WAITING
	var pair: Pair
	var left := 0.0
	var step := 0
	var waited := 0.0


## Two cords, the key that rings, and a slip to write on.
class Pair:
	var call: Call
	var x := 0.0
	var plugs: Array[Node3D] = []
	var cords: Array[MeshInstance3D] = [null, null]
	var key: Node3D
	var slip: Label3D
	var lamp: MeshInstance3D


func _ready() -> void:
	remember()
	HotelPanel.add(self, "board.png", Vector2(1.34, 0.74), Vector3(0, MIDDLE.y, -0.0785), 0.1)
	_build_pairs()
	_build_headset()
	_ring_mark = tube(_circle(0.026), 0.0025, "#ffe2a0 g1.5")
	_ring_mark.visible = false
	_card = pivot(Vector3(0, 1.06, 0.06))
	_card.rotation.x = -0.28
	box(Vector3(0.36, 0.52, 0.003), Vector3.ZERO, "#efe6cc r0.8", _card)
	_card_words = words("", 0.024, Vector3(0, 0, 0.003), Color("2a2118"), "serif", _card)
	_card_words.width = 850
	_card_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card.visible = false
	_voice = Voice.add_to(self, Vector3(0, 1.3, 0.6), -6.0)
	_voice.earshot = 4.0
	_station = station("Work the switchboard", IDLE_HINT, Vector3(1.44, 0.9, 0.34), Vector3(0, 1.26, 0.06),
			Vector3(0, 1.4, 0.72), Vector3(0, 1.2, -0.08))
	_station.wants_mouse = true
	_station.began.connect(_sit)
	_station.finished.connect(_stand)
	_station.pressed.connect(_on_pressed)
	set_process(false)


func capture() -> Variant:
	return shifts


func restore(state: Variant) -> void:
	shifts = int(state)


static func jack_of(id: String) -> int:
	return (HotelLine.data().jacks as Array).find(id)


static func _id_of(jack: int) -> String:
	return (HotelLine.data().jacks as Array)[jack]


static func _place(jack: int) -> Vector3:
	return MIDDLE + Vector3((jack % COLUMNS - 3) * 0.18, (1.5 - jack / COLUMNS) * 0.16, 0)


func call_at(jack: int) -> Call:
	for one: Call in calls:
		if one.from == jack or one.to == jack:
			return one
	return null


# --- A shift


func _sit() -> void:
	_headset.visible = false
	_ring_mark.visible = true
	set_process(true)
	sound("hotel_receiver_up", Vector3(0, 1.3, 0.5), -14.0, 1.3)
	if not on_shift:
		start_shift()
	else:
		Captions.say(self, "The calls are still waiting.", 2.5)
	_hint()


func _stand() -> void:
	set_process(false)
	if not is_inside_tree():
		return
	for one: Call in calls:
		if one.state == RINGING:
			_tell(&"hush", {"to": _id_of(one.to)})
	_voice.quiet()
	_headset.visible = true
	_ring_mark.visible = false
	_card.visible = false


func start_shift() -> void:
	for one: Call in calls.duplicate():
		_clear(one)
	calls.clear()
	_queue = (HotelLine.data().calls as Array).duplicate()
	if shifts > 0: # The last call is always the last.
		var last: Variant = _queue.pop_back()
		_queue.shuffle()
		_queue.append(last)
	put_through = 0
	long_way = 0
	rang_off = 0
	on_shift = true
	_card.visible = false
	_next_in = 1.5
	fact("hotel_switchboard")


func _process(delta: float) -> void:
	delta *= pace
	_blink += delta
	_bring_calls(delta)
	for one: Call in calls.duplicate():
		_run(one, delta)
	for one: Call in calls:
		if one.state == WAITING and _bulbs.has(one.from):
			_bulbs[one.from].visible = one.waited < PATIENCE * 0.5 or fmod(_blink, 0.7) < 0.45


func _bring_calls(delta: float) -> void:
	if not on_shift:
		return
	if _queue.is_empty():
		if calls.is_empty():
			_end_shift()
		return
	_next_in -= delta
	var busy := calls.filter(func(one: Call) -> bool: return one.state != OVER).size()
	var limit := 1 if put_through < 4 or _queue.size() == 1 else 2 if put_through < 11 else 3
	if _next_in > 0.0 or busy >= limit or calls.size() >= PAIRS:
		return
	for i: int in mini(_queue.size(), 3): # The last one waits for all the others.
		var facts: Dictionary = _queue[i]
		if call_at(jack_of(facts.from)) == null and (facts.from != "blank" or calls.is_empty()):
			_queue.remove_at(i)
			var made := Call.new()
			made.facts = facts
			made.from = jack_of(facts.from)
			calls.append(made)
			_light(made.from, true)
			sound("hotel_relay", _place(made.from), -10.0, 1.2)
			_next_in = randf_range(3.0, 7.0)
			return


func _run(one: Call, delta: float) -> void:
	if one.state == WAITING:
		one.waited += delta
		if one.waited > PATIENCE:
			rang_off += 1
			_queue.push_front(one.facts)
			_next_in = 9.0
			_clear(one)
		return
	if one.state == RINGING or one.state == TALKING:
		one.left -= delta
		if one.left > 0.0:
			return
		if one.state == RINGING:
			_tell(&"hush", {"to": _id_of(one.to)})
			if _id_of(one.to) != String(one.facts.to):
				_misplace(one)
				return
			one.state = TALKING
			_ear = one
		var talk: Array = one.facts.talk
		if one.step < talk.size():
			one.left = _speak(talk[one.step], _ear == one)
			one.step += 1
		else:
			one.state = OVER
			put_through += 1
			one.pair.lamp.visible = true
			sound("hotel_relay", _place(one.from), -12.0)
			_hint()


## Says a line if it is the one being listened to. Returns how long it takes.
func _speak(what: String, aloud: bool) -> float:
	var text := Voice.text_of(what) if what.begins_with("hotel_") else what
	var seconds := 1.6 + text.length() * 0.06
	if not aloud:
		return seconds
	if what.begins_with("hotel_"):
		_voice.speak(what)
		return maxf(seconds, _voice._left)
	_voice.quiet()
	Captions.say(self, what, seconds + 0.4)
	return seconds


func _misplace(one: Call) -> void:
	long_way += 1
	var id := _id_of(one.to)
	if id in ["2401", "2503", "street", "blank", "2513", "level12"]:
		_speak({"2401": "(It rings. Nobody answers.)", "2503": "(It rings. Nobody answers.)",
			"street": "(Street traffic.)", "blank": "(The line is open. Nobody speaks.)",
			"2513": "(Wind in trees. An owl.)", "level12": "(Arcade machines.)"}[id], true)
	else:
		_speak((HotelLine.data().wrong as Array).pick_random(), true)
	_unplug_partner(one)


func _end_shift() -> void:
	on_shift = false
	shifts += 1
	var remark := "All calls were connected correctly."
	if long_way > 3:
		remark = "Please check the line number before you ring."
	elif long_way > 0:
		remark = "Good work. A few calls went to the wrong line first."
	var hotel := Hotel.of(self)
	var fewest := long_way + rang_off
	if hotel != null:
		fewest = mini(fewest, int(hotel.memory.get("exchange_best", fewest)))
		hotel.memory.exchange_best = fewest
	_card_words.text = "THE EVENHOLM\nHouse Exchange\n\nCalls put through   %d\nWrong connections   %d\nCalls missed   %d\nFewest mistakes in a shift   %d\n\n%s\n\nEnd of shift" % [put_through, long_way, rang_off, fewest, remark]
	_card.visible = true
	sound("hotel_flag", _card.position, -8.0)
	_station.say_hint("[E]  Work another shift      [Q]  Leave the board")
	if hotel != null:
		hotel.memory.exchange_shifts = shifts


# --- What the operator does


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouse:
		var under := _under((event as InputEventMouse).position)
		if under >= 0:
			_point(under)
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			if _card.visible:
				start_shift()
				_hint()
			elif under >= 0:
				act(under)
			else:
				ring_out() # Anywhere else is the row of keys.
		return
	if event is InputEventKey and event.is_pressed() and not event.is_echo() \
			and (event as InputEventKey).physical_keycode in [KEY_R, KEY_SPACE]:
		ring_out()
	elif event.is_action_pressed(&"extra"):
		put_back()
	elif event.is_action_pressed(&"interact"):
		if _card.visible:
			start_shift()
			_hint()
		else:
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
			row = mini(row + 1, 3)
		_point(row * COLUMNS + column)


## Does whatever makes sense at a jack: answer, plug in, ring, listen or pull.
func act(jack: int) -> void:
	var here := call_at(jack)
	if _held != null and jack != _held.from:
		if here != null:
			Captions.say(self, "You have a cord in your hand already." if here.state == WAITING else "That line is busy.", 1.5)
			return
		_held.to = jack
		_held.state = PLUGGED
		_plug(_held.pair, 1, jack)
		_held = null
		_hint()
		return
	if here == null:
		sound("hotel_plug", _place(jack), -16.0, 1.2)
		Captions.say(self, "(No call on this line.)", 1.8)
		return
	match here.state:
		WAITING:
			_answer(here)
		ASKED: # Take up its other cord, and ask again.
			_held = here
			_point(_cursor)
			_ear = here
			_speak(here.facts.ask, true)
		PLUGGED:
			if jack == here.to:
				ring_out()
		TALKING:
			_ear = here
			Captions.say(self, "(Listening.)", 1.0)
		OVER:
			sound("hotel_unplug", _place(jack), -6.0)
			_clear(here)
	_hint()


func _answer(one: Call) -> void:
	var free: Pair = null
	for pair: Pair in _pairs:
		if pair.call == null:
			free = pair
			break
	if free == null:
		Captions.say(self, "Every cord is out. Pull a pair that has finished.", 2.5)
		return
	free.call = one
	one.pair = free
	one.state = ASKED
	_light(one.from, false)
	_plug(free, 0, one.from)
	free.slip.text = _name_of(one.from)
	_held = one
	_ear = one
	_point(_cursor)
	_speak(one.facts.ask, true)


## Rings every line that is plugged in and has not been rung.
func ring_out() -> void:
	for one: Call in calls:
		if one.state == PLUGGED:
			one.state = RINGING
			one.left = 4.2
			one.pair.slip.text = "%s to %s" % [_name_of(one.from), _name_of(one.to)]
			_ear = one
			create_tween().tween_property(one.pair.key, "rotation:x", 0.0, 0.5).from(0.6).set_trans(Tween.TRANS_BACK)
			sound("hotel_ringback", MIDDLE, -16.0)
			_tell(&"call", {"from": _id_of(one.from), "to": _id_of(one.to)})
			_tell(&"ring", {"to": _id_of(one.to), "from": _id_of(one.from)})
	_hint()


## Puts down the cord in hand, or takes out one not yet rung, or stands up.
func put_back() -> void:
	if _held != null:
		_rest(_held.pair, 1)
		_held = null
		_hint()
		return
	for one: Call in calls:
		if one.state == PLUGGED:
			_unplug_partner(one)
			return
	_station.leave()


func _unplug_partner(one: Call) -> void:
	sound("hotel_unplug", _place(one.to), -10.0)
	one.to = -1
	one.state = ASKED
	one.pair.slip.text = _name_of(one.from)
	_rest(one.pair, 1)
	if _held == null:
		_held = one
		_point(_cursor)
	_hint()


func _clear(one: Call) -> void:
	_light(one.from, false)
	if one.pair != null:
		_rest(one.pair, 0)
		_rest(one.pair, 1)
		one.pair.slip.text = ""
		one.pair.lamp.visible = false
		one.pair.call = null
	if _ear == one:
		_ear = null
	if _held == one:
		_held = null
	calls.erase(one)


func _hint() -> void:
	var text := IDLE_HINT + "      Calls put through: %d of %d" % [put_through, (HotelLine.data().calls as Array).size()]
	if _held != null:
		text = HELD_HINT
	elif calls.any(func(one: Call) -> bool: return one.state == PLUGGED):
		text = RING_HINT
	elif calls.any(func(one: Call) -> bool: return one.state == OVER):
		text = OVER_HINT
	if text != _station.hint:
		_station.say_hint(text)


func _tell(what: StringName, about: Dictionary) -> void:
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.tell(what, about)


static func _name_of(jack: int) -> String:
	var id := _id_of(jack)
	return "line 14" if id == "blank" else id.replace("_", " ").replace("level12", "level 12")


# --- Moving parts


func _under(at: Vector2) -> int:
	var camera := get_viewport().get_camera_3d()
	var front := Plane(global_basis.z.normalized(), to_global(MIDDLE))
	var hit: Variant = front.intersects_ray(camera.project_ray_origin(at), camera.project_ray_normal(at))
	if hit == null:
		return -1
	var local := to_local(hit) - MIDDLE
	var column := roundi(local.x / 0.18) + 3
	var row := roundi(1.5 - local.y / 0.16)
	return row * COLUMNS + column if column >= 0 and column < COLUMNS and row >= 0 and row < 4 else -1


func _point(jack: int) -> void:
	_cursor = jack
	_ring_mark.position = _place(jack) + Vector3(0, 0, 0.004)
	if _held != null:
		var at := _place(jack) + Vector3(0.0, -0.02, 0.13)
		_held.pair.plugs[1].transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + 0.3), at)
		_draw_cord(_held.pair, 1)


func _plug(pair: Pair, which: int, jack: int) -> void:
	pair.plugs[which].transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), _place(jack) + Vector3(0, 0, 0.05))
	_draw_cord(pair, which)
	sound("hotel_plug", _place(jack), -6.0, randf_range(0.95, 1.05))


func _rest(pair: Pair, which: int) -> void:
	pair.plugs[which].transform = Transform3D(Basis.IDENTITY, _socket(pair, which))
	if pair.cords[which] != null:
		pair.cords[which].queue_free()
		pair.cords[which] = null


static func _socket(pair: Pair, which: int) -> Vector3:
	return Vector3(pair.x, 0.782, 0.0 + which * 0.075)


func _draw_cord(pair: Pair, which: int) -> void:
	if pair.cords[which] != null:
		pair.cords[which].queue_free()
	var from := _socket(pair, which)
	var plug := pair.plugs[which].transform
	var to := plug.origin
	var leaves := to - plug.basis.y * 0.12 - Vector3(0, 0.03, 0)
	var path: Array[Vector3] = []
	for i: int in 13:
		path.append(from.bezier_interpolate(from + Vector3(0, 0.1, 0.06), leaves, to, i / 12.0))
	pair.cords[which] = tube(path, 0.0055, SLEEVES[which].replace("r0.4", "r0.9"))


func _light(jack: int, lit: bool) -> void:
	if lit and not _bulbs.has(jack):
		_bulbs[jack] = ball(0.0125, _place(jack) + Vector3(0, 0.042, 0.004), "#ffc860 g4")
	elif not lit and _bulbs.has(jack):
		_bulbs[jack].queue_free()
		_bulbs.erase(jack)


func _build_pairs() -> void:
	for i: int in PAIRS:
		var pair := Pair.new()
		pair.x = (i - 1.5) * 0.28
		for which: int in 2:
			var plug := pivot(Vector3.ZERO)
			cylinder(0.0085, 0.045, Vector3(0, 0.0225, 0), SLEEVES[which], plug)
			lathe([Vector2(0.006, 0), Vector2(0.006, 0.02), Vector2(0.004, 0.022), Vector2(0.0055, 0.027), Vector2(0, 0.034)], Vector3(0, 0.045, 0), "hotel_gold", plug)
			pair.plugs.append(plug)
			_rest(pair, which)
		pair.key = pivot(Vector3(pair.x, 0.785, 0.145))
		rounded(Vector3(0.012, 0.03, 0.012), 0.005, Vector3(0, 0.015, 0), "#e8dcc0 r0.3", pair.key)
		pair.lamp = ball(0.011, Vector3(pair.x + 0.045, 0.786, 0.145), "#ff7040 g4")
		pair.lamp.visible = false
		pair.slip = words("", 0.034, Vector3(pair.x, 0.7835, 0.19), Color("25356b"), "hand")
		pair.slip.rotation.x = -PI / 2.0
		_pairs.append(pair)


func _build_headset() -> void:
	_headset = pivot(Vector3(0.79, 1.36, 0.02))
	var band: Array[Vector3] = []
	for i: int in 13:
		var angle := PI * i / 12.0
		band.append(Vector3(0, sin(angle) * 0.09, cos(angle) * 0.075))
	tube(band, 0.004, "hotel_brass", _headset)
	for side: float in [-1.0, 1.0]:
		var cup := cylinder(0.03, 0.02, Vector3(0, -0.01, side * 0.075), "#0d0c0c r0.3", _headset)
		cup.rotation.x = PI / 2.0
	tube([Vector3(0, -0.02, 0.085), Vector3(0.02, -0.09, 0.08), Vector3(0.03, -0.12, 0.04)], 0.003, "hotel_brass", _headset)
	lathe([Vector2(0.008, 0), Vector2(0.02, 0.025), Vector2(0.018, 0.027), Vector2(0, 0.012)], Vector3(0.03, -0.13, 0.03), "#0d0c0c r0.3", _headset)


static func _circle(radius: float) -> Array[Vector3]:
	var path: Array[Vector3] = []
	for i: int in 25:
		path.append(Vector3(cos(TAU * i / 24.0), sin(TAU * i / 24.0), 0) * radius)
	return path
