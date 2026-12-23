class_name FloorManager
extends Node3D
## Keeps exactly one floor loaded, at its true height above the street.
##
## Nodes in the "persist" group with `capture()` and `restore(state)` keep their
## state per level, so the same floor scene can serve several levels.

signal floor_entered(level: int)

const PERSIST := &"persist"

## The loaded level, or 0 while there is none.
var level := 0
var floor_root: Node3D


## The manager whose floor holds a node, or null.
static func containing(node: Node) -> FloorManager:
	var parent := node.get_parent()
	while parent != null and not parent is FloorManager:
		parent = parent.get_parent()
	return parent as FloorManager


func unload_floor() -> void:
	if floor_root == null:
		return
	capture()
	remove_child(floor_root)
	floor_root.queue_free()
	floor_root = null
	level = 0


## Loads a level in the background. Returns false if it cannot be loaded.
func load_floor(new_level: int) -> bool:
	var stop := Building.stop_at(new_level)
	if stop.is_empty():
		push_error("No elevator stop at level %d" % new_level)
		return false
	var path := Building.scene_path(stop.floor)
	if ResourceLoader.load_threaded_request(path) != OK:
		return false
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	var scene := ResourceLoader.load_threaded_get(path) as PackedScene
	if scene == null:
		return false
	unload_floor()
	level = new_level
	floor_root = scene.instantiate() as Node3D
	floor_root.position.y = Building.elevation(new_level)
	add_child(floor_root)
	_restore()
	# Let physics see the new floor before anyone stands on it.
	await get_tree().physics_frame
	await get_tree().physics_frame
	return true


## Call when the player can see the floor.
func announce() -> void:
	Facts.announce(&"floor_entered", str(level), {"floor": Building.stop_at(level).floor})
	floor_entered.emit(level)


## Copies the loaded floor's state into the save.
func capture() -> void:
	if floor_root == null:
		return
	var state := {}
	for node: Node in _persistent():
		state[String(floor_root.get_path_to(node))] = node.call(&"capture")
	Save.section("floors")[str(level)] = state


func _restore() -> void:
	var state: Dictionary = Save.section("floors").get(str(level), {})
	for node: Node in _persistent():
		var key := String(floor_root.get_path_to(node))
		if state.has(key):
			node.call(&"restore", state[key])


func _persistent() -> Array[Node]:
	return get_tree().get_nodes_in_group(PERSIST).filter(
			func(node: Node) -> bool: return floor_root.is_ancestor_of(node))
