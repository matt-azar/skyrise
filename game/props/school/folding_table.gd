extends Prop
## A cafeteria table with its benches joined on, folded upright on wheels. It
## opens out and can be sat at. The origin is on the floor, in the middle.

const HALF := Vector3(1.05, 0.03, 0.72)
const TOP := 0.72
const BENCH := 0.42

@export var is_open := false

var _halves: Array[Node3D] = []
var _seats: Array[Seat] = []
var _handle: Interactable
var _solid: CollisionShape3D
var _busy := false


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		var half := pivot(Vector3(side * 0.03, TOP, 0))
		var cells: Array[Array] = [
			[Blocks.rounded_mesh(HALF, 0.008, "#d9d3bd r0.4"), SchoolKit.at(side * HALF.x / 2.0, 0, 0)],
			[Blocks.box_mesh(Vector3(HALF.x, 0.02, HALF.z + 0.006), "#7f4a2a r0.5"), SchoolKit.at(side * HALF.x / 2.0, -0.008, 0)]]
		for way: float in [-1.0, 1.0]:
			cells.append([Blocks.rounded_mesh(Vector3(HALF.x - 0.06, 0.03, 0.27), 0.01, SchoolDesks.SHELLS[1]), SchoolKit.at(side * HALF.x / 2.0, BENCH - TOP, way * 0.62)])
			cells.append([SchoolKit.bar([Vector3(side * 0.8, -0.02, way * 0.3), Vector3(side * 0.8, 0.05 - TOP, way * 0.36), Vector3(side * 0.8, 0.05 - TOP, way * 0.62), Vector3(side * 0.8, BENCH - TOP - 0.015, way * 0.62)], 0.014, SchoolKit.CHROME, 6), Transform3D.IDENTITY])
		part(SchoolKit.join(cells), Vector3.ZERO, half)
		_halves.append(half)
	var frame: Array[Array] = []
	for way: float in [-1.0, 1.0]:
		frame.append([Blocks.box_mesh(Vector3(0.05, TOP - 0.1, 0.04), SchoolKit.CHROME), SchoolKit.at(0, TOP / 2.0 + 0.04, way * 0.3)])
		for side: float in [-1.0, 1.0]:
			frame.append([Blocks.cylinder_mesh(Vector3(0.08, 0.03, 0.08), "#1c1c1c r0.8"), SchoolKit.at(side * 0.11, 0.04, way * 0.3, Vector3(PI / 2.0, 0, 0))])
		frame.append([Blocks.box_mesh(Vector3(0.26, 0.03, 0.05), SchoolKit.CHROME), SchoolKit.at(0, 0.09, way * 0.3)])
	part(SchoolKit.join(frame), Vector3.ZERO)
	_solid = CollisionShape3D.new()
	_solid.shape = BoxShape3D.new()
	add_child(_solid)
	_handle = handle("", Vector3.ONE, Vector3.ZERO, func(_player: Player) -> void: unfold(not is_open))
	_settle(1.0 if is_open else 0.0)
	_arrange()


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	is_open = state
	_settle(1.0 if is_open else 0.0)
	_arrange()


func unfold(wide: bool) -> void:
	if _busy or _seats.any(func(seat: Seat) -> bool: return seat.sitter != null) or wide and not _has_room():
		return
	_busy = true
	is_open = wide
	_arrange()
	sound("school_table", Vector3(0, 0.7, 0), -7.0)
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_method(_settle, 0.0 if wide else 1.0, 1.0 if wide else 0.0, 1.5)
	move.tween_callback(func() -> void: _busy = false)


## Nobody and nothing may stand where the halves come down.
func _has_room() -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = BoxShape3D.new()
	(query.shape as BoxShape3D).size = Vector3(HALF.x * 2.0, 0.6, 1.5)
	query.transform = global_transform * SchoolKit.at(0, 0.45, 0)
	query.collision_mask = 3
	query.exclude = [get_rid()]
	var free := get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()
	if not free:
		Captions.say(self, "There isn't room for it.")
	return free


func _settle(open_part: float) -> void:
	for i: int in 2:
		_halves[i].rotation.z = (1.0 if i == 1 else -1.0) * (1.0 - open_part) * deg_to_rad(86.0)


func _arrange() -> void:
	var shape := _solid.shape as BoxShape3D
	shape.size = Vector3(HALF.x * 2.0, TOP, 1.4) if is_open else Vector3(0.9, 1.8, 0.8)
	_solid.position = Vector3(0, shape.size.y / 2.0, 0)
	_handle.prompt = "Fold up the table" if is_open else "Unfold the table"
	var reach := (_handle.get_child(0) as CollisionShape3D).shape as BoxShape3D
	reach.size = Vector3(HALF.x * 2.0, 0.08, HALF.z) if is_open else Vector3(0.95, 1.7, 0.85)
	_handle.position = Vector3(0, TOP + 0.03 if is_open else 0.95, 0)
	for seat: Seat in _seats:
		seat.queue_free()
	_seats.clear()
	if is_open:
		for i: int in 8:
			var way := -1.0 if i < 4 else 1.0
			var seat := Seat.new()
			seat.position = Vector3(((i % 4) - 1.5) * 0.52, BENCH + 0.015, way * 0.62)
			seat.rotation.y = PI if way > 0.0 else 0.0
			seat.size = Vector3(0.5, 0.55, 0.3)
			add_child(seat)
			_seats.append(seat)
