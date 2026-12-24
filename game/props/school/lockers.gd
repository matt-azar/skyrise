class_name SchoolLockers
extends Prop
## Six lockers in a row. Every one opens. A few have a combination, and those
## and their contents are in data/school/lockers.json.
##
## The frames are boxes in the prop's data. The doors are one repeated mesh, and
## what is inside a locker is made the first time it opens.

const COUNT := 6
const PITCH := 0.4
const DOOR := Vector3(0.384, 1.68, 0.018)
const FOOT := 0.12
const FRONT := 0.185
const OPEN := deg_to_rad(112.0)
const DIAL_AT := Vector3(0.27, 1.02, 0.012) # From a door's hinge and foot.
const NUMBERS := 40 # On a dial.
const DATA := "res://data/school/lockers.json"

@export var first := 101
## Six numbers that every bank in the long hall shares.
@export var nameless := false

static var _door: ArrayMesh
static var _data: Dictionary = {}
static var _plate: StandardMaterial3D

var opened: Array[bool] = [false, false, false, false, false, false]
var unlocked: Array = []
var taken: Array = []
var number := 0.0 # Under the pointer of the dial in use.

var _doors: MultiMesh
var _handles: Array[Interactable] = []
var _filled: Array[bool] = [false, false, false, false, false, false]
var _station: PropStation
var _which := -1
var _dial: Node3D
var _way := 0
var _turns: Array[int] = []
var _held := 0.0


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(DATA)
	return _data


func _ready() -> void:
	remember()
	set_process(false)
	if _door == null:
		_door = _make_door()
	var places: Array[Transform3D] = []
	for i: int in COUNT:
		places.append(_place(i, 0.0))
	_doors = SchoolKit.crowd(self, _door, places).multimesh
	var plates: Array[Array] = []
	for i: int in COUNT:
		var made := handle("", DOOR + Vector3(0, 0, 0.03), Vector3.ZERO, _use.bind(i))
		(made.get_child(0) as Node3D).position = Vector3(DOOR.x / 2.0, DOOR.y / 2.0, 0)
		_handles.append(made)
		_settle(i, 0.0)
		var digits := str(first + i)
		for j: int in digits.length():
			var u := digits.substr(j, 1).to_int() / 10.0
			plates.append([SchoolKit.patch(Rect2(u, 0, 0.1, 1), Vector2(0.024, 0.032), _digits()), SchoolKit.at(_x(i) + PITCH / 2.0 + (j - (digits.length() - 1) / 2.0) * 0.024, FOOT + DOOR.y + 0.055, FRONT + 0.0065)])
		if code_of(i).size() == 3 and _station == null:
			_station = station("", "[A] [D]  Turn      [Space]  Pull the latch      [Esc]  Step back", Vector3(0.01, 0.01, 0.01), Vector3(0, 0.4, 0.2), Vector3(0, 1.2, 0.7), Vector3(0, 1.2, 0))
			_station.enabled = false
			_station.pressed.connect(_on_dial)
			_station.finished.connect(_put_dial_away)
	part(SchoolKit.join(plates), Vector3.ZERO).visibility_range_end = 9.0


static func _digits() -> StandardMaterial3D:
	if _plate == null:
		_plate = StandardMaterial3D.new()
		_plate.albedo_texture = load("res://art/textures/school_digits.png") as Texture2D
		_plate.roughness = 0.5
		_plate.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _plate


func capture() -> Variant:
	return {"open": opened, "unlocked": unlocked, "taken": taken}


func restore(state: Variant) -> void:
	unlocked = state.unlocked
	taken = state.taken
	for i: int in COUNT:
		swing(i, bool(state.open[i]), true)


func number_of(which: int) -> int:
	return first + which


func code_of(which: int) -> Array:
	return [] if nameless else data().special.get(str(first + which), {}).get("code", [])


func is_locked(which: int) -> bool:
	return code_of(which).size() == 3 and not unlocked.any(func(done: float) -> bool: return int(done) == first + which)


func things_in(which: int) -> Array:
	if nameless:
		return []
	var special: Dictionary = data().special.get(str(first + which), {})
	if special.has("things"):
		return special.things
	var pool: Array = data().leftovers
	var pick: String = pool[("locker%d" % (first + which)).hash() % pool.size()]
	return [] if pick.is_empty() else [pick]


func swing(which: int, wide: bool, instant := false) -> void:
	if wide:
		_fill(which)
	var from := OPEN if opened[which] else 0.0
	var to := OPEN if wide else 0.0
	opened[which] = wide
	if instant:
		_settle(which, to)
		return
	sound("school_locker_open" if wide else "school_locker_close", Vector3(_x(which), 1.0, FRONT), -9.0, randf_range(0.94, 1.06))
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(_settle_part.bind(which), from, to, 0.4 if wide else 0.3)


func _settle_part(angle: float, which: int) -> void:
	_settle(which, angle)


func _use(_player: Player, which: int) -> void:
	if opened[which]:
		swing(which, false)
	elif is_locked(which):
		_take_dial(which)
		_station.enabled = true
		_station.use(_player)
		_station.enabled = false
	else:
		swing(which, true)


func _settle(which: int, angle: float) -> void:
	_doors.set_instance_transform(which, _place(which, angle))
	_handles[which].transform = _place(which, angle)
	_handles[which].prompt = ("Close locker" if opened[which] else "Try the dial on locker" if is_locked(which) else "Open locker") + ("" if nameless else " %d" % (first + which))


func _x(which: int) -> float:
	return (which - COUNT / 2.0) * PITCH


func _place(which: int, angle: float) -> Transform3D:
	return SchoolKit.at(_x(which) + (PITCH - DOOR.x) / 2.0, FOOT, FRONT, Vector3(0, -angle, 0))


# --- The dial

func _take_dial(which: int) -> void:
	_which = which
	number = 0.0
	_way = 0
	_turns.clear()
	var middle := Vector3(_x(which) + (PITCH - DOOR.x) / 2.0, FOOT, FRONT) + DIAL_AT
	_dial = pivot(middle + Vector3(0, 0, 0.012))
	cylinder(0.05, 0.012, Vector3.ZERO, "#17181a r0.35", _dial).rotation.x = PI / 2.0
	cylinder(0.017, 0.022, Vector3(0, 0, 0.012), SchoolKit.CHROME, _dial).rotation.x = PI / 2.0
	for i: int in NUMBERS:
		var a := TAU * i / NUMBERS
		var out := Vector3(sin(a), cos(a), 0)
		var tick := box(Vector3(0.0009, 0.007 if i % 5 == 0 else 0.004, 0.0004), out * 0.0455 + Vector3(0, 0, 0.0063), "#eceae2 r0.5 g0.5", _dial)
		tick.rotation.z = -a
		if i % 5 == 0:
			words(str(i), 0.0085, out * 0.036 + Vector3(0, 0, 0.0066), Color("eceae2"), "sign", _dial).rotation.z = -a
	var pointer := box(Vector3(0.003, 0.01, 0.003), Vector3(0, 0.057, 0), "#c22a1c r0.4 g0.6", _dial)
	pointer.reparent(self)
	pointer.name = "Pointer"
	_station.view.global_transform = global_transform * SchoolKit.at(middle.x, middle.y + 0.01, middle.z + 0.3)
	set_process(true)


func _put_dial_away() -> void:
	set_process(false)
	if _dial != null:
		_dial.queue_free()
		_dial = null
		get_node(^"Pointer").free()


func _process(delta: float) -> void:
	var stick := _station.stick().x
	if absf(stick) < 0.5:
		_held = 0.0
	else:
		_held += delta
		if _held > 0.3:
			_held -= 0.045
			turn(1 if stick > 0.0 else -1)
	if _dial != null:
		_dial.rotation.z = lerp_angle(_dial.rotation.z, TAU * number / NUMBERS, 1.0 - exp(-22.0 * delta))


func _on_dial(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		turn(1)
	elif event.is_action_pressed(&"left"):
		turn(-1)
	elif event.is_action_pressed(&"fire") and _station.is_held():
		pull()


## One number up or down. Each change of direction sets a number.
func turn(way: int) -> void:
	if _way != 0 and way != _way:
		_turns.append(roundi(number))
	_way = way
	number = posmod(roundi(number) + way, NUMBERS)
	sound("school_dial", DIAL_AT, -16.0, randf_range(0.95, 1.05))


## Tries the latch on the last three numbers.
func pull() -> bool:
	var tried: Array[int] = _turns.slice(-2)
	tried.append(roundi(number))
	var code := code_of(_which)
	var right := tried.size() == 3 and range(3).all(func(i: int) -> bool: return tried[i] == int(code[i]))
	_turns.clear()
	_way = 0
	if not right:
		sound("school_locker_locked", DIAL_AT, -8.0)
		return false
	var which := _which
	unlocked.append(first + which)
	fact("school_locker_%d" % (first + which))
	_station.leave()
	swing(which, true)
	return true


# --- What is inside

func _fill(which: int) -> void:
	if _filled[which]:
		return
	_filled[which] = true
	var things := things_in(which)
	for i: int in things.size():
		var thing: String = things[i]
		var key := "%d/%s" % [first + which, thing]
		if key in taken:
			continue
		var place := Vector3(_x(which) + PITCH / 2.0, 1.475 if i == 1 else 0.135, 0.02)
		if thing.begins_with("note:"):
			var note := Document.new()
			note.text = thing.trim_prefix("note:")
			note.position = Vector3(place.x, 1.12, -0.165)
			note.lying = false
			add_child(note)
		elif thing.begins_with("picture:"):
			var id := thing.trim_prefix("picture:")
			part(SchoolKit.picture(id, Vector2(0.3, 0.225)), Vector3(place.x, 1.1, -0.166))
			handle("Look at the drawing", Vector3(0.3, 0.23, 0.02), Vector3(place.x, 1.1, -0.16), func(_player: Player) -> void: Captions.say(self, SchoolKit.says(id)))
		else:
			_put(thing, place, key)


func _put(thing: String, place: Vector3, key: String) -> void:
	var about: Dictionary = data().things[thing]
	var mesh := SchoolThings.mesh(thing)
	var size := mesh.get_aabb().size.max(Vector3.ONE * 0.05)
	var hangs := thing == "hanger"
	var lying := part(mesh, Vector3(place.x, 1.36, 0.0) if hangs else place + Vector3(0, -mesh.get_aabb().position.y, 0))
	var taker := handle("Take the " + String(about.title).to_lower(), size.max(Vector3(0.16, 0.12, 0.16)), lying.position + mesh.get_aabb().get_center(), func(player: Player) -> void:
		Hands.of(player).take(SchoolThings.held(thing, about.title, about.says))
		Captions.say(self, about.says)
		taken.append(key)
		sound("school_fold", place, -14.0)
		lying.queue_free())
	taker.used.connect(func(_player: Player) -> void: taker.queue_free())


static func _make_door() -> ArrayMesh:
	var w := DOOR.x
	var h := DOOR.y
	var pieces: Array[Array] = [[Blocks.rounded_mesh(DOOR, 0.004, SchoolKit.OCHRE), SchoolKit.at(w / 2.0, h / 2.0, 0)]]
	for low: float in [0.13, h - 0.27]: # Louvers.
		for i: int in 6:
			pieces.append([Blocks.box_mesh(Vector3(0.2, 0.004, 0.006), "#3a2a12 r0.9"), SchoolKit.at(w / 2.0, low + i * 0.026, 0.0075)])
			pieces.append([Blocks.box_mesh(Vector3(0.2, 0.012, 0.007), SchoolKit.OCHRE), SchoolKit.at(w / 2.0, low + 0.009 + i * 0.026, 0.0105, Vector3(0.5, 0, 0))])
	pieces.append([Blocks.box_mesh(Vector3(0.075, 0.17, 0.004), SchoolKit.STEEL), SchoolKit.at(w - 0.06, 0.86, 0.011)])
	pieces.append([Blocks.rounded_mesh(Vector3(0.022, 0.1, 0.022), 0.006, SchoolKit.CHROME), SchoolKit.at(w - 0.06, 0.86, 0.022)])
	pieces.append([Blocks.cylinder_mesh(Vector3(0.062, 0.01, 0.062), SchoolKit.CHROME), SchoolKit.at(DIAL_AT.x, DIAL_AT.y, 0.012, Vector3(PI / 2.0, 0, 0))])
	pieces.append([Blocks.cylinder_mesh(Vector3(0.048, 0.016, 0.048), "#17181a r0.35"), SchoolKit.at(DIAL_AT.x, DIAL_AT.y, 0.014, Vector3(PI / 2.0, 0, 0))])
	return SchoolKit.join(pieces)
