class_name CasinoGalleryOrbit
extends Prop
## The Orbit: a turning table on the floor of 61, with six dishes on it. Chips come down
## on it from the tosser on the gallery above. A chip that stays in a dish pays what is
## painted beside it. The origin is on the floor, under the middle of the table.

signal landed(pays: int) ## Where a chip ended: what its dish pays, or 0.

const GROUP := &"casino_gallery_orbit"
const TOP := 0.82 ## The height of the table's top.
const RADIUS := 1.0
const TURN := 0.62 ## Radians a second.
const GRAVITY := 9.8
const RIM := 0.062 ## How high the dishes stand.
const LIES := 0.004
const MOST_LYING := 14
const MOST_IN_DISH := 6
const NEAR := 17.0
## Each dish: how far out, how far round, its radius and what it pays.
const DISHES: Array[Array] = [
	[0.0, 0.0, 0.135, 15], [0.43, 0.4, 0.115, 25], [0.43, 0.4 + PI, 0.115, 25],
	[0.79, 1.2, 0.1, 50], [0.79, 1.2 + TAU / 3.0, 0.1, 50], [0.79, 1.2 + TAU * 2.0 / 3.0, 0.1, 50],
]
const MIDDLE_TAG := Vector3(0.921, 0, -0.389) ## Which way the middle dish's number lies, clear of the others.
const GLAZE: Array[String] = ["#d9a441 r0.3 m0.6", "#2fa39b r0.3 m0.1", "#c8452f r0.3 m0.1"]

## How many chips lie in each dish.
var caught: Array[int] = [0, 0, 0, 0, 0, 0]

var _table: Node3D
var _bulbs: CasinoBulbs
var _light: OmniLight3D
var _shine := 0.0
var _flying: Array[Dictionary] = [] # node, at, speed, spin, and age.
var _lying: Array[MeshInstance3D] = []
var _in_dish: Array[MeshInstance3D] = []
var _chip: ArrayMesh


static func of(from: Node) -> CasinoGalleryOrbit:
	return from.get_tree().get_first_node_in_group(GROUP) as CasinoGalleryOrbit


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_chip = chip_mesh()
	_table = pivot(Vector3(0, TOP, 0))
	part(_top_mesh(), Vector3.ZERO, _table)
	for dish: Array in DISHES:
		var at := _dish_at(dish)
		var tag := words(str(dish[3]), 0.115, Vector3.ZERO, Color("ffe2a4"), "sign", _table)
		var out := Vector3(sin(float(dish[1])), 0, cos(float(dish[1]))) if float(dish[0]) > 0.0 else MIDDLE_TAG
		tag.position = at - out * (float(dish[2]) + 0.08) + Vector3.UP * 0.0035 if float(dish[0]) > 0.0 else out * (float(dish[2]) + 0.08) + Vector3.UP * 0.0035
		tag.basis = Basis(Vector3.UP, atan2(out.x, out.z)) * Basis(Vector3.RIGHT, -PI / 2.0)
		tag.shaded = true
		tag.double_sided = false
	var ring := PackedVector3Array()
	for i: int in 48:
		ring.append(Vector3(sin(TAU * i / 48.0) * 1.075, TOP - 0.05, cos(TAU * i / 48.0) * 1.075))
	_bulbs = CasinoBulbs.at(self, ring, CasinoBulbs.AMBER, 2.0, 0.017)
	_light = lamp(Vector3(0, TOP + 0.75, 0), Color("ffd09a"), 0.9, 2.6)
	_light.hide()
	var guard := Timer.new() # It stands still until somebody can see it.
	guard.wait_time = 0.5
	guard.timeout.connect(func() -> void:
		if not is_physics_processing() and _is_near():
			set_physics_process(true)
			_light.show())
	add_child(guard)
	guard.start()
	_fill_dishes()
	set_physics_process(false)


func capture() -> Dictionary:
	return {"caught": caught}


func restore(state: Dictionary) -> void:
	var kept: Array = state.get("caught", caught)
	for i: int in mini(kept.size(), caught.size()):
		caught[i] = clampi(int(kept[i]), 0, MOST_IN_DISH)
	_fill_dishes()


## Lets a chip fly from `at` with `speed`, both in the world.
func drop(at: Vector3, speed: Vector3) -> void:
	var node := part(_chip, to_local(at))
	_flying.append({"node": node, "at": to_local(at), "speed": global_basis.inverse() * speed, "age": 0.0, "spin": Vector3(randf_range(5, 9), randf_range(-3, 3), 0)})
	set_physics_process(true)


## Where a dish is now, in the world. For tests, and for nobody else.
func dish_place(index: int, after := 0.0) -> Vector3:
	return to_global(Vector3(0, TOP, 0) + _dish_at(DISHES[index]).rotated(Vector3.UP, _table.rotation.y + TURN * after))


static func _dish_at(dish: Array) -> Vector3:
	return Vector3(sin(float(dish[1])), 0, cos(float(dish[1]))) * float(dish[0])


func _is_near() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	return player != null and player.global_position.distance_to(global_position) < NEAR


func _physics_process(delta: float) -> void:
	_table.rotation.y = fmod(_table.rotation.y + TURN * delta, TAU)
	if _shine > 0.0:
		_shine -= delta
		if _shine <= 0.0:
			_bulbs.chase(2.0)
	for i: int in range(_flying.size() - 1, -1, -1):
		var chip := _flying[i]
		var is_done := false
		for step: int in 4:
			is_done = _fly(chip, delta / 4.0)
			if is_done:
				break
		if is_done:
			_flying.remove_at(i)
		else:
			(chip.node as Node3D).position = chip.at
			(chip.node as Node3D).rotation += (chip.spin as Vector3) * delta
	if _flying.is_empty() and not _is_near():
		_light.hide()
		set_physics_process(false)


## One small step of a chip. True once it lies still.
func _fly(chip: Dictionary, delta: float) -> bool:
	chip.age += delta
	var was: Vector3 = chip.at
	var speed: Vector3 = chip.speed
	speed.y -= GRAVITY * delta
	var at := was + speed * delta
	chip.at = at
	chip.speed = speed
	var over := Vector2(at.x, at.z).length()
	if over < RADIUS and at.y < TOP + RIM + 0.02:
		return _meet_table(chip, was, delta)
	if at.y < 0.012 or float(chip.age) > 6.0:
		if absf(speed.y) > 1.2 and float(chip.age) < 6.0:
			chip.at = Vector3(at.x, 0.012, at.z)
			chip.speed = Vector3(speed.x * 0.5, -speed.y * 0.25, speed.z * 0.5)
			sound("casino_back_chip", chip.at, -14.0, 0.8)
			return false
		_finish(chip, 0)
		(chip.node as Node3D).queue_free()
		return true
	return false


func _meet_table(chip: Dictionary, was: Vector3, delta: float) -> bool:
	var at: Vector3 = chip.at
	var speed: Vector3 = chip.speed
	var turned := at.rotated(Vector3.UP, -_table.rotation.y) # As the table sees it.
	for i: int in DISHES.size():
		var dish := DISHES[i]
		var middle := _dish_at(dish)
		var from := Vector2(turned.x - middle.x, turned.z - middle.z)
		var wide := float(dish[2])
		if from.length() > wide + 0.02:
			continue
		var is_over := was.y >= TOP + RIM and at.y < TOP + RIM
		if from.length() < wide - 0.018:
			if at.y < TOP + RIM and speed.y < 0.0:
				_catch(chip, i)
				return true
			return false
		if is_over: # On the rim: in or out.
			var way := from.normalized().rotated(-_table.rotation.y) * randf_range(-0.42, 0.42)
			chip.at.y = TOP + RIM
			chip.speed = Vector3(way.x, randf_range(0.7, 1.3), way.y)
			sound("casino_slots_clink", at, -7.0, _note(i) * 1.5)
			return false
	if at.y > TOP + LIES:
		return false
	chip.at.y = TOP + LIES
	var under := Vector3.UP.cross(at) * TURN # The table carries it round.
	if speed.y < -0.7:
		chip.speed = Vector3(speed.x * 0.45, -speed.y * 0.3, speed.z * 0.45) + under * 0.4
		sound("casino_back_chip", at, linear_to_db(clampf(-speed.y / 8.0, 0.1, 1.0)) - 4.0)
		return false
	_finish(chip, 0)
	var node := chip.node as MeshInstance3D
	node.reparent(_table)
	node.position = Vector3(turned.x, LIES, turned.z)
	node.rotation = Vector3(0, randf() * TAU, 0)
	_lying.append(node)
	if _lying.size() > MOST_LYING:
		_lying.pop_front().queue_free()
	return true


func _catch(chip: Dictionary, index: int) -> void:
	(chip.node as Node3D).queue_free()
	caught[index] = mini(caught[index] + 1, MOST_IN_DISH)
	_fill_dishes()
	sound("casino_back_glass", dish_local(index), -2.0, _note(index))
	sound("casino_slots_payout", Vector3(0, TOP, 0), -8.0)
	_bulbs.chase(14.0)
	_shine = 1.8
	_finish(chip, int(DISHES[index][3]))


func dish_local(index: int) -> Vector3:
	return to_local(dish_place(index))


## Every dish rings its own note.
func _note(index: int) -> float:
	return [0.8, 0.95, 1.0, 1.2, 1.27, 1.35][index]


func _finish(_chip_done: Dictionary, pays: int) -> void:
	landed.emit(pays)


func _fill_dishes() -> void:
	for node: MeshInstance3D in _in_dish:
		node.queue_free()
	_in_dish.clear()
	for i: int in DISHES.size():
		for n: int in caught[i]:
			var turn := n * 2.4 + i
			var node := part(_chip, _dish_at(DISHES[i]) + Vector3(sin(turn) * 0.036, 0.014 + n * 0.0055, cos(turn) * 0.036), _table)
			node.rotation = Vector3(0.16 * sin(turn), turn, 0.16 * cos(turn))
			_in_dish.append(node)


## The turning top: midnight enamel with the orbits and some stars let into it, and the dishes.
static func _top_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	var gold := "#d9a441 r0.3 m0.6"
	made.lathe([Vector2(RADIUS - 0.004, -0.03), Vector2(RADIUS, -0.024), Vector2(RADIUS, -0.004), Vector2(RADIUS - 0.006, 0), Vector2(0, 0)], Vector3.ZERO, "#101c3e r0.32", Vector3.ZERO, 72)
	made.lathe([Vector2(RADIUS - 0.03, 0), Vector2(RADIUS - 0.03, 0.002), Vector2(RADIUS - 0.045, 0.002), Vector2(RADIUS - 0.045, 0)], Vector3.ZERO, gold, Vector3.ZERO, 72)
	for orbit: float in [0.43, 0.79]:
		made.lathe([Vector2(orbit + 0.004, 0), Vector2(orbit + 0.004, 0.0015), Vector2(orbit - 0.004, 0.0015), Vector2(orbit - 0.004, 0)], Vector3.ZERO, gold, Vector3.ZERO, 72)
	var luck := RandomNumberGenerator.new()
	luck.seed = 62
	for i: int in 46:
		var turn := luck.randf() * TAU
		var far := sqrt(luck.randf_range(0.05, 0.9))
		var spot := Vector3(sin(turn), 0, cos(turn)) * far
		var is_free := true
		for dish: Array in DISHES:
			is_free = is_free and spot.distance_to(_dish_at(dish)) > float(dish[2]) + 0.13
		if not is_free:
			continue
		var star := PackedVector2Array()
		var size := luck.randf_range(0.012, 0.03)
		for point: int in 8:
			star.append(Vector2.UP.rotated(PI * point / 4.0) * (size if point % 2 == 0 else size * 0.3))
		made.prism(star, 0.002, spot + Vector3.UP * 0.001, "#f0d79a r0.4", Vector3(-90, luck.randf() * 90.0, 0))
	for i: int in DISHES.size():
		var wide := float(DISHES[i][2])
		var glaze := GLAZE[0 if i == 0 else 1 if i < 3 else 2]
		var at := _dish_at(DISHES[i])
		made.lathe([Vector2(wide * 0.5, 0), Vector2(wide * 0.52, 0.008), Vector2(wide * 0.8, 0.03), Vector2(wide - 0.004, RIM - 0.006), Vector2(wide, RIM)], at, glaze, Vector3.ZERO, 40)
		made.lathe([Vector2(wide, RIM), Vector2(wide - 0.005, RIM + 0.002), Vector2(wide - 0.012, RIM - 0.004), Vector2(wide * 0.72, 0.026)], at, glaze, Vector3.ZERO, 40)
		made.lathe([Vector2(wide * 0.72, 0.026), Vector2(wide * 0.4, 0.012), Vector2(0, 0.01)], at, "#ecdcb6 r0.3", Vector3.ZERO, 40)
	return made.build()


## A five dollar chip, half as large again as those at the tables so it can be seen from above.
static func chip_mesh() -> ArrayMesh:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0.03, 0), Vector2(0.0315, 0.001), Vector2(0.0315, 0.0055), Vector2(0.03, 0.0065), Vector2(0, 0.0065)], Vector3.ZERO, "#b8232c r0.45", Vector3.ZERO, 24)
	for i: int in 6:
		made.box(Vector3(0.009, 0.0072, 0.0035), Vector3(0, 0.0032, 0.0302).rotated(Vector3.UP, TAU * i / 6.0), "#f2ead2 r0.45", Vector3(0, 60.0 * i, 0))
	made.cylinder(0.0185, 0.0076, Vector3(0, 0.0034, 0), "#f2ead2 r0.45", Vector3.ZERO, 24)
	made.cylinder(0.015, 0.0084, Vector3(0, 0.0034, 0), "#b8232c r0.45", Vector3.ZERO, 24)
	return made.build()
