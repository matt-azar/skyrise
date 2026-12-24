class_name ScenePicker
extends RefCounted
## Finds what is drawn under a point on screen and says where it comes from.
##
## It tests the visible meshes, not collision, so light panels, signs, monitors
## and distant buildings can all be pointed at.

## One thing under the pointer. `box` is in the space of `frame`.
class Hit:
	var distance := 0.0
	var point := Vector3.ZERO
	var frame := Transform3D.IDENTITY
	var box := AABB()
	## The exact mesh, or null for the city.
	var mesh: MeshInstance3D
	## The whole thing the mesh belongs to, such as a desk.
	var thing: Node3D
	var title := ""
	var about: Dictionary = {}

const GROUPS := {"Rooms": "rooms", "Walls": "walls", "Props": "props", "Lights": "lights",
		"Wells": "wells", "Stairs": "stairs", "Landings": "landings", "Rails": "rails"}

var game: Game

var _triangles: Dictionary[Mesh, TriangleMesh] = {}
var _floors: Dictionary[String, Dictionary] = {}


func _init(for_game: Game) -> void:
	game = for_game


## Everything along a ray, nearest first, with each thing listed once.
func pick(from: Vector3, direction: Vector3) -> Array[Hit]:
	var hits: Array[Hit] = []
	for root: Node in [game.floors, game.elevator, game.get_node(^"City")]:
		for node: Node in root.find_children("*", "MeshInstance3D", true, false):
			if node.name.begins_with("Buildings_"):
				continue # Tested one by one below.
			var hit := _test_mesh(node as MeshInstance3D, from, direction)
			if hit != null:
				hits.append(hit)
	hits.sort_custom(_nearer)
	var result: Array[Hit] = []
	var seen := {}
	for hit: Hit in hits:
		hit.thing = _thing_of(hit.mesh)
		if not seen.has(hit.thing):
			seen[hit.thing] = true
			result.append(hit)
	var building := _test_city(from, direction)
	if building != null:
		result.append(building)
		result.sort_custom(_nearer)
	for hit: Hit in result:
		if hit.mesh != null:
			_describe(hit)
	return result


## The room at a point on the loaded floor, or an empty string.
func room_at(point: Vector3) -> String:
	if game.floors.level == 0:
		return ""
	var data := _floor_data()
	var found := ""
	var highest := -INF
	for room: Dictionary in data.get("rooms", []):
		var rect: Array = room.rect
		var ground := Building.elevation(game.floors.base) + Building.lift(data.id, room.get("storey", 0))
		if room.has("storey") and ground > point.y + 0.5 or ground <= highest:
			continue # On a storey above this point, or below one already found.
		if point.x >= rect[0] and point.x <= rect[2] and point.z >= rect[1] and point.z <= rect[3]:
			found = room.id
			highest = ground
	return found


func _nearer(a: Hit, b: Hit) -> bool:
	return a.distance < b.distance


func _test_mesh(node: MeshInstance3D, from: Vector3, direction: Vector3) -> Hit:
	if not _is_drawn(node) or not node.is_visible_in_tree():
		return null
	var inverse := node.global_transform.affine_inverse()
	var local_from := inverse * from
	var local_direction := (inverse.basis * direction).normalized()
	var box := node.mesh.get_aabb().grow(0.001) # Flat screens need some depth.
	if box.has_point(local_from):
		return null
	var at: Variant = box.intersects_ray(local_from, local_direction)
	if at == null:
		return null
	if not node.mesh is BoxMesh:
		if not _triangles.has(node.mesh):
			_triangles[node.mesh] = node.mesh.generate_triangle_mesh()
		if _triangles[node.mesh] == null: # Lines and points have no triangles.
			return null
		var found := _triangles[node.mesh].intersect_ray(local_from, local_direction)
		if found.is_empty():
			return null
		at = found.position
	var hit := Hit.new()
	hit.mesh = node
	hit.point = node.global_transform * (at as Vector3)
	hit.distance = from.distance_to(hit.point)
	return hit


func _test_city(from: Vector3, direction: Vector3) -> Hit:
	var found := (game.get_node(^"City") as City).pick(from, direction)
	if found.is_empty():
		return null
	var hit := Hit.new()
	hit.point = found.point
	hit.distance = from.distance_to(hit.point)
	hit.box = found.box
	hit.about = found.about
	hit.title = "City building, %d m tall" % roundi(hit.about.height)
	if hit.about.year > 0:
		hit.title += ", built %d" % hit.about.year
	return hit


## Climbs from a mesh to the prop, wall piece, door or elevator part it is in.
func _thing_of(mesh: MeshInstance3D) -> Node3D:
	var node: Node = mesh
	while node.get_parent() != null:
		var parent := node.get_parent()
		if parent.name == &"Props" or parent.name == &"Lights" or node is Door or node is Interactable:
			return node as Node3D
		if parent is StaticBody3D and parent.get_parent().name in [&"Walls", &"Rooms"]:
			return node as Node3D
		if parent.name == &"Cab":
			return node as Node3D
		if parent == game.elevator or parent == game.floors or parent.name == &"City":
			return node as Node3D
		node = parent
	return mesh


func _describe(hit: Hit) -> void:
	hit.frame = hit.thing.global_transform
	hit.box = _bounds(hit.thing)
	var material := hit.mesh.get_active_material(0)
	hit.about = {
		"part": String(hit.mesh.name),
		"material": material.resource_path.get_file().get_basename() if material != null else "",
	}
	if game.elevator.is_ancestor_of(hit.thing):
		hit.title = "Elevator: " + _words(hit.thing.name)
		hit.about["kind"] = "elevator"
		hit.about["path"] = String(game.get_path_to(hit.thing))
		hit.about["source"] = "game/core/elevator.gd"
	elif game.floors.is_ancestor_of(hit.thing):
		_describe_on_floor(hit)
	else:
		hit.title = _words(hit.thing.name)
		hit.about["kind"] = "city"
		hit.about["path"] = String(game.get_path_to(hit.thing))
		hit.about["source"] = "game/city/city.gd"


func _describe_on_floor(hit: Hit) -> void:
	var path := game.floors.floor_root.get_path_to(hit.thing)
	var floor_id: String = Building.stop_at(game.floors.level).floor
	hit.title = _words(hit.thing.name)
	hit.about["kind"] = "floor"
	hit.about["path"] = String(path)
	hit.about["source"] = "floors/%s/floor.tscn" % floor_id # Unless the data has it.
	if path.get_name_count() < 3 or path.get_name(0) != &"Generated":
		return
	var list: String = GROUPS.get(String(path.get_name(1)), "")
	var node_name := String(path.get_name(2))
	for item: Dictionary in _floor_data().get(list, []):
		var base := String(item.id).to_pascal_case()
		var copy := node_name.trim_prefix(base)
		if node_name != base and not (item.has("repeat") and node_name.begins_with(base + "_")):
			continue
		hit.title = _words(item.id)
		if path.get_name_count() > 3:
			hit.title += ": " + _words(hit.thing.name)
		hit.about["source"] = "data/floors/%s.json" % floor_id
		hit.about["list"] = list
		hit.about["id"] = item.id
		hit.about["entry"] = item
		if not copy.is_empty():
			# "_2_5" is the second copy along x and the fifth along z.
			hit.about["copy"] = copy.trim_prefix("_").replace("_", ", ")
			hit.title += " (%s)" % hit.about["copy"]
		return


func _floor_data() -> Dictionary:
	var floor_id: String = Building.stop_at(game.floors.level).floor
	if not _floors.has(floor_id):
		_floors[floor_id] = Building.read_json("res://data/floors/%s.json" % floor_id)
	return _floors[floor_id]


## The box around every mesh in a thing, in the thing's own space.
func _bounds(thing: Node3D) -> AABB:
	var inverse := thing.global_transform.affine_inverse()
	var meshes := thing.find_children("*", "MeshInstance3D", true, false)
	if thing is MeshInstance3D:
		meshes = [thing]
	var result := AABB()
	var is_first := true
	for node: Node in meshes:
		var mesh := node as MeshInstance3D
		if not _is_drawn(mesh):
			continue
		var box := inverse * mesh.global_transform * mesh.mesh.get_aabb()
		result = box if is_first else result.merge(box)
		is_first = false
	return result


## False for a part whose script has not given it a shape yet.
static func _is_drawn(node: MeshInstance3D) -> bool:
	return node.mesh != null and node.mesh.get_surface_count() > 0


static func _words(id: String) -> String:
	return id.capitalize()


static func _list(vector: Vector3) -> Array[float]:
	return [snappedf(vector.x, 0.001), snappedf(vector.y, 0.001), snappedf(vector.z, 0.001)]
