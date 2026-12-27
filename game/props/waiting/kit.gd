class_name WaitingKit
## Small things that the Bureau's props share.

const PATH := "res://data/waiting.json"
const PAPER := "#ece4cf r0.85"
const INK := Color("2a2622")
const PEN := Color("25356b")

static var _data: Dictionary = {}
static var _models: Dictionary[String, Mesh] = {}


## The words in data/waiting.json.
static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(PATH)
	return _data


static func player(near: Node) -> Player:
	return near.get_tree().get_first_node_in_group(&"player") as Player


## True if the player could see a change at this point.
static func is_watched(from: Node3D, point: Vector3) -> bool:
	var camera := from.get_viewport().get_camera_3d()
	if camera == null or not camera.is_position_in_frustum(point):
		return false
	var hit := from.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(camera.global_position, point, 1))
	return hit.is_empty() or (hit.position as Vector3).distance_to(point) < 0.6


## A mesh of the Bureau's models: `model("counter/parts", "tray")` is a node of
## art/models/waiting_counter/parts.glb. They are made by tools/waiting/models.
static func model(file: String, node: String) -> Mesh:
	var key := file + ":" + node
	if not _models.has(key):
		var path := "res://art/models/waiting_%s/%s.glb" % [file.get_slice("/", 0), file.get_file()]
		var scene := (load(path) as PackedScene).instantiate()
		for found: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_models[file + ":" + found.name] = (found as MeshInstance3D).mesh
		scene.free()
	return _models[key]


## Lays small parts together as one mesh: [[mesh, place], ...].
static func join(parts: Array) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for entry: Array in parts:
		var mesh := entry[0] as Mesh
		for surface: int in mesh.get_surface_count():
			var material := mesh.surface_get_material(surface)
			if not tools.has(material):
				tools[material] = SurfaceTool.new()
				tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[material].set_material(material)
			var arrays := mesh.surface_get_arrays(surface)
			for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				arrays[extra] = null
			if arrays[Mesh.ARRAY_INDEX] == null:
				arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
			var plain := ArrayMesh.new()
			plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			tools[material].append_from(Shapes.loose(plain), 0, entry[1])
	var made := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(made)
	return made


static func at(x: float, y: float, z: float, turn := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(turn), Vector3(x, y, z))


## A line of keys the player typed: the new text after this event, or the same.
static func typed(text: String, event: InputEvent, longest: int) -> String:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return text
	if key.keycode == KEY_BACKSPACE:
		return text.left(-1)
	if key.unicode >= 32 and key.unicode != 127 and not key.echo and text.length() < longest:
		return text + String.chr(key.unicode)
	return text


static func is_enter(event: InputEvent) -> bool:
	var key := event as InputEventKey
	return key != null and key.pressed and not key.echo and key.keycode in [KEY_ENTER, KEY_KP_ENTER]
