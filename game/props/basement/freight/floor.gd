class_name FreightFloor
extends Prop
## Runs what the freight section shares: words on things the player points at,
## the stock of the shelves, and what the player has put down where.

const BUILD_NEAR := 27.5
const AT_ONCE := 3 # How many shelves are being drawn by other threads.
const CLOSE := 5.0 # Shelves nearer than this are drawn in full.

var _bays: Array[FreightShelf] = []
var _player: Player
var _wait := 0.0
var _held: Held


static func of(node: Node) -> FreightFloor:
	return node.get_tree().get_first_node_in_group(&"freight_floor") as FreightFloor


func prepare() -> void: # On the reading thread.
	FreightThings.models()


func _ready() -> void:
	add_to_group(&"freight_floor")
	FloorManager.when_complete(_start)


func _start() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	for node: Node in get_tree().get_nodes_in_group(FreightShelf.GROUP):
		_bays.append(node as FreightShelf)
	# Something from these shelves may have been carried around upstairs meanwhile.
	var held := Hands.of(_player).item if _player != null else null
	if held != null and held.id == FreightGoods.FIND:
		var bay := bay_named(String(held.data.get("place", "")))
		if bay != null:
			bay.set_away(int(held.data.slot), true)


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
		elif bay.is_built() and not bay.is_close() and not bay.is_waiting() and far < least:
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
