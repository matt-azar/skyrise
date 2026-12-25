class_name HauntedDumbwaiter
extends HauntedProp
## One end of the house's dumbwaiter. What goes in at one end comes out at the
## other. Sent empty, it brings back something left at the other end.

const GROUP := &"haunted_dumbwaiter"
const CAR := Vector3(0, 1.06, 0.18)

var load_held: Held

var _doors: Array[Node3D] = []
var _car: Node3D
var _here := true
var _busy := false
var _handle: Interactable
var _odd := {}
var _rumble: AudioStreamPlayer3D


func _ready() -> void:
	add_to_group(GROUP)
	_car = pivot(CAR)
	box(Vector3(0.62, 0.02, 0.26), Vector3(0, -0.01, 0), "#5a4028 r0.8", _car)
	for y: float in [0.0, 0.31]: # Two leaves that part up and down.
		var leaf := pivot(Vector3(0, 1.055 + y, 0.315))
		for i: int in 5:
			box(Vector3(0.67, 0.056, 0.014), Vector3(0, 0.032 + 0.061 * i, 0), "#3a2418 r0.5", leaf)
		if y == 0.0:
			lathe([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.018, 0.018), Vector2(0, 0.024)], Vector3(0, 0.27, 0.01), "haunted_brass", leaf).rotation.x = PI / 2.0
		_doors.append(leaf)
	tube([Vector3(0.31, 1.72, 0.33), Vector3(0.31, 1.2, 0.34)], 0.007, "#a08c60 r1")
	ball(0.018, Vector3(0.31, 1.18, 0.34), "haunted_brass")
	_handle = handle("", Vector3(0.62, 0.64, 0.14), Vector3(-0.03, 1.37, 0.3), _use)
	handle("Pull the rope", Vector3(0.09, 0.62, 0.12), Vector3(0.32, 1.45, 0.35), func(_by: Player) -> void: send())
	_rumble = loop("loop_hotel_dumbwaiter", Vector3(0, 1.4, 0.2), -10.0, 10.0)
	_open(true, 0.0)
	_label()


func _process(_delta: float) -> void:
	_label()


func _label() -> void:
	var carried := Hands.carried(self) if is_inside_tree() else null
	_handle.enabled = _here and not _busy
	_handle.prompt = "Take the " + load_held.title.to_lower() if load_held != null else "Look: " + String(_odd.title).to_lower() if not _odd.is_empty() \
			else "Put it in" if carried != null else "Dumbwaiter"


func _use(player: Player) -> void:
	if load_held != null:
		var given := load_held
		load_held = null
		given.get_parent().remove_child(given)
		given.scale = Vector3.ONE
		Hands.of(player).take(given)
		return
	if not _odd.is_empty():
		Captions.say(self, _odd.says)
		_clear()
		return
	if Hands.of(player).item == null:
		Captions.say(self, "Put something in, then pull the rope to send it.")
		return
	_put(Hands.of(player).give())
	sound("hotel_china", CAR, -14.0)


func _put(held: Held) -> void:
	load_held = held
	_car.add_child(held)
	held.transform = Transform3D.IDENTITY


## Sends the car away. It comes back here with an oddity, unless it carries
## something, which then arrives at the other end.
func send() -> void:
	if _busy:
		return
	_busy = true
	_open(false)
	_rumble.play()
	var carried := load_held
	var trip := create_tween()
	trip.tween_interval(0.6)
	trip.tween_callback(func() -> void:
		if carried != null:
			load_held = null
			_car.remove_child(carried)
		_clear())
	trip.tween_interval(3.4)
	trip.tween_callback(func() -> void:
		_rumble.stop()
		_busy = false
		sound("hotel_bell_far", CAR, -8.0)
		if carried == null:
			_surprise()
			_open(true)
			return
		var other := _other()
		if other == null or other.load_held != null: # Nowhere to go.
			_put(carried)
			_open(true)
			return
		other._arrive(carried)
		_open(true)
		Captions.say(self, "It has gone to the %s." % ("dining room" if global_position.z < 5.0 else "kitchen")))


func _arrive(held: Held) -> void:
	_clear()
	_put(held)
	_open(true)
	sound("hotel_bell_far", CAR, -4.0)


func _other() -> HauntedDumbwaiter:
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node != self:
			return node as HauntedDumbwaiter
	return null


func _surprise() -> void:
	var listed: Array = HauntedSupper.data().arrivals
	var i := randi() % listed.size()
	_odd = {"title": listed[i][0], "says": listed[i][1]}
	var thing := pivot(Vector3.ZERO, _car)
	thing.name = "Odd"
	match i:
		0: HotelFood.turned(thing, [0.0, 0.0, 0.05, 0.0, 0.07, 0.01, 0.022, 0.012, 0.036, 0.06, 0.034, 0.06, 0.02, 0.016, 0.0, 0.016], Vector3.ZERO, HauntedSupper.CHINA)
		1:
			HotelFood.soft(thing, Vector3(0.09, 0.07, 0.25), 0.03, Vector3(0, 0.035, 0.03), "#14100e r0.3")
			HotelFood.soft(thing, Vector3(0.085, 0.22, 0.1), 0.03, Vector3(0, 0.13, -0.045), "#14100e r0.3")
		2: HotelFood.box(thing, Vector3(0.13, 0.002, 0.09), Vector3(0, 0.002, 0), "#d8ceb0 r1").rotation.y = 0.3
		3: HauntedSupper.candle(thing, 0.05)
		4:
			var outline := PackedVector2Array([Vector2(-0.03, -0.1), Vector2(0.03, -0.1), Vector2(0.05, 0.04), Vector2(0.03, 0.1), Vector2(-0.03, 0.1), Vector2(-0.05, 0.04)])
			HotelFood.mesh(thing, HauntedShapes.prism(outline, 0.05, Blocks.material("haunted_silver")), Vector3(0, 0.025, 0)).rotation.x = -PI / 2.0
			HotelFood.mesh(thing, HauntedShapes.prism(outline, 0.012, Blocks.material("haunted_brass")), Vector3(0, 0.056, 0)).rotation.x = -PI / 2.0
		6: HotelFood.cake_slice(thing)
		7: HotelFood.turned(thing, [0.05, 0.0, 0.048, 0.006, 0.03, 0.03, 0.026, 0.05, 0.01, 0.062, 0.008, 0.11, 0.0, 0.115], Vector3.ZERO, "haunted_brass")


func _clear() -> void:
	_odd = {}
	for old: Node in _car.get_children():
		if String(old.name).begins_with("Odd"):
			old.queue_free()


func _open(now: bool, seconds := 0.5) -> void:
	for i: int in 2:
		var to := 1.055 + 0.31 * i + ((-0.29 if i == 0 else 0.29) if now else 0.0)
		if seconds > 0.0:
			create_tween().tween_property(_doors[i], ^"position:y", to, seconds).set_trans(Tween.TRANS_SINE)
		else:
			_doors[i].position.y = to
	if seconds > 0.0:
		sound("hotel_hatch", CAR, -10.0)
