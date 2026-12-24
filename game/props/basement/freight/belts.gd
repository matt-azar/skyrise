class_name FreightBelts
extends Prop
## The parcel conveyor: a ring with three branches, from data/basement_freight/belts.json,
## which tools/floors/basement_freight_belts.py writes along with the frames.
## Anything the player can carry rides on it. Three arms send things off the ring.
##
## The origin is the middle of the floor, so points are plan coordinates.

const FILE := "res://data/basement_freight/belts.json"
const SPEED := 0.55
const SPACE := 0.62
const AWAKE := 48.0

signal arrived(branch: int, item: Held)

var running := false
var arms: Array[bool] = [false, false, false]

var _wide := 0.6
var _paths: Array[PackedVector3Array] = [] # The ring first, then the branches.
var _far: Array[PackedFloat32Array] = [] # How far along each point is.
var _from: Array[float] = [] # Where branches leave the ring.
var _ends: Array[String] = []
var _names: Array[String] = []
var _riders: Array[Rider] = []
var _belt: ShaderMaterial
var _moved := 0.0
var _motor: AudioStreamPlayer3D
var _speed := 0.0
var _arm_nodes: Array[Node3D] = []


class Rider:
	var item: Held
	var node: Node3D
	var path := 0
	var at := 0.0


func _ready() -> void:
	add_to_group(&"freight_belts")
	remember()
	var data := Building.read_json(FILE)
	_wide = data.width
	_add_path(data.ring)
	for branch: Dictionary in data.branches:
		_add_path(branch.points)
		_from.append(float(branch.from))
		_ends.append(branch.end)
		_names.append(branch.name)
	_belt = ShaderMaterial.new()
	_belt.shader = load("res://art/materials/freight_belt.gdshader") as Shader
	var ribbon := part(_ribbon(), Vector3.ZERO)
	ribbon.material_override = _belt
	for path: int in _paths.size():
		_reach_along(path)
	for i: int in _from.size():
		_arm_nodes.append(_arm(i))
	_motor = loop("loop_freight_belt", Vector3(0, 1.0, -15), -9.0, 34.0)
	Basement.of(self).power_changed.connect(func(_on: bool) -> void: _check_motor())
	for start: Dictionary in data.start:
		_board(FreightGoods.unpack(start.goods), 0, start.at)


func capture() -> Variant:
	var riding := []
	for rider: Rider in _riders:
		var goods := FreightGoods.pack(rider.item)
		if not goods.is_empty():
			riding.append([goods, rider.path, rider.at])
	return {"running": running, "arms": arms, "riding": riding}


func restore(state: Variant) -> void:
	for rider: Rider in _riders.duplicate():
		_remove(rider).queue_free()
	for one: Array in state.riding:
		_board(FreightGoods.unpack(one[0]), int(one[1]), float(one[2]))
	for i: int in arms.size():
		arms[i] = bool(state.arms[i])
		_swing(i, true)
	set_running(bool(state.running))


func set_running(on: bool) -> void:
	running = on
	_check_motor()


func set_arm(i: int, out: bool) -> void:
	arms[i] = out
	_swing(i, false)


func branch_name(i: int) -> String:
	return _names[i]


func count() -> int:
	return _riders.size()


## Puts something on a path if there is room. True if it is on.
func board(item: Held, path: int, at: float) -> bool:
	for rider: Rider in _riders:
		if rider.path == path and _between(path, rider.at, at) < SPACE:
			return false
	_board(item, path, at)
	return true


## The nearest place on a path to a point in the room.
func nearest(path: int, point: Vector3) -> float:
	var best := INF
	var found := 0.0
	for i: int in _paths[path].size() - 1:
		var on := Geometry3D.get_closest_point_to_segment(point, _paths[path][i], _paths[path][i + 1])
		if on.distance_squared_to(point) < best:
			best = on.distance_squared_to(point)
			found = _far[path][i] + on.distance_to(_paths[path][i])
	return found


func _process(delta: float) -> void:
	var player := get_viewport().get_camera_3d()
	if player == null or absf(player.global_position.x - global_position.x) > AWAKE:
		return
	_speed = move_toward(_speed, SPEED if running and Basement.of(self).power() else 0.0, delta * 0.8)
	if _speed <= 0.0:
		return
	delta = minf(delta, 0.1)
	_moved = fmod(_moved + _speed * delta, 600.0)
	_belt.set_shader_parameter(&"moved", _moved)
	for rider: Rider in _riders.duplicate():
		_ride(rider, _speed * delta)


func _ride(rider: Rider, step: float) -> void:
	var before := rider.at
	var room := INF
	for other: Rider in _riders:
		if other != rider and other.path == rider.path:
			var gap := other.at - rider.at
			if rider.path == 0:
				gap = fposmod(gap, _length(0))
			if gap >= 0.0:
				room = minf(room, gap)
	if room < SPACE:
		return
	rider.at += step
	if rider.path == 0:
		for i: int in _from.size():
			if arms[i] and before < _from[i] and rider.at >= _from[i]:
				if _riders.any(func(other: Rider) -> bool: return other.path == i + 1 and other.at < SPACE):
					rider.at = before # The branch is full. Everything waits.
					return
				rider.path = i + 1
				rider.at = 0.0
				Sounds.play(_arm_nodes[i], "freight_arm", Vector3.ZERO, -10.0, randf_range(0.95, 1.05))
				break
		if rider.path == 0:
			rider.at = fposmod(rider.at, _length(0))
	elif rider.at > _length(rider.path) - 0.32:
		rider.at = _length(rider.path) - 0.32
		if _ends[rider.path - 1] == "drop":
			var branch := rider.path - 1
			var item := _remove(rider)
			sound("freight_chute", _paths[branch + 1][_paths[branch + 1].size() - 1], -4.0)
			arrived.emit(branch, item)
			if item.get_parent() == null:
				item.queue_free()
			return
	_place(rider)


func _place(rider: Rider) -> void:
	rider.node.transform = _spot(rider.path, rider.at)


func _spot(path: int, at: float) -> Transform3D:
	var points := _paths[path]
	var far := _far[path]
	var i := clampi(far.bsearch(at) - 1, 0, points.size() - 2)
	var along := points[i + 1] - points[i]
	var part_way := clampf((at - far[i]) / maxf(along.length(), 0.001), 0.0, 1.0)
	return Transform3D(Basis.looking_at(along.normalized(), Vector3.UP), points[i] + along * part_way + Vector3.UP * 0.012)


func _board(item: Held, path: int, at: float) -> void:
	var rider := Rider.new()
	rider.item = item
	rider.path = path
	rider.at = at
	rider.node = pivot(Vector3.ZERO)
	if item.get_parent() != null:
		item.get_parent().remove_child(item)
	rider.node.add_child(item)
	item.transform = Transform3D.IDENTITY
	Blocks.light_from_probes(item)
	if item.has_node(^"Tag"):
		(item.get_node(^"Tag") as Node3D).transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.005, item.size.z / 2.0 + 0.07))
	var hold := handle("Take " + FreightGoods.called(item), item.size.max(Vector3.ONE * 0.16), Vector3(0, maxf(item.size.y, 0.16) / 2.0, 0), func(player: Player) -> void:
		Hands.of(player).take(_remove(rider))
		sound("freight_shelf_take", rider.node.position, -14.0), rider.node)
	hold.name = "Take"
	_riders.append(rider)
	_place(rider)


func _remove(rider: Rider) -> Held:
	_riders.erase(rider)
	rider.node.remove_child(rider.item)
	rider.node.queue_free()
	return rider.item


func _length(path: int) -> float:
	return _far[path][_far[path].size() - 1]


func _between(path: int, a: float, b: float) -> float:
	var gap := absf(a - b)
	return minf(gap, _length(0) - gap) if path == 0 else gap


func _add_path(points: Array) -> void:
	var made := PackedVector3Array()
	var far := PackedFloat32Array()
	var total := 0.0
	for point: Array in points:
		var at := Vector3(point[0], point[1], point[2])
		if not made.is_empty():
			total += at.distance_to(made[made.size() - 1])
		made.append(at)
		far.append(total)
	_paths.append(made)
	_far.append(far)


func _ribbon() -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var spots := PackedVector2Array()
	for path: int in _paths.size():
		var line := _paths[path]
		var closed := path == 0
		var last := line.size() - 1
		for i: int in last:
			var ends: Array[Vector3] = []
			for j: int in [i, i + 1]:
				var before := line[j - 1] if j > 0 else (line[last - 1] if closed else line[0])
				var after := line[j + 1] if j < last else (line[1] if closed else line[last])
				var across := (after - before).cross(Vector3.UP).normalized()
				ends.append(across * _wide / 2.0)
			var lift := Vector3.UP * 0.002 * path # Branches lie over the ring where they leave it.
			var corners: Array[Vector3] = [line[i] - ends[0] + lift, line[i] + ends[0] + lift, line[i + 1] + ends[1] + lift, line[i + 1] - ends[1] + lift]
			var up := ends[0].cross(line[i + 1] - line[i]).normalized() * -1.0
			if up.y < 0.0:
				up = -up
			for k: int in [0, 2, 1, 0, 3, 2]:
				points.append(corners[k])
				normals.append(up)
				spots.append(Vector2(0.0 if k in [0, 3] else 1.0, _far[path][i] if k < 2 else _far[path][i + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = spots
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Handles along the parts low enough to reach.
func _reach_along(path: int) -> void:
	var line := _paths[path]
	for i: int in line.size() - 1:
		var long := line[i].distance_to(line[i + 1])
		if long < 0.8 or line[i].y > 1.3 or line[i + 1].y > 1.3:
			continue
		var middle := (line[i] + line[i + 1]) / 2.0
		var hold := FreightHandle.add(self, Vector3(_wide + 0.16, 0.3, long), middle - Vector3.UP * 0.11, func(player: Player) -> String:
			var held := Hands.of(player).item
			if held == null:
				return ""
			return "Put %s on the belt" % FreightGoods.called(held) if held.size.x < 0.95 and held.size.z < 0.7 else "", func(player: Player) -> void:
				_put(player, path))
		hold.basis = Basis.looking_at((line[i + 1] - line[i]).normalized(), Vector3.UP)


func _put(player: Player, path: int) -> void:
	var eye := to_local(player.camera.global_position)
	var way := global_basis.inverse() * -player.camera.global_basis.z
	var at := nearest(path, eye + way * clampf((0.85 - eye.y) / minf(way.y, -0.05), 0.5, 2.4))
	var hands := Hands.of(player)
	var item := hands.give()
	for i: int in 13: # Between the parcels that are there.
		var beside := at + ceilf(i / 2.0) * 0.2 * (1.0 if i % 2 else -1.0)
		if board(item, path, fposmod(beside, _length(path)) if path == 0 else clampf(beside, 0.0, _length(path) - 0.33)):
			sound("freight_shelf_put", player.global_position + Vector3.UP - global_position, -10.0)
			return
	hands.take(item)
	Captions.say(self, "No room. Wait for a gap.")


## The arm that sweeps things off the ring, pivoted on the far side of the belt.
func _arm(i: int) -> Node3D:
	var start := _spot(0, _from[i])
	var out := (_paths[i + 1][1] - _paths[i + 1][0]).normalized()
	var hinge := pivot(start.origin - out * (_wide / 2.0 + 0.09) - start.basis.z * -0.45 + Vector3.UP * 0.1)
	hinge.basis = Basis.looking_at(-start.basis.z, Vector3.UP)
	box(Vector3(0.05, 0.12, 0.92), Vector3(0, 0, -0.46), "#c2862a r0.5", hinge)
	cylinder(0.05, 0.2, Vector3.ZERO, "#4c5449 r0.5 m0.4", hinge)
	hinge.set_meta(&"side", signf(hinge.basis.x.dot(out)))
	return hinge


func _swing(i: int, instant: bool) -> void:
	var node := _arm_nodes[i]
	var home := Basis.looking_at(-_spot(0, _from[i]).basis.z, Vector3.UP)
	var turned := home * Basis(Vector3.UP, -0.75 * float(node.get_meta(&"side")) if arms[i] else 0.0)
	if instant:
		node.basis = turned
	else:
		Sounds.play(node, "freight_arm", Vector3.ZERO, -8.0)
		node.create_tween().tween_property(node, "quaternion", turned.get_rotation_quaternion(), 0.4).set_trans(Tween.TRANS_BACK)


func _check_motor() -> void:
	var on := running and Basement.of(self).power()
	if on and not _motor.playing:
		_motor.play()
		sound("freight_relay", Vector3(0, 1.5, -9), -4.0, 0.8)
	elif not on:
		_motor.stop()
