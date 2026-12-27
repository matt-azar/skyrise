class_name LabFrontBalance
extends Prop
## The weighing bench: an equal-arm balance, twelve brass weights and seven things
## to weigh. The thing goes on the left pan and weights on the right until the beam
## comes to rest level, and then it can be written in the ledger.

const KEYS := "[A] [D]  Choose     [E]  Put on or take off     [R]  Write it down     [Esc]  Leave"
const TOP := 0.9 # The bench's surface.
const MIDDLE := Vector3(-0.1, 1.32, -0.12) # The knife edge the beam rocks on.
const ARM := 0.17
const HANG := 0.27
## How hard the beam's own weight pulls it level, in newton meters for each radian.
## With this, one gram moves the pointer two marks.
const STIFF := 0.077
const BEAM := 0.009 # Moment of inertia, in kilogram square meters.
const DAMPING := 0.34
const STOP := deg_to_rad(6.6)
const GRAVITY := 9.81
const MARK := deg_to_rad(0.62)
const BOX := Vector3(0.42, TOP, 0.1)
## Where the things stand, in two rows.
const PLACES: Array[Vector2] = [Vector2(-0.69, 0.05), Vector2(-0.56, 0.04), Vector2(-0.44, 0.07), Vector2(-0.72, 0.2), Vector2(-0.62, 0.21), Vector2(-0.51, 0.2), Vector2(-0.4, 0.2)]
## Grams, place in the box and place on the pan.
const WEIGHTS: Array[Array] = [
	[500, Vector2(-0.17, -0.05), Vector2(0, 0)], [200, Vector2(-0.1, -0.05), Vector2(-0.042, 0.012)], [200, Vector2(-0.04, -0.05), Vector2(0.042, 0.012)],
	[100, Vector2(0.015, -0.05), Vector2(0, -0.041)], [50, Vector2(0.063, -0.05), Vector2(0.031, -0.037)], [20, Vector2(0.106, -0.05), Vector2(-0.03, -0.036)],
	[20, Vector2(0.146, -0.05), Vector2(0, 0.037)], [10, Vector2(-0.15, 0.035), Vector2(0.022, 0.041)], [5, Vector2(-0.09, 0.035), Vector2(-0.02, 0.045)],
	[2, Vector2(-0.03, 0.035), Vector2(0.053, -0.019)], [2, Vector2(0.03, 0.035), Vector2(-0.053, -0.019)], [1, Vector2(0.09, 0.035), Vector2(0.041, 0.04)]]
## Id, name and grams. The paperweight loses one each time it is written down.
const THINGS: Array[Array] = [["lead", "Lead", 454], ["feathers", "Feathers", 454], ["duck", "Duck, rubber", 57], ["egg", "Egg, hard", 61],
	["watch", "Pocket watch", 96], ["jar", "Jar, empty", 312], ["paperweight", "Paperweight", 214]]

var ledger: LabFrontLedger
var angle := 0.0
var speed := 0.0
var is_level := false
## How often the paperweight has been written down.
var paperweights := 0

var _items: Array[Item] = []
var _picked := 0
var _station: PropStation
var _beam: Node3D
var _pans: Array[Node3D] = []
var _tag: Label3D
var _still := 0.0
var _was_low := false


## Something on the bench that goes on a pan.
class Item:
	var id := ""
	var title := ""
	var grams := 0
	var node: Node3D
	var home: Vector3
	var spot: Vector3
	var is_weight := false
	var is_on := false
	var landed := false
	var high := 0.05


func _ready() -> void:
	remember()
	_build_balance()
	await FloorManager.breathe(self)
	_build_weights()
	await FloorManager.breathe(self)
	_build_things()
	ledger = LabFrontLedger.new()
	ledger.name = "Ledger"
	ledger.text = "lab_front/ledger"
	ledger.position = Vector3(-0.08, TOP + 0.034, 0.215)
	ledger.rotation.y = 0.06
	add_child(ledger)
	_tag = words("", 0.026, Vector3.ZERO, Color("fff6dc"), "sign")
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.no_depth_test = true
	_tag.outline_size = 14
	_tag.outline_modulate = Color("26282a")
	_tag.hide()
	_station = station("Weigh something", KEYS,
			Vector3(1.1, 0.5, 0.24), Vector3(-0.1, 1.24, -0.12), Vector3(-0.045, 1.5, 0.92), Vector3(-0.045, 1.06, 0.0))
	_station.field_of_view = 48.0
	_station.wants_mouse = true
	_station.began.connect(func() -> void:
		_station.say_hint(KEYS)
		set_process(true)
		_pick(_picked))
	_station.finished.connect(func() -> void: _tag.hide())
	_station.pressed.connect(_on_pressed)
	_pose()
	set_process(false)


func capture() -> Dictionary:
	var on: Array = []
	for i: int in _items.size():
		if _items[i].is_on:
			on.append(i)
	return {"on": on, "entries": ledger.entries, "paperweights": paperweights}


func restore(state: Dictionary) -> void:
	paperweights = int(state.get("paperweights", 0))
	_items[-1].grams = maxi(int(THINGS[-1][2]) - paperweights, 1)
	ledger.entries = (state.get("entries", []) as Array).duplicate(true)
	ledger.rewrite()
	for item: Item in _items:
		if item.is_on:
			_move(item, false, true)
	for i: Variant in state.get("on", []):
		if int(i) < _items.size():
			_move(_items[int(i)], true, true)
	angle = clampf(_turning() / STIFF, -STOP, STOP)
	speed = 0.0
	_was_low = true
	_pose()


## Grams that have landed on the left pan (the thing) or the right one (the weights).
func load_on(weights: bool) -> int:
	var total := 0
	for item: Item in _items:
		if item.landed and item.is_weight == weights:
			total += item.grams
	return total


func thing_on() -> String:
	for item: Item in _items:
		if item.is_on and not item.is_weight:
			return item.id
	return ""


## Puts a thing or a weight, by its place in the list, on its pan or back.
func toggle(index: int) -> void:
	var item := _items[index]
	if not item.is_on and not item.is_weight:
		for other: Item in _items:
			if other.is_on and not other.is_weight:
				_move(other, false)
	_move(item, not item.is_on)
	_tell()


## The place in the list of a thing by its id, or of the n-th weight of so many grams.
func index_of(id: String, nth := 0) -> int:
	for i: int in _items.size():
		if _items[i].id == id:
			if nth == 0:
				return i
			nth -= 1
	return -1


func write_down() -> bool:
	if thing_on().is_empty():
		_station.say_hint("There is nothing on the left pan.")
	elif not is_level:
		var short := load_on(false) - load_on(true)
		_station.say_hint("Wait until it rests level." if short == 0 else "The weights are too %s. It has to balance first." % ("light" if short > 0 else "heavy"))
	else:
		var item := _items[index_of(thing_on())]
		ledger.write(item.title, item.grams)
		sound("pen_scratch", ledger.position, -8.0)
		Captions.say(self, "%s: %d g. Written down." % [item.title, item.grams], 3.0)
		if item.id == "paperweight":
			paperweights += 1
			item.grams = maxi(int(THINGS[-1][2]) - paperweights, 1)
			_still = 0.0
			is_level = false
			set_process(true)
		SecretLab.stamp(self, "weights")
		return true
	sound("lab_front_tick", MIDDLE, -8.0)
	return false


func _tell() -> void:
	var grams := 0
	for item: Item in _items:
		if item.is_on and item.is_weight:
			grams += item.grams
	_station.say_hint("Weights on the right: %d g     [E]  Put on or take off     [R]  Write it down" % grams)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var near := _under((event as InputEventMouseMotion).position)
		if near >= 0 and near != _picked:
			_pick(near)
	elif event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var near := _under((event as InputEventMouseButton).position)
		if near >= 0:
			_pick(near)
			toggle(near)
		elif _camera().unproject_position(ledger.global_position).distance_to((event as InputEventMouseButton).position) < _screen(0.13):
			write_down()
	elif event.is_action_pressed(&"left"):
		_step(-1)
	elif event.is_action_pressed(&"right"):
		_step(1)
	elif event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
		toggle(_picked)
	elif event is InputEventKey and event.is_pressed() and not event.is_echo() and (event as InputEventKey).physical_keycode == KEY_R:
		write_down()


## Things from left to right, then the weights from heavy to light.
func _step(way: int) -> void:
	var order := range(WEIGHTS.size(), _items.size()) + range(WEIGHTS.size())
	_pick(order[posmod(order.find(_picked) + way, order.size())])
	sound("lab_front_tick", _items[_picked].home, -22.0, 1.4)


func _pick(index: int) -> void:
	_picked = index
	var item := _items[index]
	_tag.text = "%d g" % item.grams if item.is_weight else item.title
	_tag.show()


func _camera() -> Camera3D:
	return get_viewport().get_camera_3d()


## How many pixels so many meters are, at the middle of the bench.
func _screen(meters: float) -> float:
	var camera := _camera()
	var from := to_global(Vector3(0, 1.0, 0))
	return camera.unproject_position(from).distance_to(camera.unproject_position(from + camera.global_basis.x * meters))


func _under(mouse: Vector2) -> int:
	var camera := _camera()
	var best := _screen(0.05)
	var found := -1
	for i: int in _items.size():
		var item := _items[i]
		var middle := camera.unproject_position(item.node.global_position + Vector3.UP * item.high * 0.4)
		var away := middle.distance_to(mouse) * (1.0 if not item.is_weight or item.grams > 20 else 1.4)
		if away < best:
			best = away
			found = i
	return found


func _move(item: Item, on: bool, instant := false) -> void:
	item.is_on = on
	item.landed = false
	is_level = false
	_still = 0.0
	set_process(true)
	var parent: Node3D = _pans[1 if item.is_weight else 0] if on else self
	var goal := item.spot if on else item.home
	item.node.reparent(parent)
	var from := item.node.position
	if instant:
		item.node.position = goal
		item.landed = on
		return
	sound("lab_front_lift" if item.is_weight else "lab_front_tick", item.home, -12.0, _pitch(item))
	var move := create_tween()
	move.tween_method(func(done: float) -> void:
		item.node.position = from.lerp(goal, done) + Vector3.UP * sin(done * PI) * 0.09, 0.0, 1.0, 0.32).set_trans(Tween.TRANS_SINE)
	move.tween_callback(func() -> void:
		if item.is_on == on:
			item.landed = on
			sound("lab_front_weight" if item.is_weight else "lab_front_put", item.home, -10.0, _pitch(item)))


func _pitch(item: Item) -> float:
	return clampf(1.5 - 0.22 * log(float(item.grams)) / log(10.0) * 1.5, 0.6, 1.5) if item.is_weight else randf_range(0.92, 1.08)


## What turns the beam, in newton meters. Positive sinks the left pan.
func _turning() -> float:
	return GRAVITY * ARM * (load_on(false) - load_on(true)) / 1000.0


func _process(delta: float) -> void:
	var inertia := BEAM + (load_on(false) + load_on(true)) / 1000.0 * ARM * ARM
	var steps := 4
	for i: int in steps:
		var push := _turning() * cos(angle) - STIFF * sin(angle) - 2.0 * DAMPING * sqrt(STIFF * inertia) * speed
		speed += push / inertia * delta / steps
		angle += speed * delta / steps
		if absf(angle) > STOP: # The beam's end meets its rest.
			angle = signf(angle) * STOP
			if absf(speed) > 0.12:
				sound("lab_front_tick", MIDDLE, linear_to_db(clampf(absf(speed) * 0.35, 0.02, 0.4)), 0.8)
			speed *= -0.18
	_pose()
	var quiet := absf(speed) < 0.006 and (absf(angle) < MARK * 0.4 or absf(angle) > STOP * 0.98 or load_on(false) != load_on(true))
	_still = _still + delta if quiet else 0.0
	var moving := _items.any(func(item: Item) -> bool: return item.is_on != item.landed)
	if _still > 0.5 and not moving:
		var now := load_on(false) == load_on(true)
		if now and not is_level and load_on(false) > 0 and not _was_low:
			sound("lab_front_level", MIDDLE, -14.0)
			if _station.in_use():
				_station.say_hint("It balances: %d g     [R]  Write it down" % load_on(true))
		is_level = now
		_was_low = now
		if not _station.in_use():
			set_process(false)
	elif not quiet or moving:
		_was_low = false
		is_level = false
	if _station.in_use():
		var item := _items[_picked]
		_tag.global_position = item.node.global_position + Vector3.UP * (item.high + 0.03)


func _pose() -> void:
	_beam.rotation.z = angle
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		_pans[i].position = MIDDLE + Vector3(side * ARM * cos(angle), side * ARM * sin(angle) - HANG, 0)
		_pans[i].rotation.z = -speed * 0.25


func _build_balance() -> void:
	var base := MIDDLE * Vector3(1, 0, 1)
	var still: Array = []
	var add := func(mesh: Mesh, at: Vector3, turn := Vector3.ZERO) -> void:
		still.append([mesh, LabFrontKit.at(at.x, at.y, at.z, turn)])
	add.call(LabFrontKit.soft(Vector3(0.54, 0.05, 0.24), 0.008, "walnut"), base + Vector3(0, TOP + 0.025, 0))
	add.call(LabFrontKit.soft(Vector3(0.12, 0.03, 0.005), 0.002, "walnut"), base + Vector3(-0.12, TOP + 0.025, 0.121))
	add.call(Blocks.cylinder_mesh(Vector3(0.012, 0.012, 0.012), "brass"), base + Vector3(-0.12, TOP + 0.025, 0.128), Vector3(PI / 2.0, 0, 0))
	for x: float in [-0.24, 0.24]: # Leveling feet
		add.call(Blocks.cylinder_mesh(Vector3(0.03, 0.012, 0.03), "brass"), base + Vector3(x, TOP + 0.056, 0.09))
	var column := PackedVector2Array([Vector2(0.045, 0), Vector2(0.045, 0.008), Vector2(0.022, 0.02), Vector2(0.013, 0.04), Vector2(0.011, 0.19), Vector2(0.017, 0.2), Vector2(0.017, 0.208),
		Vector2(0.01, 0.22), Vector2(0.009, 0.335), Vector2(0.016, 0.345), Vector2(0.016, 0.352), Vector2(0, 0.356)])
	add.call(Shapes.lathe(column, Blocks.material("brass")), Vector3(base.x, TOP + 0.05, base.z - 0.03))
	add.call(Blocks.box_mesh(Vector3(0.012, 0.02, 0.05), "brass"), MIDDLE + Vector3(0, -0.012, -0.01))
	add.call(Blocks.box_mesh(Vector3(0.106, 0.05, 0.004), "brass"), Vector3(base.x, 0.956 + 0.025, base.z + 0.022))
	for x: float in [-0.15, 0.15]: # Rests that stop the beam
		add.call(Shapes.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(x * 0.6, 0.012, 0), Vector3(x * 0.97, 0.05, 0), Vector3(x * 0.97, 0.083, 0)]), 0.004, Blocks.material("brass"), 6), Vector3(MIDDLE.x, MIDDLE.y - 0.12, MIDDLE.z - 0.03))
	part(LabFrontKit.join(still), Vector3.ZERO)
	part(LabFrontKit.picture("scale"), Vector3(base.x, 0.956 + 0.0225, base.z + 0.0245)).visibility_range_end = 0.0
	part(LabFrontKit.picture("standard_weights", 1.3), BOX + Vector3(0, 0.075, -0.1355)).rotation.x = -0.244
	_beam = pivot(MIDDLE)
	var truss := PackedVector2Array([Vector2(-0.176, -0.004), Vector2(-0.09, -0.011), Vector2(0, -0.016), Vector2(0.09, -0.011), Vector2(0.176, -0.004), Vector2(0.176, 0.004), Vector2(0.09, 0.008), Vector2(0, 0.026), Vector2(-0.09, 0.008), Vector2(-0.176, 0.004)])
	var moving: Array = [[Shapes.prism(truss, 0.007, Blocks.material("brass")), LabFrontKit.at(0, 0, 0)],
		[Shapes.prism(PackedVector2Array([Vector2(-0.0045, 0), Vector2(0.0045, 0), Vector2(0.0008, -0.335), Vector2(-0.0008, -0.335)]), 0.002, Blocks.material("#1c1a17 r0.4")), LabFrontKit.at(0, 0, 0.031)],
		[Blocks.cylinder_mesh(Vector3(0.016, 0.066, 0.016), "chrome"), LabFrontKit.at(0, 0, 0, Vector3(PI / 2.0, 0, 0))]]
	for side: float in [-1.0, 1.0]:
		moving.append([Blocks.cylinder_mesh(Vector3(0.008, 0.024, 0.008), "chrome"), LabFrontKit.at(side * ARM, 0, 0, Vector3(PI / 2.0, 0, 0))])
		moving.append([Blocks.cylinder_mesh(Vector3(0.014, 0.012, 0.014), "brass"), LabFrontKit.at(side * 0.186, 0, 0, Vector3(0, 0, PI / 2.0))])
	part(LabFrontKit.join(moving), Vector3.ZERO, _beam)
	var pan: Array = [[Shapes.lathe(PackedVector2Array([Vector2(0, -0.006), Vector2(0.05, -0.005), Vector2(0.072, 0.002), Vector2(0.079, 0.01), Vector2(0.079, 0.012), Vector2(0.071, 0.005), Vector2(0.05, 0), Vector2(0, 0)]), Blocks.material("brass")), Transform3D.IDENTITY],
		[Blocks.cylinder_mesh(Vector3(0.008, 0.03, 0.008), "brass"), LabFrontKit.at(0, HANG - 0.02, 0)]]
	for i: int in 3:
		var out := Vector3(sin(i * TAU / 3.0 + PI), 0, cos(i * TAU / 3.0 + PI)) * 0.076
		pan.append([Shapes.tube(PackedVector3Array([out + Vector3.UP * 0.01, out * 0.5 + Vector3.UP * 0.13, Vector3(0, HANG - 0.03, 0)]), 0.0013, Blocks.material("brass"), 5), Transform3D.IDENTITY])
	var pan_mesh := LabFrontKit.join(pan)
	for i: int in 2:
		var made := pivot(Vector3.ZERO)
		part(pan_mesh, Vector3.ZERO, made)
		_pans.append(made)


func _build_weights() -> void:
	for i: int in WEIGHTS.size():
		var item := Item.new()
		item.is_weight = true
		item.grams = WEIGHTS[i][0]
		item.id = str(item.grams)
		item.title = "%d g" % item.grams
		var r := pow(item.grams / 8.4 / (2.4 * PI), 1.0 / 3.0) / 100.0
		var tall := r * 2.4
		item.high = tall * 1.5
		var place: Vector2 = WEIGHTS[i][1]
		item.home = BOX + Vector3(place.x, 0.022, place.y)
		var spot: Vector2 = WEIGHTS[i][2]
		item.spot = Vector3(spot.x, 0.0005, spot.y)
		item.node = pivot(item.home)
		var outline := PackedVector2Array([Vector2(0, 0), Vector2(r * 0.94, 0), Vector2(r, r * 0.08), Vector2(r, tall * 0.94), Vector2(r * 0.92, tall), Vector2(r * 0.34, tall * 1.02),
			Vector2(r * 0.26, tall * 1.15), Vector2(r * 0.46, tall * 1.27), Vector2(r * 0.44, tall * 1.42), Vector2(0, tall * 1.5)])
		part(Shapes.lathe(outline, Blocks.material("brass"), 18 if item.grams >= 100 else 12), Vector3.ZERO, item.node)
		if item.grams >= 20:
			words(str(item.grams), r * 0.95, Vector3(0, tall * 0.5, r + 0.0006), Color("3a2c10"), "serif_bold", item.node).visibility_range_end = 3.0
		_items.append(item)


func _build_things() -> void:
	for i: int in THINGS.size():
		var item := Item.new()
		item.id = THINGS[i][0]
		item.title = THINGS[i][1]
		item.grams = THINGS[i][2]
		item.home = Vector3(PLACES[i].x, TOP + 0.002, PLACES[i].y)
		item.node = pivot(item.home)
		_items.append(item)
		var on := item.node
		match item.id:
			"lead":
				rounded(Vector3(0.036, 0.034, 0.036), 0.003, Vector3(0, 0.017, 0), "#6c7074 r0.45 m0.6", on).rotation.y = 0.3
				var stamp := words("1 LB", 0.013, Vector3(0.0054, 0.017, 0.0175).rotated(Vector3.UP, 0.0), Color("2c2e30"), "sign", on)
				stamp.rotation.y = 0.3
				item.high = 0.035
			"feathers":
				var sack: Array = [[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.045, 0.003), Vector2(0.062, 0.03), Vector2(0.056, 0.065), Vector2(0.03, 0.09), Vector2(0.012, 0.1), Vector2(0.012, 0.106), Vector2(0.026, 0.125), Vector2(0.021, 0.126), Vector2(0, 0.108)]), Blocks.material("#d8ccaf r0.95"), 14), Transform3D.IDENTITY],
					[Shapes.lathe(PackedVector2Array([Vector2(0.012, 0.098), Vector2(0.016, 0.102), Vector2(0.012, 0.107)]), Blocks.material("#8f3328 r0.9"), 12), Transform3D.IDENTITY],
					[Shapes.sphere(Vector3(0.008, 0.035, 0.014), Blocks.material("#f4f0e6 r0.9"), 8), LabFrontKit.at(0.012, 0.13, 0, Vector3(0, 0, -0.5))]]
				part(LabFrontKit.join(sack), Vector3.ZERO, on).visibility_range_end = 0.0
				item.high = 0.13
			"duck":
				var duck := (load("res://art/models/rubber_duck_toy/rubber_duck_toy.gltf") as PackedScene).instantiate() as Node3D
				duck.scale = Vector3.ONE * 0.29
				duck.rotation.y = 0.5
				on.add_child(duck)
				Blocks.light_from_probes(duck)
				item.high = 0.085
			"egg":
				part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.012, 0.0015), Vector2(0.02, 0.01), Vector2(0.022, 0.021), Vector2(0.019, 0.036), Vector2(0.011, 0.05), Vector2(0.005, 0.0555), Vector2(0, 0.057)]), Blocks.material("#e3cfb2 r0.7"), 18), Vector3.ZERO, on)
				item.high = 0.057
			"watch":
				var case := cylinder(0.024, 0.011, Vector3(0, 0.0055, 0), "brass", on)
				case.add_child(_flat("clock", 0.142, Vector3(0, 0.0062, 0)))
				part(Shapes.lathe(PackedVector2Array([Vector2(0.021, 0), Vector2(0.0245, 0), Vector2(0.0225, 0.0025), Vector2(0.021, 0.0015)]), Blocks.material("brass")), Vector3(0, 0.0108, 0), on)
				cylinder(0.004, 0.009, Vector3(0, 0.0055, -0.028), "brass", on).rotation.x = PI / 2.0
				var chain: Array[Vector3] = [Vector3(0, 0.005, -0.032), Vector3(0.012, 0.002, -0.042), Vector3(0.03, 0.002, -0.036), Vector3(0.036, 0.002, -0.015), Vector3(0.03, 0.002, 0.01)]
				tube(chain, 0.0015, "brass", on)
				item.high = 0.015
			"jar":
				part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.036, 0.001), Vector2(0.039, 0.006), Vector2(0.039, 0.078), Vector2(0.032, 0.09), Vector2(0.032, 0.094)]), Blocks.material("#cfdcd4 r0.06 a0.28"), 20), Vector3.ZERO, on)
				cylinder(0.034, 0.016, Vector3(0, 0.1, 0), "#a9a595 r0.35 m0.8", on)
				box(Vector3(0.036, 0.02, 0.001), Vector3(0, 0.045, 0.0392), "#e6dfc9 r0.9", on)
				words("EMPTY", 0.009, Vector3(0, 0.045, 0.0402), LabFrontKit.INK, "typed", on).visibility_range_end = 3.0
				item.high = 0.11
			"paperweight":
				var shard := part(Shapes.prism(PackedVector2Array([Vector2(-0.031, -0.012), Vector2(-0.012, -0.026), Vector2(0.02, -0.022), Vector2(0.034, 0.003), Vector2(0.017, 0.022), Vector2(-0.014, 0.027), Vector2(-0.034, 0.012)]), 0.013, Blocks.material("#c3bfd2 r0.12 m0.95")), Vector3(0, 0.0075, 0), on)
				shard.rotation = Vector3(-PI / 2.0, 0.0, 0.4)
				item.high = 0.02


func _flat(picture: String, scale_by: float, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = LabFrontKit.disc(picture, scale_by)
	node.position = at
	node.rotation.x = -PI / 2.0
	return node
