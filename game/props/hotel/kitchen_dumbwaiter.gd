class_name HotelDumbwaiter
extends Prop
## One hatch of the dumbwaiter between the kitchen and the two pantries. All
## three share one car, which the kitchen's hatch keeps track of. Now and then
## the car comes with something nobody sent.

const GROUP := &"hotel_dumbwaiter"
const STOREYS: Array[int] = [0, 2, 3]
const LEVEL := 22
const SECONDS_PER_STOREY := 3.5
const FLOOR := 0.87
const OPENING := Vector2(0.7, 0.75)
const ODD: Array[Array] = [
	["glove", "One glove", "Left hand. Somebody waved with it, by the feel."],
	["cake_candle", "Slice of cake with a candle", "The candle is lit. It has not burned down at all."],
	["umbrella", "Wet umbrella", "Still dripping. It has not rained."],
	["cup_warm", "Half a cup of tea", "Half drunk, and still hot."],
	["bell_push", "Doorbell", "Not wired to anything. Please do not answer it."],
	["note", "Folded note", "It says: Please stop sending these up."],
]

@export var storey := 0

var is_open := false

## The rest is only used by the kitchen's hatch.
var car := 0.0
var bound_for := 0
var load_item: Held
var odd_chance := 0.3
var _odd_next := 0
var _since_odd := 60.0
var _rumble: AudioStreamPlayer3D

var _door: Node3D
var _door_handle: Interactable
var _shelf: Node3D
var _shelf_handle: Interactable
var _needle: Node3D
var _tween: Tween


func _ready() -> void:
	add_to_group(GROUP)
	_door = pivot(Vector3(0, FLOOR, 0.275))
	box(Vector3(OPENING.x + 0.04, OPENING.y, 0.022), Vector3(0, OPENING.y / 2.0, 0), "hotel_walnut", _door)
	for i: int in 3: # A stepped fan.
		box(Vector3(0.44 - 0.14 * i, 0.012, 0.004), Vector3(0, 0.5 + 0.05 * i, 0.013), "hotel_gold", _door)
	box(Vector3(0.012, 0.42, 0.004), Vector3(0, 0.27, 0.013), "hotel_gold", _door)
	rounded(Vector3(0.24, 0.025, 0.035), 0.008, Vector3(0, 0.06, 0.028), "hotel_brass", _door)
	_door_handle = handle("", Vector3(OPENING.x, OPENING.y, 0.06), Vector3(0, OPENING.y / 2.0, 0.015), func(_player: Player) -> void: _on_door(), _door)
	_shelf = pivot(Vector3(0, FLOOR, 0))
	_shelf_handle = handle("", Vector3(OPENING.x - 0.04, 0.4, 0.5), Vector3(0, 0.2, 0), _use_shelf, _shelf)
	for i: int in 3:
		var there := STOREYS[i]
		var at := Vector3(0.47, 1.12 + 0.13 * i, 0.302)
		var button := cylinder(0.024, 0.014, at, "hotel_gold")
		button.rotation.x = PI / 2.0
		words(str(LEVEL + there), 0.026, at + Vector3(0, 0, 0.0085), Color("2a1c10"), "deco")
		handle(("Send it to %d" if there != storey else "Call it here, to %d") % (LEVEL + there), Vector3(0.1, 0.11, 0.05), at, func(_player: Player) -> void:
			sound("button", at, -8.0)
			_master().send(there))
	# The dial over the hatch, like the ones over an elevator.
	var dial := pivot(Vector3(0, 2.5, 0.305))
	_needle = pivot(Vector3(0, -0.05, 0.012), dial)
	box(Vector3(0.008, 0.15, 0.004), Vector3(0, 0.075, 0), "#7a1c24 r0.4", _needle)
	for i: int in 3:
		var way := lerpf(0.95, -0.95, i / 2.0)
		words(str(LEVEL + STOREYS[i]), 0.034, Vector3(-sin(way) * 0.19, cos(way) * 0.17 - 0.045, 0.008), Color("e9d9a8"), "deco", dial)
	if storey == 0:
		remember()
		_rumble = loop("loop_hotel_dumbwaiter", Vector3(0, 1.4, 0), -8.0, 22.0)
		var timer := Timer.new()
		timer.wait_time = 5.0
		timer.autostart = true
		timer.timeout.connect(_maybe_send_something)
		add_child(timer)
	Blocks.light_from_probes(self)
	set_process(false)
	FloorManager.when_complete(_show)


func capture() -> Variant:
	var load_data := {}
	if load_item is HotelTray:
		load_data = {"tray": load_item.data}
	elif load_item != null and load_item.data.has("odd"):
		load_data = {"odd": load_item.data.odd}
	return {"at": bound_for, "load": load_data, "odd": _odd_next}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	bound_for = int(saved.at)
	car = float(bound_for)
	_odd_next = int(saved.odd)
	if load_item != null:
		load_item.queue_free()
		load_item = null
	var load_data: Dictionary = saved.load
	if load_data.has("tray"):
		load_item = HotelTray.new((load_data.tray as Dictionary).duplicate(true))
	elif load_data.has("odd"):
		load_item = _make_odd(int(load_data.odd))
	FloorManager.when_complete(_arrive_load)
	FloorManager.when_complete(_show_all)


func _master() -> HotelDumbwaiter:
	for hatch: Node in get_tree().get_nodes_in_group(GROUP):
		if (hatch as HotelDumbwaiter).storey == 0:
			return hatch as HotelDumbwaiter
	return self


func _hatch(there: int) -> HotelDumbwaiter:
	for hatch: Node in get_tree().get_nodes_in_group(GROUP):
		if (hatch as HotelDumbwaiter).storey == there:
			return hatch as HotelDumbwaiter
	return self


## True if the car is standing at this hatch.
func is_here() -> bool:
	var master := _master()
	return not master.is_moving() and master.bound_for == storey


# --- The hatch


func _on_door() -> void:
	if is_open:
		_slide(false)
		return
	if not is_here():
		var master := _master()
		sound("hotel_hatch", Vector3(0, 1.2, 0.3), -14.0)
		Captions.say(self, "It is on its way." if master.is_moving() and master.bound_for == storey else "The car is on %d. Press %d to call it." % [LEVEL + master.bound_for, LEVEL + storey])
		return
	_slide(true)


func _slide(now: bool) -> void:
	if now == is_open:
		return
	is_open = now
	sound("hotel_hatch", Vector3(0, 1.4, 0.3), -8.0, 1.0 if now else 0.9)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_door, "position:y", FLOOR + (OPENING.y - 0.06 if now else 0.0), 0.4).set_trans(Tween.TRANS_SINE)
	_show()


func _use_shelf(player: Player) -> void:
	var master := _master()
	var hands := Hands.of(player)
	if master.load_item == null:
		if hands.item == null:
			Captions.say(self, "Empty. It smells of toast and old rope.")
			return
		if hands.item.size.x > OPENING.x:
			Captions.say(self, "It won't fit.")
			return
		master.load_item = hands.give()
		master._arrive_load()
		sound("hotel_china", Vector3(0, FLOOR, 0), -14.0, 0.8)
	else:
		var taken := master.load_item
		master.load_item = null
		if taken.get_parent() != null:
			taken.get_parent().remove_child(taken)
		hands.take(taken)
		sound("hotel_china", Vector3(0, FLOOR, 0), -14.0, 0.9)
		if taken.data.has("odd"):
			Captions.say(self, String(ODD[int(taken.data.odd)][2]))
	_show_all()


func _show() -> void:
	if not is_inside_tree():
		return
	var master := _master()
	_door_handle.prompt = "Close the hatch" if is_open else "Open the hatch"
	_shelf_handle.enabled = is_open and is_here()
	_shelf_handle.collision_layer = Interactable.LAYER if _shelf_handle.enabled else 0
	_shelf_handle.prompt = "Put it in the dumbwaiter" if master.load_item == null else "Take the " + master.load_item.title.to_lower()
	# 22 is a storey further from 24 than 24 is from 25, but the dial spaces them evenly.
	var along := master.car / 4.0 if master.car < 2.0 else 0.5 + (master.car - 2.0) / 2.0
	_needle.rotation.z = lerpf(0.95, -0.95, along)


func _show_all() -> void:
	get_tree().call_group(GROUP, &"_show")


# --- The car


func is_moving() -> bool:
	return not is_equal_approx(car, float(bound_for))


func send(there: int) -> void:
	if there == bound_for and not is_moving():
		sound("click", Vector3(0, 1.2, 0.3), -14.0)
		_hatch(there)._slide(true)
		return
	for each: int in STOREYS:
		_hatch(each)._slide(false)
	bound_for = there
	if load_item is HotelTray:
		var hotel := Hotel.of(self)
		if hotel != null:
			hotel.tell(&"tray_sent", {"storey": there})
	_rumble.play()
	set_process(true)
	_show_all()


func _process(delta: float) -> void:
	car = move_toward(car, float(bound_for), delta / SECONDS_PER_STOREY)
	_rumble.global_position = global_position + Vector3.UP * (1.4 + 4.0 * car)
	if load_item != null:
		load_item.visible = false
	if not is_moving():
		car = float(bound_for)
		set_process(false)
		_rumble.stop()
		var hatch := _hatch(bound_for)
		if load_item == null and _since_odd > 90.0 and randf() < odd_chance:
			_send_odd()
		_arrive_load()
		hatch.sound("elevator_ding", Vector3(0, 2.4, 0.3), -10.0, 1.5)
	_show_all()


func _arrive_load() -> void:
	if load_item == null:
		return
	var shelf := _hatch(bound_for)._shelf
	if load_item.get_parent() != null:
		load_item.get_parent().remove_child(load_item)
	shelf.add_child(load_item)
	load_item.transform = Transform3D.IDENTITY
	load_item.visible = true
	Blocks.light_from_probes(load_item)


# --- Things nobody sent


func _maybe_send_something() -> void:
	_since_odd += 5.0
	if load_item != null or is_moving() or _since_odd < 240.0 or bound_for != 0 or is_open or not HotelFood.is_near(self, 12.0):
		return
	if randf() < 0.1:
		_send_odd()
		_arrive_load()
		sound("elevator_ding", Vector3(0, 2.4, 0.3), -10.0, 1.5)
		_show_all()


func _send_odd() -> void:
	_since_odd = 0.0
	load_item = _make_odd(_odd_next % ODD.size())
	_odd_next += 1


static func _make_odd(which: int) -> Held:
	var held := HotelFood.held(ODD[which][0], ODD[which][1], Vector3(0.2, 0.08, 0.2))
	held.data = {"odd": which}
	held.verb = "Look at it"
	held.on_use = func(player: Player) -> void: Captions.say(player, String(ODD[which][2]))
	match String(ODD[which][0]):
		"glove":
			HotelFood.soft(held, Vector3(0.085, 0.022, 0.1), 0.01, Vector3(0, 0.011, 0), "#e8e2d4 r0.9")
			for i: int in 4:
				HotelFood.soft(held, Vector3(0.018, 0.018, 0.075 - 0.008 * absf(i - 1.4)), 0.008, Vector3(-0.032 + 0.0215 * i, 0.01, -0.08), "#e8e2d4 r0.9").rotation.y = 0.12 * (1.5 - i)
			HotelFood.soft(held, Vector3(0.02, 0.02, 0.06), 0.009, Vector3(0.055, 0.011, -0.01), "#e8e2d4 r0.9").rotation.y = -0.7
			HotelFood.ball(held, Vector3(0.012, 0.012, 0.012), Vector3(0, 0.022, 0.035), "hotel_gold", 10)
		"cake_candle":
			HotelFood.draw(held, {"id": "cake"})
			HotelFood.disc(held, 0.003, 0.05, Vector3(0.0, 0.103, 0), "#f0c0c8 r0.5")
			HotelFood.ball(held, Vector3(0.009, 0.02, 0.009), Vector3(0, 0.14, 0), "#ffc860 g4", 10)
			held.size.y = 0.15
		"umbrella":
			HotelFood.turned(held, [0.0, 0.0, 0.006, 0.02, 0.026, 0.2, 0.034, 0.42, 0.01, 0.44, 0.0, 0.44], Vector3(-0.22, 0.035, 0), "#1c3a2c r0.25", 10).rotation.z = -PI / 2.0
			HotelFood.bar(held, [Vector3(0.2, 0.035, 0), Vector3(0.29, 0.035, 0), Vector3(0.305, 0.035, 0.02), Vector3(0.3, 0.035, 0.05)], 0.008, "hotel_walnut")
			for i: int in 5:
				HotelFood.ball(held, Vector3(0.02, 0.003, 0.016) * (1.0 + 0.4 * (i % 3)), Vector3(-0.15 + 0.07 * i, 0.002, 0.05 * sin(i * 2.4)), "#c8d8e0 r0.03 a0.45", 10)
			held.size = Vector3(0.55, 0.07, 0.12)
		"cup_warm":
			HotelFood.draw_drink(held, {"id": "tea"})
		"bell_push":
			HotelFood.turned(held, [0.0, 0.0, 0.05, 0.0, 0.048, 0.014, 0.02, 0.02, 0.0, 0.02], Vector3.ZERO, "hotel_brass")
			HotelFood.ball(held, Vector3(0.026, 0.02, 0.026), Vector3(0, 0.021, 0), "hotel_china")
			held.on_use = func(player: Player) -> void:
				Sounds.play(player.camera, "order_bell", Vector3(0, 0, -3.0), -14.0, 0.7)
				Captions.say(player, "It rang somewhere else.")
			held.verb = "Press it"
		"note":
			HotelFood.box(held, Vector3(0.11, 0.0015, 0.15), Vector3(0, 0.002, 0), "#f3ead2 r0.95")
			HotelFood.box(held, Vector3(0.11, 0.0015, 0.075), Vector3(0, 0.018, 0.037), "#f3ead2 r0.95").rotation.x = 0.45
	return held
