class_name HotelBarberChair
extends Prop
## A barber chair that spins and leans back, with or without someone in it. The
## right armrest pushes it around and the left one lets the back down. Left
## alone, it turns to face whoever is in the room.

const MODEL := "res://art/models/BarberShopChair_01/BarberShopChair_01.gltf"
const LEAN := -0.42
const PATIENCE := 14.0

static var _parts: Array[ArrayMesh] = []

var is_back := false

var _turn: Node3D
var _tilt: Node3D
var _seat: Seat
var _speed := 0.0
var _alone := 0.0
var _lever: Interactable
var _timer: Timer


func _ready() -> void:
	remember()
	_split()
	part(_parts[0], Vector3.ZERO).rotation.y = 0.0
	_turn = pivot(Vector3.ZERO)
	_tilt = pivot(Vector3(0, 0.45, 0), _turn)
	part(_parts[1], Vector3(0, -0.45, 0), _tilt)
	_seat = Seat.new()
	_seat.name = "Seat1"
	_seat.position = Vector3(0, 0.29, -0.02)
	_seat.size = Vector3(0.52, 0.9, 0.5)
	_tilt.add_child(_seat)
	handle("Spin the chair", Vector3(0.13, 0.14, 0.44), Vector3(-0.31, 0.48, 0.02), func(_player: Player) -> void: _spin(1.0), _tilt)
	handle("Spin the chair", Vector3(0.56, 0.5, 0.1), Vector3(0, 0.72, -0.44), func(_player: Player) -> void: _spin(-1.0), _tilt)
	_lever = handle("Lean back", Vector3(0.13, 0.14, 0.44), Vector3(0.31, 0.48, 0.02), func(_player: Player) -> void: _lean(not is_back), _tilt)
	_timer = Timer.new()
	_timer.wait_time = 1.0
	_timer.timeout.connect(_wait)
	add_child(_timer)
	_timer.start()
	set_process(false)


func capture() -> Variant:
	return [_turn.rotation.y, is_back]


func restore(state: Variant) -> void:
	_turn.rotation.y = float(state[0])
	is_back = state[1]
	_tilt.rotation.x = LEAN if is_back else 0.0
	_lever.prompt = "Sit up" if is_back else "Lean back"


func _spin(way: float) -> void:
	_alone = 0.0
	_speed = clampf(_speed + way * 3.4, -9.0, 9.0)
	sound("hotel_lib_globe", Vector3(0, 0.4, 0), -12.0, 0.8)
	set_process(true)


func _process(delta: float) -> void:
	_turn_by(_speed * delta)
	_speed = move_toward(_speed * exp(-0.7 * delta), 0.0, delta * 0.4)
	if _speed == 0.0:
		set_process(false)


func _turn_by(angle: float) -> void:
	_turn.rotate_y(angle)
	if _seat.sitter != null:
		_seat.sitter.yaw = wrapf(_seat.sitter.yaw + angle, -PI, PI)


func _lean(back: bool) -> void:
	is_back = back
	_alone = 0.0
	_lever.prompt = "Sit up" if back else "Lean back"
	sound("hotel_lib_ratchet", Vector3(0, 0.6, 0), -6.0, 0.9)
	var from := _tilt.rotation.x
	var to := LEAN if back else 0.0
	var last := [from]
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(angle: float) -> void:
		_tilt.rotation.x = angle
		if _seat.sitter != null: # The ceiling comes into view.
			_seat.sitter.pitch = clampf(_seat.sitter.pitch - (angle - float(last[0])), -1.5, 1.5)
		last[0] = angle, from, to, 0.9)


func _wait() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var hotel := Hotel.of(self)
	if player == null or hotel == null or _seat.sitter != null or _speed != 0.0:
		return
	var away := to_local(player.global_position)
	if absf(away.y) > 1.0 or away.length() > 9.0 or Vector2(away.x, away.z).length() < 1.4 or hotel.is_watched(to_global(Vector3(0, 0.9, 0))):
		_alone = minf(_alone, PATIENCE - 2.0)
		return
	_alone += 1.0
	if _alone >= PATIENCE:
		_alone = 0.0
		var facing := atan2(away.x, away.z)
		if absf(angle_difference(_turn.rotation.y, facing)) > 0.5:
			_turn.rotation.y = facing
			sound("hotel_lib_ratchet", Vector3(0, 0.4, 0), -24.0, 0.7)


## Cuts the model into the foot that stays and the rest that moves.
static func _split() -> void:
	if not _parts.is_empty():
		return
	var model := (load(MODEL) as PackedScene).instantiate()
	var node := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var arrays := node.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var sorted: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]
	for i: int in range(0, indices.size(), 3):
		var still := true
		for j: int in 3:
			var point := points[indices[i + j]]
			still = still and (point.y < 0.052 or absf(point.x) < 0.142 and absf(point.z) < 0.142 and point.y < 0.472)
		sorted[0 if still else 1].append_array(indices.slice(i, i + 3))
	for some: PackedInt32Array in sorted:
		var piece := arrays.duplicate()
		piece[Mesh.ARRAY_INDEX] = some
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, piece)
		mesh.surface_set_material(0, node.mesh.surface_get_material(0))
		_parts.append(mesh)
	model.free()
