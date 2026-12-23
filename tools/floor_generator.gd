class_name FloorGenerator
## Turns data/props.json and data/floors/*.json into scenes.
##
## Each floor gets two scenes in floors/<id>/:
##   generated.tscn  rebuilt from data every time. Never edit it.
##   floor.tscn      instances generated.tscn and belongs to people. It is
##                   created once and never written again.
## The same data always gives the same bytes, so a rebuild shows only real changes.

const PROPS := "res://data/props.json"
const FLOORS := "res://data/floors/"
const SCHEMAS := "res://data/schema/"
const PROP_SCENES := "res://game/props/generated/"
const DOOR := "res://game/core/door.tscn"
const SLAB := 0.2
const GLASS := 0.03
const LIGHT_DROP := 0.35
const LIGHT_ENERGY := 1.7

var problems := PackedStringArray()
## Where floor scenes go. Tests point this at a temporary folder.
var floors_out := "res://floors/"

var _meshes: Dictionary[String, BoxMesh] = {}
var _shapes: Dictionary[String, BoxShape3D] = {}
var _props: Dictionary = {}


## Writes every generated scene that changed. Returns the paths written.
func write_all() -> PackedStringArray:
	var written := PackedStringArray()
	# Props first, because floors instance their scenes.
	for build: Callable in [build_props, build_floors]:
		var scenes: Dictionary[String, String] = build.call()
		if not problems.is_empty():
			return written
		for path: String in scenes:
			if _store(path, scenes[path]):
				written.append(path)
	for id: String in floor_ids():
		var path := floors_out + id + "/floor.tscn"
		if not FileAccess.file_exists(path):
			_store(path, _starter_scene(id))
			written.append(path)
	return written


## Returns the scenes whose files do not match the data.
func stale() -> PackedStringArray:
	var result := PackedStringArray()
	for build: Callable in [build_props, build_floors]:
		var scenes: Dictionary[String, String] = build.call()
		for path: String in scenes:
			if FileAccess.get_file_as_string(path) != scenes[path]:
				result.append(path)
	return result


static func floor_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for file: String in DirAccess.get_files_at(FLOORS):
		if file.get_extension() == "json":
			ids.append(file.get_basename())
	return ids


func build_props() -> Dictionary[String, String]:
	var result: Dictionary[String, String] = {}
	_load_props()
	for kind: String in _props:
		var prop: Dictionary = _props[kind]
		if not prop.has("scene"):
			result[PROP_SCENES + kind + ".tscn"] = _to_text(_build_prop(kind, prop))
	return result


func build_floors() -> Dictionary[String, String]:
	var result: Dictionary[String, String] = {}
	_load_props()
	for id: String in floor_ids():
		var data := _read(FLOORS + id + ".json", "floor")
		if data.is_empty():
			continue
		if data.id != id:
			problems.append("%s.json: id is '%s'" % [id, data.id])
		_check_names(id, data)
		if problems.is_empty():
			result[floors_out + id + "/generated.tscn"] = _to_text(_build_floor(data))
	return result


func _load_props() -> void:
	_props = _read(PROPS, "props").get("props", {})
	for kind: String in _props:
		for box: Dictionary in _props[kind].get("boxes", []):
			_check_material("props.json: " + kind, box.material)


func _read(path: String, schema: String) -> Dictionary:
	var data := Building.read_json(path)
	if data.is_empty():
		problems.append("%s: not valid JSON" % path)
		return {}
	var found := SchemaCheck.check(data, Building.read_json(SCHEMAS + schema + ".schema.json"))
	for problem: String in found:
		problems.append("%s%s" % [path.get_file(), problem])
	return data if found.is_empty() else {}


## Checks what the schema cannot: unique ids, known props and materials, and
## openings that fit their walls.
func _check_names(id: String, data: Dictionary) -> void:
	for list: String in ["rooms", "walls", "props", "lights"]:
		var seen := {}
		for item: Dictionary in data.get(list, []):
			var where := "%s.json: %s/%s" % [id, list, item.id]
			if seen.has(item.id):
				problems.append("%s is used twice" % where)
			seen[item.id] = true
			for key: String in ["material", "floor", "ceiling"]:
				if item.has(key):
					_check_material(where, item[key])
			if item.has("kind") and not _props.has(item.kind):
				problems.append("%s: no prop called %s" % [where, item.kind])
			if list == "walls":
				_check_wall(where, item, data.height)


func _check_wall(where: String, wall: Dictionary, default_height: float) -> void:
	var length := _point(wall.from).distance_to(_point(wall.to))
	var height := float(wall.get("height", default_height))
	if wall.has("windows") and wall.has("openings"):
		problems.append("%s: use windows or openings, not both" % where)
	var end := 0.0
	for opening: Dictionary in _openings(wall, length):
		var start: float = opening.at - opening.width / 2.0
		if start < end - 0.001 or start + opening.width > length + 0.001:
			problems.append("%s: opening %s overlaps or leaves the wall" % [where, opening.id])
		if opening.get("sill", 0.0) + opening.height > height + 0.001:
			problems.append("%s: opening %s is taller than the wall" % [where, opening.id])
		end = start + opening.width


func _check_material(where: String, id: String) -> void:
	if not ResourceLoader.exists(Blocks.MATERIAL_DIR + id + ".tres"):
		problems.append("%s: no material called %s" % [where, id])


func _build_prop(kind: String, prop: Dictionary) -> Node3D:
	var root := StaticBody3D.new()
	root.name = kind.to_pascal_case()
	var number := 0
	for box: Dictionary in prop.get("boxes", []):
		number += 1
		var size := _vector(box.size)
		_box(root, "Box%d" % number, size, _vector(box.at) + Vector3.UP * size.y / 2.0,
				box.material, box.get("solid", true))
	if prop.has("node"):
		var node := _instance(prop.node.scene)
		node.position = _vector(prop.node.at)
		root.add_child(node)
	return root


func _build_floor(data: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = String(data.id).to_pascal_case()
	var rooms := _group(root, "Rooms")
	for room: Dictionary in data.rooms:
		_build_room(rooms, room, data.height)
	var walls := _group(root, "Walls")
	for wall: Dictionary in data.walls:
		_build_wall(walls, wall, data.height)
	var props := _group(root, "Props")
	for prop: Dictionary in data.get("props", []):
		var definition: Dictionary = _props[prop.kind]
		var path: String = definition.get("scene", PROP_SCENES + prop.kind + ".tscn")
		for copy: Dictionary in _copies(prop):
			var node := _instance(path)
			node.name = copy.name
			node.position = Vector3(copy.at.x, prop.get("y", 0.0), copy.at.y)
			node.rotation.y = deg_to_rad(prop.get("yaw", 0.0))
			props.add_child(node)
	var lights := _group(root, "Lights")
	for light: Dictionary in data.get("lights", []):
		for copy: Dictionary in _copies(light):
			_build_light(lights, light, copy)
	return root


func _build_room(parent: Node3D, room: Dictionary, default_height: float) -> void:
	var rect: Array = room.rect
	var size := Vector3(rect[2] - rect[0], SLAB, rect[3] - rect[1])
	var height := float(room.get("height", default_height))
	var body := StaticBody3D.new()
	body.name = String(room.id).to_pascal_case()
	body.position = Vector3((rect[0] + rect[2]) / 2.0, 0, (rect[1] + rect[3]) / 2.0)
	parent.add_child(body)
	_box(body, "Floor", size, Vector3(0, -SLAB / 2.0, 0), room.floor)
	_box(body, "Ceiling", size, Vector3(0, height + SLAB / 2.0, 0), room.ceiling)


## A wall's body sits at its start with +X running along it.
func _build_wall(parent: Node3D, wall: Dictionary, default_height: float) -> void:
	var from := _point(wall.from)
	var along := _point(wall.to) - from
	var length := along.length()
	var height := float(wall.get("height", default_height))
	var thickness := float(wall.get("thickness", 0.2))
	var material := String(wall.get("material", "plaster"))
	var body := StaticBody3D.new()
	body.name = String(wall.id).to_pascal_case()
	body.position = Vector3(from.x, 0, from.y)
	body.rotation.y = -along.angle()
	parent.add_child(body)
	# Run past each end so corners meet, just short of the next wall's face.
	var cursor := -thickness / 2.0 + 0.002
	var number := 0
	for opening: Dictionary in _openings(wall, length):
		var id := String(opening.id).to_pascal_case()
		var width := float(opening.width)
		var middle := float(opening.at)
		var sill := float(opening.get("sill", 0.0))
		var top := sill + float(opening.height)
		number += 1
		_span(body, "Part%d" % number, cursor, middle - width / 2.0, 0.0, height, thickness, material)
		_span(body, id + "Below", middle - width / 2.0, middle + width / 2.0, 0.0, sill, thickness, material)
		_span(body, id + "Above", middle - width / 2.0, middle + width / 2.0, top, height, thickness, material)
		cursor = middle + width / 2.0
		if opening.kind == "door":
			var door := _instance(DOOR)
			door.name = id
			door.set(&"width", width)
			door.set(&"height", float(opening.height))
			door.position = Vector3(middle, 0, 0)
			body.add_child(door)
		elif opening.kind == "window":
			_box(body, id + "Glass", Vector3(width, opening.height, GLASS),
					Vector3(middle, (sill + top) / 2.0, 0), "glass")
	_span(body, "Part%d" % (number + 1), cursor, length + thickness / 2.0 - 0.002, 0.0, height,
			thickness, material)


func _span(body: StaticBody3D, id: String, from: float, to: float, bottom: float, top: float,
		thickness: float, material: String) -> void:
	if to - from > 0.001 and top - bottom > 0.001:
		_box(body, id, Vector3(to - from, top - bottom, thickness),
				Vector3((from + to) / 2.0, (bottom + top) / 2.0, 0), material)


func _build_light(parent: Node3D, light: Dictionary, copy: Dictionary) -> void:
	var node := OmniLight3D.new()
	node.name = copy.name
	node.position = Vector3(copy.at.x, light.y - LIGHT_DROP, copy.at.y)
	node.light_color = Color(1.0, 0.95, 0.87)
	node.light_energy = light.get("energy", 1.0) * LIGHT_ENERGY
	node.omni_range = light.get("range", 6.0)
	node.omni_attenuation = 0.8
	parent.add_child(node)
	var size := Vector3(light.size[0], 0.04, light.size[1])
	_box(node, "Panel", size, Vector3(0, LIGHT_DROP, 0), "light_panel", false)


## A wall's openings in order, with evenly spaced windows spelled out.
func _openings(wall: Dictionary, length: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if wall.has("windows"):
		var windows: Dictionary = wall.windows
		var step: float = windows.width + windows.gap
		var count := floori((length - windows.gap) / step)
		var start := (length - (count - 1) * step) / 2.0
		for i: int in count:
			result.append({
				"id": "window_%d" % (i + 1), "kind": "window", "at": start + i * step,
				"width": windows.width, "height": windows.height, "sill": windows.sill,
			})
		return result
	result.assign(wall.get("openings", []))
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
	return result


## Where each copy of a repeated item goes. Names depend only on the item's id
## and grid place, so adding other items never renames these.
func _copies(item: Dictionary) -> Array[Dictionary]:
	var base := String(item.id).to_pascal_case()
	if not item.has("repeat"):
		return [{"name": base, "at": _point(item.at)}]
	var result: Array[Dictionary] = []
	var step := _point(item.repeat.step)
	for column: int in int(item.repeat.count[0]):
		for row: int in int(item.repeat.count[1]):
			result.append({
				"name": "%s_%d_%d" % [base, column + 1, row + 1],
				"at": _point(item.at) + step * Vector2(column, row),
			})
	return result


func _box(parent: Node3D, id: String, size: Vector3, at: Vector3, material: String, solid := true) -> void:
	size = size.snappedf(0.0001)
	var key := "%s %s" % [size, material]
	if not _meshes.has(key):
		_meshes[key] = Blocks.box_mesh(size, material)
	Blocks.add_mesh(parent, id, _meshes[key], at)
	if not solid:
		return
	key = str(size)
	if not _shapes.has(key):
		_shapes[key] = BoxShape3D.new()
		_shapes[key].size = size
	var shape := CollisionShape3D.new()
	shape.name = id + "Shape"
	shape.shape = _shapes[key]
	shape.position = at
	parent.add_child(shape)


func _instance(path: String) -> Node3D:
	var scene := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE) as PackedScene
	return scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node3D


func _group(root: Node3D, id: String) -> Node3D:
	var node := Node3D.new()
	node.name = id
	root.add_child(node)
	return node


## Saves a tree as scene text with ids that depend only on its content.
func _to_text(root: Node3D) -> String:
	_own(root, root)
	var count := 0
	for resource: Resource in _meshes.values() + _shapes.values():
		count += 1
		resource.set_scene_unique_id("box_%d" % count)
	_meshes.clear()
	_shapes.clear()
	var scene := PackedScene.new()
	scene.pack(root)
	root.free()
	var temporary := "user://generated-%d.tscn" % OS.get_process_id()
	ResourceSaver.save(scene, temporary)
	var text := FileAccess.get_file_as_string(temporary)
	DirAccess.remove_absolute(temporary)
	return _settle_ids(text)


## Godot gives nodes and external resources random ids on every save.
func _settle_ids(text: String) -> String:
	var lines := text.split("\n")
	_sort_externals(lines)
	var externals := {}
	var id_pattern := RegEx.create_from_string(" id=\"([^\"]+)\"\\]$")
	var node_pattern := RegEx.create_from_string("^\\[node name=\"([^\"]+)\"(?:.*? parent=\"([^\"]+)\")?")
	var unique_pattern := RegEx.create_from_string(" unique_id=-?\\d+")
	var uid_pattern := RegEx.create_from_string(" uid=\"uid://[^\"]+\"")
	for i: int in lines.size():
		if lines[i].begins_with("[gd_scene"):
			lines[i] = uid_pattern.sub(lines[i], "")
		elif lines[i].begins_with("[ext_resource"):
			lines[i] = uid_pattern.sub(lines[i], "")
			var old := id_pattern.search(lines[i]).get_string(1)
			externals[old] = "ext_%d" % (externals.size() + 1)
			lines[i] = lines[i].replace("id=\"%s\"" % old, "id=\"%s\"" % externals[old])
		elif lines[i].begins_with("[node"):
			var node := node_pattern.search(lines[i])
			var unique := (node.get_string(2) + "/" + node.get_string(1)).hash() & 0x7fffffff
			lines[i] = unique_pattern.sub(lines[i], " unique_id=%d" % unique)
	var result := "\n".join(lines)
	for old: String in externals:
		result = result.replace("ExtResource(\"%s\")" % old, "ExtResource(\"%s\")" % externals[old])
	return result


## Puts external resources in path order. Godot's own order can change.
func _sort_externals(lines: PackedStringArray) -> void:
	var places := PackedInt32Array()
	var found: Array[String] = []
	for i: int in lines.size():
		if lines[i].begins_with("[ext_resource"):
			places.append(i)
			found.append(lines[i])
	found.sort_custom(func(a: String, b: String) -> bool:
		return a.get_slice(" path=", 1) < b.get_slice(" path=", 1))
	for i: int in places.size():
		lines[places[i]] = found[i]


func _own(node: Node, root: Node) -> void:
	for child: Node in node.get_children():
		if child.owner == null:
			child.owner = root
		if child.scene_file_path.is_empty():
			_own(child, root)


func _starter_scene(id: String) -> String:
	return "\n".join([
		"[gd_scene format=3]",
		"",
		"[ext_resource type=\"PackedScene\" path=\"%s%s/generated.tscn\" id=\"1\"]" % [floors_out, id],
		"",
		"[node name=\"%s\" type=\"Node3D\"]" % id.to_pascal_case(),
		"",
		"[node name=\"Generated\" parent=\".\" instance=ExtResource(\"1\")]",
		"",
	])


func _store(path: String, text: String) -> bool:
	if FileAccess.file_exists(path) and FileAccess.get_file_as_string(path) == text:
		return false
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	return true


func _point(value: Array) -> Vector2:
	return Vector2(value[0], value[1])


func _vector(value: Array) -> Vector3:
	return Vector3(value[0], value[1], value[2])
