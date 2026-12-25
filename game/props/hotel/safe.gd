class_name HotelSafe
extends Prop
## The founder's portrait, and the safe behind it. Its three numbers are written
## around the exchange and the office: the switchboard line that is not assigned, the
## founder's age when he was painted, and the calls on the busiest night.

const NUMBERS: Array[int] = [14, 62, 37]
const HINT := "[A] [D]  Turn the dial      [E]  Set a number      [Q]  Step back"
const DOOR := Vector3(0.5, 0.5, 0.03)
const HOLE := Vector3(0, 1.58, 0.4)

var is_open := false
var is_uncovered := false
var number := 0
var set_numbers: Array[int] = []

var _frame: Node3D
var _cover: Interactable
var _hinge: Node3D
var _dial: Node3D
var _lever: Node3D
var _station: PropStation
var _swing: Interactable
var _step_in := 0.0
var _key: Node3D
var _light: OmniLight3D


func _ready() -> void:
	remember()
	_frame = pivot(HOLE + Vector3(-0.42, 0.06, 0.03))
	var middle := Vector3(0.42, 0, 0.02)
	rounded(Vector3(0.84, 1.1, 0.04), 0.01, middle, "hotel_gold", _frame)
	rounded(Vector3(0.76, 1.02, 0.05), 0.008, middle, "hotel_walnut", _frame)
	HotelPanel.add(_frame, "portrait.jpg", Vector2(0.7, 0.933), middle + Vector3(0, 0, 0.027), 0.12)
	_cover = handle("", Vector3(0.84, 1.1, 0.08), middle, func(_player: Player) -> void: _uncover(not is_uncovered), _frame)
	_hinge = pivot(HOLE + Vector3(-DOOR.x / 2.0, 0, -0.02))
	var door_middle := Vector3(DOOR.x / 2.0, 0, 0)
	rounded(DOOR, 0.008, door_middle, "#1d2624 r0.4 m0.4", _hinge)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.44, 0.003, 0.002), door_middle + Vector3(0, side * 0.22, 0.0155), "hotel_gold", _hinge)
		box(Vector3(0.003, 0.44, 0.002), door_middle + Vector3(side * 0.22, 0, 0.0155), "hotel_gold", _hinge)
		cylinder(0.012, 0.09, Vector3(-0.002, side * 0.16, 0.012), "hotel_brass", _hinge)
	words("EVENHOLM", 0.03, door_middle + Vector3(0, 0.175, 0.018), Color("c9a050"), "deco", _hinge)
	box(Vector3(0.004, 0.016, 0.003), door_middle + Vector3(-0.03, 0.137, 0.018), "#efe6cc g0.4", _hinge)
	_dial = pivot(door_middle + Vector3(-0.03, 0.02, 0.02), _hinge)
	HotelPanel.add(_dial, "safe.png", Vector2(0.22, 0.22), Vector3.ZERO, 0.15)
	var knob := lathe([Vector2(0.03, 0), Vector2(0.027, 0.03), Vector2(0.022, 0.034), Vector2(0, 0.034)], Vector3.ZERO, "hotel_brass", _dial)
	knob.rotation.x = PI / 2.0
	_lever = pivot(door_middle + Vector3(0.17, 0.02, 0.03), _hinge)
	rounded(Vector3(0.022, 0.13, 0.018), 0.008, Vector3(0, -0.04, 0.01), "hotel_brass", _lever)
	_swing = handle("Close the safe", DOOR + Vector3(0, 0, 0.04), door_middle, func(_player: Player) -> void: _open(false), _hinge)
	_station = station("Try the safe", HINT, Vector3(0.5, 0.5, 0.08), HOLE + Vector3(0, 0, 0.0), HOLE + Vector3(-0.03, 0.02, 0.5), HOLE + Vector3(-0.03, 0.02, 0))
	_station.began.connect(_begin)
	_station.finished.connect(func() -> void:
		set_process(false)
		if is_inside_tree():
			Captions.hush(self))
	_station.pressed.connect(_on_pressed)
	_fill()
	set_process(false)
	_uncover(false, true)
	_open(false, true)


func capture() -> Variant:
	return {"open": is_open, "uncovered": is_uncovered}


func restore(state: Variant) -> void:
	_uncover((state as Dictionary).uncovered, true)
	_open((state as Dictionary).open, true)


func _fill() -> void:
	# A shelf with the master key on it, over a letter.
	_light = lamp(HOLE + Vector3(0, 0.2, -0.05), Color("ffcf90"), 0.5, 0.75)
	_key = pivot(HOLE + Vector3(0.05, 0.005, -0.13))
	_key.add_child(Hotel.make_key("master"))
	Blocks.light_from_probes(_key)
	var take := handle("Take the master key", Vector3(0.12, 0.06, 0.18), Vector3(0, 0.03, 0), func(player: Player) -> void:
		if not _key.visible:
			return
		_key.visible = false
		sound("hotel_tumbler", _key.position, -4.0, 0.7)
		Hands.of(player).take(Hotel.make_key("master"))
		Captions.say(self, "The master key opens every guest room."), _key)
	take.name = "TakeKey"
	_key.visibility_changed.connect(func() -> void: take.enabled = _key.visible)
	var letter := Document.new()
	letter.name = "Letter"
	letter.text = "hotel_phones/letter"
	letter.position = HOLE + Vector3(-0.02, -0.235, -0.185)
	letter.rotation.y = -0.1
	add_child(letter)


func _uncover(now: bool, instant := false) -> void:
	is_uncovered = now
	_cover.prompt = "Close the portrait" if now else "Swing the portrait aside"
	var turn := deg_to_rad(-158.0) if now else 0.0
	_refresh()
	if instant:
		_frame.rotation.y = turn
		return
	sound("door_open", _frame.position, -16.0, 1.4)
	create_tween().tween_property(_frame, "rotation:y", turn, 0.8).set_trans(Tween.TRANS_SINE)


func _open(now: bool, instant := false) -> void:
	is_open = now
	_light.visible = now
	_refresh()
	var turn := deg_to_rad(-112.0) if now else 0.0
	if not now and not instant and not _key.visible and not Hands.has(self, "room_key:master"):
		_key.visible = true # So that it can always be taken again.
	if instant:
		_hinge.rotation.y = turn
		return
	sound("hotel_safe", HOLE, -4.0, 1.0 if now else 1.2)
	create_tween().tween_property(_hinge, "rotation:y", turn, 1.1).set_trans(Tween.TRANS_SINE).set_delay(0.4 if now else 0.0)


## Only what can be reached can be pointed at.
func _refresh() -> void:
	for pair: Array in [[_station, is_uncovered and not is_open], [_swing, is_open]]:
		(pair[0] as Interactable).enabled = pair[1]
		(pair[0] as Interactable).collision_layer = Interactable.LAYER if pair[1] else 0


func _begin() -> void:
	set_numbers.clear()
	_lever.rotation.z = 0.0
	set_process(true)
	_say_numbers()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra"):
		_station.leave()
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"fire"):
		set_number()
	elif event is InputEventMouseButton and event.is_pressed():
		var wheel := (event as InputEventMouseButton).button_index
		if wheel == MOUSE_BUTTON_WHEEL_UP or wheel == MOUSE_BUTTON_WHEEL_DOWN:
			turn(1 if wheel == MOUSE_BUTTON_WHEEL_UP else -1)


func _process(delta: float) -> void:
	var way := _station.stick().x
	if absf(way) < 0.4:
		_step_in = 0.0
		return
	_step_in -= delta
	if _step_in <= 0.0:
		var first := is_zero_approx(_step_in + delta)
		_step_in = 0.28 if first else 0.055
		turn(1 if way > 0.0 else -1)


## Turns the dial by some numbers. A good ear can tell when one is right.
func turn(steps: int) -> void:
	number = posmod(number + steps, 100)
	_dial.rotation.z = deg_to_rad(number * 3.6)
	var right := set_numbers.size() < 3 and number == NUMBERS[set_numbers.size()] and _is_so_far_right()
	sound("hotel_tumbler", HOLE, -4.0 if right else -14.0, 0.45 if right else 1.0)
	_say_numbers()


func set_number() -> void:
	set_numbers.append(number)
	sound("hotel_relay", HOLE, -10.0, 0.8)
	if set_numbers.size() < 3:
		_say_numbers()
		return
	if _is_so_far_right():
		create_tween().tween_property(_lever, "rotation:z", -PI / 2.0, 0.4)
		fact("hotel_safe")
		_station.leave()
		_open(true)
		Captions.hush(self)
		return
	_say_numbers(" The handle does not turn.")
	var tween := create_tween()
	tween.tween_property(_lever, "rotation:z", -0.15, 0.08)
	tween.tween_property(_lever, "rotation:z", 0.0, 0.12)
	set_numbers.clear()


func _is_so_far_right() -> bool:
	return set_numbers == NUMBERS.slice(0, set_numbers.size())


func _say_numbers(more := "") -> void:
	var shown := PackedStringArray()
	for one: int in set_numbers:
		shown.append(str(one))
	if more.is_empty():
		shown.append("[ %d ]" % number)
	Captions.say(self, "    ".join(shown) + more, 60.0 if more.is_empty() else 3.0)
