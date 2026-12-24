class_name HauntedFitted
extends HauntedProp
## Old furniture whose doors swing and drawers slide. Extend it and call
## `add_door` and `add_drawer`, and which are open is remembered.

const PAINT := "#2e190f r0.34"
const BRASS := "haunted_brass"

var _open: Array[bool] = []
var _movers: Array[Callable] = []


## A paneled door in front of `at`, its middle. `hinge` is -1 for the left side.
func add_door(size: Vector2, at: Vector3, hinge: float, title: String, paint := PAINT) -> Node3D:
	var turning := pivot(at + Vector3(hinge * size.x / 2.0, 0, 0))
	var middle := Vector3(-hinge * size.x / 2.0, 0, 0)
	_board(size, middle, paint, turning)
	_knob(middle + Vector3(-hinge * (size.x / 2.0 - 0.05), 0, 0.02), turning)
	_add(turning, Vector3(size.x, size.y, 0.06), middle, title, func(open: bool, seconds: float) -> void:
		_move(turning, ^"rotation:y", hinge * 1.85 if open else 0.0, seconds)
		if seconds > 0.0:
			sound("cupboard_open" if open else "cupboard_close", at, -12.0, randf_range(0.8, 0.95)))
	return turning


## A drawer behind a front whose middle is `at`. Put things in what it returns:
## its origin is on the drawer's floor, in the middle.
func add_drawer(size: Vector2, at: Vector3, deep: float, title: String, paint := PAINT) -> Node3D:
	var sliding := pivot(at)
	_board(size, Vector3.ZERO, paint, sliding)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.012, size.y * 0.7, deep), Vector3(side * (size.x / 2.0 - 0.02), -size.y * 0.1, -deep / 2.0), "#7a5c3c r0.8", sliding)
		if size.x > 0.4:
			_knob(Vector3(side * size.x * 0.27, 0, 0.02), sliding)
	if size.x <= 0.4:
		_knob(Vector3(0, 0, 0.02), sliding)
	box(Vector3(size.x - 0.03, size.y * 0.7, 0.012), Vector3(0, -size.y * 0.1, -deep), "#7a5c3c r0.8", sliding)
	box(Vector3(size.x - 0.03, 0.008, deep), Vector3(0, -size.y * 0.4, -deep / 2.0), "#7a5c3c r0.8", sliding)
	var inside := pivot(Vector3(0, -size.y * 0.4 + 0.005, -deep / 2.0), sliding)
	_add(sliding, Vector3(size.x, size.y, 0.06), Vector3.ZERO, title, func(open: bool, seconds: float) -> void:
		_move(sliding, ^"position:z", at.z + (deep * 0.72 if open else 0.0), seconds)
		if seconds > 0.0:
			sound("drawer_open" if open else "drawer_close", at, -12.0, randf_range(0.8, 0.95)))
	return inside


## Something to take from here for the table, as often as anybody likes.
func add_supply(id: String, at: Vector3, parent: Node3D, reach := Vector3(0.14, 0.14, 0.14), forward := 0.0) -> void:
	var shown := pivot(at, parent)
	HauntedSupper.draw(shown, id)
	var title := String(HauntedSupper.want(id).title).to_lower()
	handle("Take a " + title, reach, Vector3(0, reach.y / 2.0, forward), func(player: Player) -> void:
		if Hands.has(self, id):
			Hands.of(player).discard()
			sound("hotel_china", shown.position, -16.0)
			return
		Hands.of(player).take(HauntedSupper.held(id))
		sound("hotel_silver" if id == "silver_spoon" else "hotel_china", shown.position, -14.0), shown)


func set_open(i: int, now: bool, seconds := 0.45) -> void:
	_open[i] = now
	_movers[i].call(now, seconds)


func is_open(i: int) -> bool:
	return _open[i]


func capture() -> Variant:
	return _open.duplicate()


func restore(state: Variant) -> void:
	var saved := state as Array
	for i: int in mini(saved.size(), _open.size()):
		set_open(i, bool(saved[i]), 0.0)
		_label(i)


var _handles: Array[Interactable] = []
var _titles: Array[String] = []


func _add(parent: Node3D, size: Vector3, at: Vector3, title: String, mover: Callable) -> void:
	var i := _open.size()
	_open.append(false)
	_movers.append(mover)
	_titles.append(title)
	_handles.append(handle("", size, at, func(_by: Player) -> void:
		set_open(i, not _open[i])
		_label(i), parent))
	_label(i)


func _label(i: int) -> void:
	_handles[i].prompt = ("Close the " if _open[i] else "Open the ") + _titles[i]


func _move(node: Node3D, what: NodePath, to: float, seconds: float) -> void:
	if seconds <= 0.0:
		node.set_indexed(what, to)
	else:
		create_tween().tween_property(node, what, to, seconds).set_trans(Tween.TRANS_SINE)


func _board(size: Vector2, at: Vector3, paint: String, parent: Node3D) -> void:
	rounded(Vector3(size.x - 0.006, size.y - 0.006, 0.022), 0.004, at, paint, parent)
	if size.y > 0.3:
		rounded(Vector3(size.x - 0.12, size.y - 0.12, 0.034), 0.006, at, paint, parent)
		rounded(Vector3(size.x - 0.18, size.y - 0.18, 0.044), 0.007, at, paint, parent)
	else:
		rounded(Vector3(size.x - 0.05, size.y - 0.05, 0.032), 0.006, at, paint, parent)


func _knob(at: Vector3, parent: Node3D) -> void:
	var made := lathe([Vector2(0, 0), Vector2(0.013, 0), Vector2(0.006, 0.008), Vector2(0.016, 0.018), Vector2(0.014, 0.027), Vector2(0, 0.03)], at, BRASS, parent)
	made.rotation.x = PI / 2.0
