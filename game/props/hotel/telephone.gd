class_name HotelTelephone
extends Prop
## A house telephone. It rings when somebody calls its extension, and picking it
## up gets the caller, or the operator and her menu.
##
## Other parts ring one with news: "ring" {"to": "2404"}, and optionally "from"
## (another extension, or "wake") and "say" (steps for HotelLine). "hush" {"to"}
## stops it. Picking up tells "picked_up" {"at"}; a call out tells "call".

const GROUP := &"hotel_telephone"
const RING_SECONDS := 3.6
const DISHES: Array[String] = ["soup", "sandwich", "chicken", "pie", "coffee"]
const DISH_NAMES: Array[String] = ["soup", "club sandwich", "roast chicken", "lemon pie", "coffee"]
const REST := Transform3D(Basis.IDENTITY, Vector3(0, 0.148, -0.03))
## Up by the player's ear, at the edge of what they see.
const LIFTED := Transform3D(Basis(Vector3(0.25, 0.9, 0.35), Vector3(-0.92, 0.33, -0.2), Vector3(-0.3, -0.27, 0.9)), Vector3(0.2, 0.3, 0.16))
const BLACK := "#0d0c0c r0.22"
const HINT := "[1]-[9]  Speak      [Q]  Hang up"
## Between calls that the hotel makes to the player by itself.
const QUIET_SECONDS := 260.0

@export var extension := "2404"

var is_ringing := false
var is_lifted := false
var line: HotelLine

static var _next_call := 0.0
static var _heard: Array[String] = []

var _station: PropStation
var _handset: Node3D
var _wheel: Node3D
var _cords: Array[MeshInstance3D] = []
var _body: Node3D
var _caller := ""
var _message: Array = []
var _rings_left := 0
var _until_ring := 0.0
var _dialed := ""
var _dialing := false
var _menu: Array[Callable] = []
var _calling := ""
var _visits: Dictionary[String, int] = {}
var _tween: Tween


func _ready() -> void:
	add_to_group(GROUP)
	_build()
	line = HotelLine.add_to(self, Vector3(0, 0.25, 0.2))
	line.answered.connect(_remember)
	_station = station("Pick up the telephone", HINT, Vector3(0.27, 0.22, 0.24), Vector3(0, 0.11, 0),
			Vector3(0, 0.4, 0.29), Vector3(0, 0.1, 0.01))
	_station.began.connect(_pick_up)
	_station.finished.connect(_hang_up)
	_station.pressed.connect(_on_pressed)
	set_process(false)
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.news.connect(_on_news)
	var watch := Timer.new() # Now and then the hotel calls whoever is near.
	watch.wait_time = 15.0
	watch.autostart = true
	watch.timeout.connect(_maybe_ring)
	add_child(watch)
	if _next_call == 0.0:
		_next_call = _now() + QUIET_SECONDS * 0.35


## Starts ringing. `steps` is what is heard on picking up, if not the caller's
## usual conversation.
func ring(from := "", steps: Array = [], times := 7) -> void:
	if is_lifted or is_ringing:
		return
	is_ringing = true
	_caller = from
	_message = steps
	_rings_left = times
	_until_ring = 0.0
	_station.prompt = "Answer the telephone"
	set_process(true)


func hush() -> void:
	is_ringing = false
	_station.prompt = "Pick up the telephone"
	set_process(false)


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _process(delta: float) -> void:
	_until_ring -= delta
	if _until_ring > 0.0:
		return
	if _rings_left <= 0:
		hush()
		return
	_rings_left -= 1
	_until_ring = RING_SECONDS
	sound("hotel_ring", Vector3(0, 0.1, 0), -3.0, 1.0 + (hash(extension) % 7 - 3) * 0.012)
	var shake := create_tween()
	for i: int in 22:
		shake.tween_property(_handset, "position", REST.origin + Vector3(randf_range(-1, 1) * 0.0012, 0.001 + randf() * 0.0016, 0), 0.05)
	shake.tween_property(_handset, "position", REST.origin, 0.05)


func _on_news(what: StringName, about: Dictionary) -> void:
	if what == &"ring" and String(about.get("to", "")) == extension:
		ring(String(about.get("from", "")), about.get("say", []))
	elif what == &"hush" and String(about.get("to", "")) == extension:
		hush()


func _maybe_ring() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if _now() < _next_call or player == null or player.station != null or is_ringing or is_lifted:
		return
	var apart := player.global_position - global_position
	if absf(apart.y) > 2.5 or apart.length() > 9.0:
		return
	_next_call = _now() + QUIET_SECONDS * randf_range(0.8, 1.6)
	var said: Array = _memory().get("phone_said", [])
	var callers: Array = (HotelLine.data().callers as Array).filter(func(one: String) -> bool:
		return one != extension and not _heard.has(one))
	if said.size() >= 3 and not _heard.has("2508") and extension != "2508":
		callers = ["2508"]
	if callers.is_empty():
		_heard.clear()
		return
	var from: String = callers.pick_random()
	_heard.append(from)
	ring(from)


func _memory() -> Dictionary:
	var hotel := Hotel.of(self)
	return hotel.memory if hotel != null else {}


func _tell(what: StringName, about: Dictionary) -> void:
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.tell(what, about)


# --- Using it


func _pick_up() -> void:
	is_lifted = true
	_move_handset(LIFTED)
	sound("hotel_receiver_up", Vector3(0, 0.15, 0), -8.0)
	_tell(&"picked_up", {"at": extension})
	if is_ringing:
		var from := _caller if not _caller.is_empty() else String((HotelLine.data().callers as Array).pick_random())
		var steps := _message
		hush()
		line.run([0.7])
		line.run(steps if not steps.is_empty() else _conversation(from))
		line.run([0.8, _greet])
		return
	line.run([0.4, _hum, 0.9, _greet])


func _hum() -> void:
	sound("hotel_line", Vector3(0, 0.3, 0.2), -20.0)


func _greet() -> void:
	var count: int = _visits.get("greet", 0)
	_visits.greet = count + 1
	line.run(["hotel_phones/op_own" if extension == "exchange" and count == 0 else "hotel_phones/op_" + ["hello", "hello_2", "hello_3"][count % 3], _offer_menu])


func _hang_up() -> void:
	is_lifted = false
	line.cut()
	_menu.clear()
	_dialing = false
	_stop_calling()
	if not is_inside_tree():
		return
	_move_handset(REST)
	sound("hotel_receiver_down", Vector3(0, 0.15, 0), -8.0)
	Captions.offer(self, [])


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra"):
		_station.leave()
		return
	if _dialing:
		var digit := _digit(event)
		if digit >= 0:
			_dial(digit)
		return
	var which := Captions.picked(event)
	if line.is_asking():
		line.answer(which)
	elif which >= 0 and which < _menu.size():
		var chosen := _menu[which]
		_menu.clear()
		Captions.offer(self, [])
		chosen.call()


## Shows a menu. Each entry is what the player says and what comes of it.
func _ask(entries: Array) -> void:
	_menu.clear()
	var texts: Array[String] = []
	for entry: Array in entries:
		texts.append(Voice.text_of("hotel_phones/" + String(entry[0])))
		_menu.append(func() -> void:
			_remember(entry[0])
			(entry[1] as Callable).call())
	Captions.offer(self, texts)
	_station.say_hint(HINT)


func _offer_menu() -> void:
	_ask([
		["you_desk", func() -> void: _connect_to("desk")],
		["you_service", func() -> void: line.run(["hotel_phones/op_service", _offer_dishes])],
		["you_wake", func() -> void: line.run(["hotel_phones/op_wake", _offer_wake])],
		["you_room", func() -> void: line.run(["hotel_phones/op_dial", _start_dialing])],
	])


func _offer_dishes() -> void:
	var entries: Array = []
	for i: int in DISHES.size():
		entries.append(["you_" + DISHES[i], func() -> void:
			_tell(&"ordered", {"room": extension, "dish": DISH_NAMES[i]})
			line.run(["hotel_phones/op_sent" if extension.is_valid_int() else "hotel_phones/op_sent_house", 0.5, _anything_else])])
	entries.append(["you_nothing", _anything_else])
	_ask(entries)


func _offer_wake() -> void:
	_ask([
		["you_six", func() -> void: _set_wake("six")],
		["you_minute", func() -> void: _set_wake("soon")],
		["you_never", func() -> void: line.run(["hotel_phones/op_wake_never", _anything_else])],
	])


func _set_wake(when: String) -> void:
	_tell(&"wake_up", {"room": extension, "when": when})
	# It is never six here, so only the other one comes.
	if when == "soon":
		get_tree().create_timer(100.0, false).timeout.connect(_wake)
	line.run(["hotel_phones/op_wake_set", _anything_else])


func _wake() -> void:
	ring("wake", ["hotel_phones/op_morning"], 20)


func _anything_else() -> void:
	line.run(["hotel_phones/op_else", _offer_menu])


## Keeps what the player said, for room 2508 to say back to them.
func _remember(id: String) -> void:
	var said: Array = _memory().get_or_add("phone_said", [])
	said.append(id)
	if said.size() > 5:
		said.pop_front()


# --- Dialing and calling


func _start_dialing() -> void:
	_dialed = ""
	_dialing = true
	_station.say_hint("[0]-[9]  Dial a room      [Q]  Hang up")
	Captions.say(self, "_  _  _  _", 30.0)


static func _digit(event: InputEvent) -> int:
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var code := (event as InputEventKey).physical_keycode
		if code >= KEY_0 and code <= KEY_9:
			return code - KEY_0
		if code >= KEY_KP_0 and code <= KEY_KP_9:
			return code - KEY_KP_0
	return -1


func _dial(digit: int) -> void:
	if _tween != null and _tween.is_running():
		return
	_dialed += str(digit)
	var shown := PackedStringArray()
	for i: int in 4:
		shown.append(_dialed[i] if i < _dialed.length() else "_")
	Captions.say(self, "  ".join(shown), 30.0)
	var turn := deg_to_rad(90.0 + 28.0 * ((digit + 9) % 10))
	_tween = create_tween()
	_tween.tween_property(_wheel, "rotation:z", -turn, 0.1 + turn * 0.045).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(sound.bind("hotel_dial", Vector3(0, 0.1, 0.05), -10.0, 1.9 - turn * 0.16))
	_tween.tween_property(_wheel, "rotation:z", 0.0, 0.08 + turn * 0.07)
	if _dialed.length() == 4:
		_dialing = false
		_tween.tween_callback(func() -> void:
			if is_lifted:
				_connect_to(_dialed))


func _connect_to(number: String) -> void:
	if number == extension:
		line.run(["hotel_phones/op_busy", 0.4, _offer_menu])
		return
	if not (HotelLine.data().rooms as Dictionary).has(number):
		line.run([0.6, "hotel_phones/op_none", 0.4, _offer_menu])
		return
	_calling = number
	_tell(&"call", {"from": extension, "to": number})
	_tell(&"ring", {"to": number, "from": extension})
	# The first call to a room always gets an answer. After that, only some do.
	var tried: int = _visits.get(number, 0)
	_visits[number] = tried + 1
	var answers := tried == 0 or number == "desk" or randf() < 0.7
	var tone := func() -> void: sound("hotel_ringback", Vector3(0, 0.3, 0.2), -14.0)
	line.run(["hotel_phones/op_trying", 0.3, tone, 3.2, tone, 2.8])
	if answers:
		line.run([_stop_calling, 0.4])
		line.run(_conversation(number))
		line.run([1.0, _anything_else])
	else:
		line.run([tone, 3.2, _stop_calling, "hotel_phones/op_nobody", 0.4, _offer_menu])


func _stop_calling() -> void:
	if not _calling.is_empty():
		_tell(&"hush", {"to": _calling})
		_calling = ""


## What a room says, a different thing each time until they run out.
func _conversation(number: String) -> Array:
	if number == "2508":
		var said: Array = (_memory().get("phone_said", []) as Array).map(func(id: String) -> String: return "hotel_phones/" + id)
		return said + [0.6, "hotel_phones/me_end"] if not said.is_empty() else ["hotel_phones/me_who"]
	var rooms: Dictionary = HotelLine.data().rooms
	if number == "wake" or not rooms.has(number):
		return ["hotel_phones/op_morning"]
	var talks: Array = rooms[number]
	var turns: Dictionary = _memory().get_or_add("phone_turns", {})
	var turn := int(turns.get(number, 0))
	turns[number] = turn + 1
	var steps: Array = (talks[turn % talks.size()] as Array).duplicate(true)
	if number == "2513":
		steps.push_front(func() -> void: sound("hotel_owl", Vector3(0, 0.3, 0.2), -4.0))
	return steps


# --- Shape


func _build() -> void:
	_body = pivot(Vector3.ZERO)
	# The dial leans back on the sloping front of the body.
	var face := pivot(Vector3(0, 0.083, 0.066), _body)
	face.rotation.x = deg_to_rad(-52)
	HotelPanel.add(face, "plate.png", Vector2(0.104, 0.104), Vector3(0, 0, 0.003))
	_wheel = pivot(Vector3(0, 0, 0.007), face)
	HotelPanel.add(_wheel, "wheel.png", Vector2(0.104, 0.104), Vector3.ZERO)
	box(Vector3(0.006, 0.02, 0.004), Vector3(0.042, -0.03, 0.01), "hotel_gold", face).rotation.z = deg_to_rad(55)
	var number := extension.capitalize() if not extension.is_valid_int() else extension
	words(number, 0.013 if number.length() < 6 else 0.009, Vector3(0, 0, 0.009), Color("1c1814"), "deco", face)
	_handset = pivot(REST.origin, _body)
	tube([Vector3(-0.085, -0.004, 0), Vector3(-0.05, 0.014, 0), Vector3(0, 0.02, 0), Vector3(0.05, 0.014, 0), Vector3(0.085, -0.004, 0)], 0.0125, BLACK, _handset)
	for side: float in [-1.0, 1.0]:
		var cup := pivot(Vector3(side * 0.092, -0.008, 0), _handset)
		cup.rotation.z = side * 0.35
		lathe([Vector2(0.0, -0.026), Vector2(0.027, -0.028), Vector2(0.03, -0.02), Vector2(0.024, 0.006), Vector2(0.012, 0.018)], Vector3.ZERO, BLACK, cup)
		cylinder(0.0305, 0.004, Vector3(0, -0.018, 0), "hotel_brass", cup)
	_cords.append(tube(_cord(Vector3(-0.095, 0.13, -0.03)), 0.0035, "#2a1a14 r0.9"))
	_cords.append(tube(_cord(Vector3(0.18, 0.21, 0.13)), 0.0035, "#2a1a14 r0.9"))
	_cords[1].visible = false


static func _cord(to: Vector3) -> Array[Vector3]:
	var side := signf(to.x)
	var from := Vector3(side * 0.07, 0.025, -0.075)
	var low := Vector3(side * 0.18, 0.006, -0.02)
	var path: Array[Vector3] = []
	for i: int in 13:
		var part := i / 12.0
		path.append(from.lerp(low, part).lerp(low.lerp(to, part), part))
	return path


func _move_handset(to: Transform3D) -> void:
	var from := _handset.transform
	_cords[0].visible = not is_lifted
	_cords[1].visible = is_lifted
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(part: float) -> void:
		_handset.transform = from.interpolate_with(to, part), 0.0, 1.0, 0.35)
