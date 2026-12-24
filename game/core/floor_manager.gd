class_name FloorManager
extends Node3D
## Keeps exactly one floor loaded, at its true height above the street.
##
## A floor can have several storeys, each its own level, joined by stairs. They
## are one scene, and `level` follows the player from storey to storey.
##
## Nodes in the "persist" group with `capture()` and `restore(state)` keep their
## state per level, so the same floor scene can serve several levels.

signal floor_entered(level: int)
## A floor was loaded or unloaded.
signal changed

const PERSIST := &"persist"

const NEAR := 0.4 # Metres from a storey's floor that count as being on it.

## The loaded level, or 0 while there is none.
var level := 0
## The level of the loaded floor's lowest storey. State is saved under it.
var base := 0
var floor_root: Node3D

## What is added to the tree: the floor, or the lit scene holding it.
var _holder: Node3D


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
	remove_child(_holder)
	_holder.queue_free()
	_holder = null
	floor_root = null
	level = 0
	base = 0
	changed.emit()


## Loads a level in the background. Returns false if it cannot be loaded.
func load_floor(new_level: int) -> bool:
	var stop := Building.stop_at(new_level)
	if stop.is_empty():
		push_error("No elevator stop at level %d" % new_level)
		return false
	if new_level != level and holds(new_level):
		level = new_level
		return true
	var lit := Building.lit_path(stop.floor)
	var is_lit := ResourceLoader.exists(lit)
	var path := lit if is_lit else Building.scene_path(stop.floor)
	if ResourceLoader.load_threaded_request(path) != OK:
		return false
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	var scene := ResourceLoader.load_threaded_get(path) as PackedScene
	if scene == null:
		return false
	var holder := scene.instantiate() as Node3D
	if is_lit and not _is_current(holder, stop.floor):
		push_warning("Floor %s changed since it was baked. Run scripts/bake %s." % [stop.floor, stop.floor])
		holder.free()
		is_lit = false
		holder = (load(Building.scene_path(stop.floor)) as PackedScene).instantiate() as Node3D
	unload_floor()
	level = new_level
	base = Building.base_of(new_level)
	_holder = holder
	floor_root = _holder.get_node(^"Floor") as Node3D if is_lit else _holder
	_holder.position.y = Building.elevation(base)
	add_child(_holder)
	Cctv.install(floor_root, stop.floor)
	_restore()
	# Set here, because only tall floors have something to hide behind.
	get_viewport().use_occlusion_culling = floor_root.find_child("Occluder", true, false) != null
	changed.emit()
	# Let physics see the new floor before anyone stands on it.
	await get_tree().physics_frame
	await get_tree().physics_frame
	return true


## True if a level is a storey of the loaded floor.
func holds(other: int) -> bool:
	return floor_root != null and Building.base_of(other) == base \
			and Building.stop_at(other).get("floor") == Building.stop_at(level).floor


## Notices when the player has taken the stairs.
func follow(player: Player) -> void:
	if floor_root == null or not player.is_on_floor():
		return
	for stop: Dictionary in Building.storeys(Building.stop_at(level).floor):
		var there := base + int(stop.get("storey", 0))
		if there != level and absf(player.global_position.y - Building.elevation(there)) < NEAR:
			level = there
			announce()
			return


## Old baked light would sit in the wrong places, so a changed floor does without.
func _is_current(holder: Node3D, floor_id: String) -> bool:
	return not OS.has_feature("editor") or holder.get_meta(&"bake_key", "") == Building.bake_key(floor_id)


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
	Save.section("floors")[str(base)] = state


func _restore() -> void:
	var state: Dictionary = Save.section("floors").get(str(base), {})
	for node: Node in _persistent():
		var key := String(floor_root.get_path_to(node))
		if state.has(key):
			node.call(&"restore", state[key])


func _persistent() -> Array[Node]:
	return get_tree().get_nodes_in_group(PERSIST).filter(
			func(node: Node) -> bool: return floor_root.is_ancestor_of(node))
