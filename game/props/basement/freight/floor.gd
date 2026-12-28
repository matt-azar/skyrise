class_name FreightFloor
extends Prop
## Runs what the freight section shares: words on things the player points at,
## the stock of the shelves, and what the player has put down where.

const BUILD_NEAR := 27.5
const AT_ONCE := 3 # How many shelves are being drawn by other threads.
const CLOSE := 5.0 # Shelves nearer than this are drawn in full.
const SLACK := 0.25 # How far the eye may move before the next look.

var _bays: Array[FreightShelf] = []
var _rows: Array[Row] = [] # From north to south.
var _seen_from := Vector3.INF
var _all := false
var _player: Player
var _wait := 0.0
var _held: Held


static func of(node: Node) -> FreightFloor:
	return node.get_tree().get_first_node_in_group(&"freight_floor") as FreightFloor


func prepare() -> void: # On the reading thread.
	FreightThings.models()


func _ready() -> void:
	add_to_group(&"freight_floor")
	add_to_group(CctvRecorder.SPARING)
	FloorManager.when_complete(_start)


func _start() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	for node: Node in get_tree().get_nodes_in_group(FreightShelf.GROUP):
		_bays.append(node as FreightShelf)
	_line_up()
	# Something from these shelves may have been carried around upstairs meanwhile.
	var held := Hands.of(_player).item if _player != null else null
	if held != null and held.id == FreightGoods.FIND:
		var bay := bay_named(String(held.data.get("place", "")))
		if bay != null:
			bay.set_away(int(held.data.slot), true)


## Finds the rows, which all run along X.
func _line_up() -> void:
	for bay: FreightShelf in _bays:
		var at := bay.global_position
		var row: Row = null
		for one: Row in _rows:
			if absf(one.z - at.z) < 0.1:
				row = one
		if row == null:
			row = Row.new()
			row.z = at.z
			row.out = signf(bay.global_basis.z.z)
			row.back = row.z - row.out * 0.262
			_rows.append(row)
		row.bays.append(bay)
		row.places.append(at.x)
		row.spans.append(Vector2(at.x - FreightShelf.WIDE / 2.0, at.x + FreightShelf.WIDE / 2.0))
	for row: Row in _rows:
		row.spans.sort()
		var joined := PackedVector2Array()
		for span: Vector2 in row.spans:
			if not joined.is_empty() and span.x - joined[-1].y < 0.15:
				joined[-1].y = span.y
			else:
				joined.append(span)
		row.spans = joined
	_rows.sort_custom(func(a: Row, b: Row) -> bool: return a.z < b.z)
	_hide_behind_backs()


## Lets the closed backs of the shelves hide other things, as walls do.
func _hide_behind_backs() -> void:
	var points := PackedVector3Array()
	var triangles := PackedInt32Array()
	for row: Row in _rows:
		for span: Vector2 in row.spans:
			for step: int in [0, 1, 2, 0, 2, 3]:
				triangles.append(points.size() + step)
			for corner: Vector2 in [Vector2(span.x, 0.1), Vector2(span.y, 0.1), Vector2(span.y, 2.55), Vector2(span.x, 2.55)]:
				points.append(to_local(Vector3(corner.x, global_position.y + corner.y, row.back)))
	var shape := ArrayOccluder3D.new()
	shape.set_arrays(points, triangles)
	var occluder := OccluderInstance3D.new()
	occluder.occluder = shape
	add_child(occluder)


## Leaves out the things on shelves that the backs of a row hide. The renderer
## can't tell, as it compares depths, and a row seen along its length has every depth.
func _hide_unseen() -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return
	var from := eye.global_position
	if from.distance_squared_to(_seen_from) < SLACK * SLACK * 0.16: # The rest is for what it moves before the next frame.
		return
	_seen_from = from
	var all := _all or from.y - global_position.y > FreightShelf.HIGH
	for i: int in _rows.size():
		var row := _rows[i]
		for k: int in row.bays.size():
			if all or absf(row.places[k] - from.x) < FreightShelf.SEEN + 2.0: # Farther ones aren't drawn anyway.
				row.bays[k].show_things(all or not _is_covered(i, row.places[k], from))


## True if one stretch of closed backs between the eye and a bay hides all of it.
func _is_covered(which: int, x: float, from: Vector3) -> bool:
	var row := _rows[which]
	var near := row.back + row.out * 0.01 - from.z
	var far := row.back + row.out * 0.56 - from.z
	if near * far < 0.0: # Level with the shelves, so nothing is between.
		return false
	var step := 1 if near > 0.0 else -1
	var i := which
	while i >= 0 and i < _rows.size() and (_rows[i].back - from.z) * step > SLACK:
		var at := _rows[i].back - from.z
		if at / near <= 1.0 and at / far <= 1.0:
			var left := minf(lerpf(from.x, x - 1.2, at / near), lerpf(from.x, x - 1.2, at / far)) - SLACK
			var right := maxf(lerpf(from.x, x + 1.2, at / near), lerpf(from.x, x + 1.2, at / far)) + SLACK
			for span: Vector2 in _rows[i].spans:
				if span.x < left and span.y > right:
					return true
		i -= step
	return false


## For a camera other than the player's eyes.
func all_drawn(on: bool) -> void:
	_all = on
	_seen_from = Vector3.INF
	_hide_unseen()


func bay_named(id: String) -> FreightShelf:
	for bay: FreightShelf in _bays:
		if String(bay.name) == id:
			return bay
	return null


## Everything the player has put down on this floor, newest last.
func dropped() -> Array[Hands.Dropped]:
	var found: Array[Hands.Dropped] = []
	for node: Node in FloorManager.containing(self).floor_root.get_children():
		if node is Hands.Dropped and not node.is_queued_for_deletion():
			found.append(node as Hands.Dropped)
	return found


func _process(delta: float) -> void:
	if _player == null:
		return
	var target: Interactable = _player.target if is_instance_valid(_player.target) else null
	if target is FreightHandle:
		(target as FreightHandle).look(_player)
	elif target != null and target.get_parent() is FreightShelf:
		(target.get_parent() as FreightShelf).aim(_player)
	_watch_hands()
	_hide_unseen()
	_wait -= delta
	if _wait < 0.0:
		_stock_near()


## Draws the shelves around the camera, a few at a time, nearest first.
func _stock_near() -> void:
	var eye := get_viewport().get_camera_3d()
	var here := eye.global_position if eye != null else _player.global_position
	var near: Array[FreightShelf] = []
	var next: FreightShelf = null
	var least := CLOSE * CLOSE
	var busy := 0
	var filling := false
	for bay: FreightShelf in _bays:
		var far := bay.global_position.distance_squared_to(here)
		if bay.is_close() and far > CLOSE * CLOSE * 2.0:
			bay.come_close(false)
		elif not bay.is_built() and far < BUILD_NEAR * BUILD_NEAR:
			near.append(bay)
		elif bay.is_built() and not bay.is_close() and not bay.is_waiting() and far < least and bay.shows_things():
			least = far
			next = bay
		if bay.is_waiting():
			busy += 1
			filling = filling or bay.is_close()
	near.sort_custom(func(a: FreightShelf, b: FreightShelf) -> bool:
		return a.global_position.distance_squared_to(here) < b.global_position.distance_squared_to(here))
	var room := maxi(AT_ONCE - busy, 0)
	for bay: FreightShelf in near.slice(0, room):
		bay.build()
	# One in full at a time, so that two never arrive in one frame.
	if next != null and not filling:
		next.come_close(true)
	_wait = 0.0 if next != null or busy > 0 or not near.is_empty() else 0.5


## The tag of a thing hangs from it in the hand, and lies beside it on the floor.
func _watch_hands() -> void:
	var now := Hands.of(_player).item
	if now == _held:
		return
	if is_instance_valid(_held) and _held.has_node(^"Tag"):
		var paper := _held.get_node(^"Tag") as Node3D
		if _held.get_parent() is Hands.Dropped:
			var beside := Vector3(_held.size.x * 0.3, 0.004, minf(_held.size.z * 0.5, 0.3) + 0.07)
			paper.transform = Transform3D(Basis(Vector3.UP, 0.3) * Basis(Vector3.RIGHT, -PI / 2.0), beside)
			_held.set_meta(&"reading", false)
	if now != null and now.has_node(^"Tag") and not now.get_meta(&"reading", false):
		(now.get_node(^"Tag") as Node3D).transform = now.get_meta(&"hang")
	_held = now


## Shelves standing side by side.
class Row:
	var z := 0.0
	var out := 1.0 # 1 if they face +Z, or -1.
	var back := 0.0 # Where their closed backs are.
	var bays: Array[FreightShelf] = []
	var places: PackedFloat32Array # Along X.
	var spans: PackedVector2Array # From where to where along X nothing can be seen through.
