class_name FloorGenerator
## Turns data/props.json and data/floors/*.json into scenes.
##
## Each floor gets two scenes in floors/<id>/:
##   generated.tscn  rebuilt from data every time. Never edit it.
##   floor.tscn      instances generated.tscn and belongs to people. It is
##                   created once and never written again.
## Rooms, walls, props and lights can sit on higher storeys of one tall scene,
## joined by wells, stairs, landings and decks.
## The same data always gives the same bytes, so a rebuild shows only real changes.
## SceneStamp says which scenes can be left alone because nothing they use changed.

## Raise this when a change here, or in Blocks, Shapes, Seat, the door or the engine,
## changes what the scenes say. Every scene is then built and compared again.
## `scripts/generate --fresh --check` shows whether it does.
const VERSION := 1
const TEXEL := "rendering/lightmapping/primitive_meshes/texel_size"
const PROPS := "res://data/props.json"
const MORE_PROPS := "res://data/props/" # One file for each floor that has its own.
const FLOORS := "res://data/floors/"
const SCHEMAS := "res://data/schema/"
const PROP_SCENES := "res://game/props/generated/"
const DOOR := "res://game/core/door.tscn"
const DOOR_STYLE := "res://art/models/door_%s/door_%s.gltf"
const SLAB := 0.2
const GLASS := 0.03
const LIGHT_DROP := 0.35
const LIGHT_ENERGY := 2.6
const BASEBOARD := Vector2(0.09, 0.012) # Height, and depth out from the wall.
const FRAME := Vector2(0.05, 0.09) # Width and depth of a window's bars.
const WIDE_WINDOW := 2.0 # Wider windows get a bar down the middle.
const MERGED_TEXEL := 0.05 # Lightmap detail for merged props, in metres.
const ENLARGED := 20.0 # How much larger thin parts are while they are unwrapped.
const NOTHING := "none" # The material of a part that is solid but unseen.
const SILL := Vector2(0.03, 0.05) # Height, and depth out from the wall.
const RISER := 0.178 # About how high one stair is.
const STAIR_DEPTH := 0.3 # From a step's inner corner down to the underside.
const STEEPEST := 0.9 # Rise over run. The player slips at 1.
const RAIL_HEIGHT := 0.95
const RAIL_GAP := 0.12 # Between balusters.
const COORDINATES := "\"attribute_data\": PackedByteArray(\""
const MOST_REFLECTIONS := 56 # Godot has room for 64 at once, and crashes when baking more. The elevator uses one.
const SET_BACK := 0.003 # How much thinner a wall gets where it would flicker with another.
const HIDING := 0.5 # Walls and slabs smaller than this do not hide what is behind.

var problems := PackedStringArray()
## Where floor scenes go. Tests point this at a temporary folder.
var floors_out := "res://floors/"
## Build just these floors and the props on them. Empty means everything.
var only := PackedStringArray()
## Build every scene and compare, whatever the stamps say.
var fresh := false

var _stamps := SceneStamp.new()
var _meshes: Dictionary[String, Mesh] = {}
var _shapes: Dictionary[String, BoxShape3D] = {}
var _scenes: Dictionary[String, PackedScene] = {}
var _props: Dictionary = {}
var _floors: Dictionary[String, Dictionary] = {}
var _floor: Dictionary = {} # The one being built.


## Writes every generated scene that changed. Returns the paths written.
func write_all() -> PackedStringArray:
	var written := PackedStringArray()
	_load()
	# Props first, because floors instance their scenes.
	for build: Callable in [build_props, build_floors]:
		var scenes: Dictionary[String, String] = build.call()
		if not problems.is_empty():
			return written
		for path: String in scenes:
			if _store(path, scenes[path]):
				written.append(path)
	if only.is_empty():
		_remove_old_props()
	for id: String in _floors:
		var path := floors_out + id + "/floor.tscn"
		if not FileAccess.file_exists(path):
			_store(path, _starter_scene(id))
			written.append(path)
	return written


## Deletes the scenes of props that are no longer built from boxes. This comes
## after the floors, which may have used them until now.
func _remove_old_props() -> void:
	for file: String in DirAccess.get_files_at(PROP_SCENES):
		var prop: Dictionary = _props.get(file.get_basename(), {})
		if file.get_extension() == "tscn" and (prop.is_empty() or prop.has("scene")):
			DirAccess.remove_absolute(PROP_SCENES + file)


## Returns the scenes whose files do not match the data.
func stale() -> PackedStringArray:
	var result := PackedStringArray()
	_load()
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


## The text of each prop's scene that is not known to be right already.
func build_props() -> Dictionary[String, String]:
	var result: Dictionary[String, String] = {}
	if not problems.is_empty():
		return result
	var used := {}
	for id: String in _floors:
		for prop: Dictionary in _floors[id].get("props", []):
			used[prop.kind] = true
	for kind: String in _props:
		var prop: Dictionary = _props[kind]
		if not prop.has("scene") and (only.is_empty() or used.has(kind)):
			_build(result, _scene_of(kind), [kind, prop], _build_prop.bind(kind, prop))
	return result


## The same for floors. Their props must be written first.
func build_floors() -> Dictionary[String, String]:
	var result: Dictionary[String, String] = {}
	if not problems.is_empty():
		return result
	for id: String in _floors:
		var data := _floors[id]
		var kinds := {}
		for prop: Dictionary in data.get("props", []):
			kinds[prop.kind] = [_scene_of(prop.kind), _props[prop.kind].get("script", "")]
		var storeys := Building.storeys(id).size()
		var lifts := range(storeys).map(func(storey: int) -> float: return Building.lift(id, storey))
		var inputs: Array = [data, kinds, lifts]
		_floor = data
		var back := _set_back(data.walls, data.height)
		if not back.is_empty():
			inputs.append([back, 2])
		if data.has("baseboard") or data.walls.any(func(wall: Dictionary) -> bool: return _reaches_floor_above(wall, data.height) or wall.get("bottom", 0.0) < 0.0) \
				or data.get("wells", []).any(func(well: Dictionary) -> bool: return well.material == NOTHING):
			inputs.append([SET_BACK, 2]) # These changed after VERSION, which would build every other scene again.
		if data.has("stairs"):
			inputs.append(["stairs", SET_BACK, 2])
		_build(result, floors_out + id + "/generated.tscn", inputs, _build_floor.bind(data))
	return result


func _build(result: Dictionary[String, String], path: String, inputs: Array, build: Callable) -> void:
	var key := _stamps.key([VERSION, ProjectSettings.get_setting(TEXEL)] + inputs)
	var old := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	if not fresh and SceneStamp.is_current(old, key):
		return
	var text := _to_text(build.call())
	if not SceneStamp.is_edited(old) and _same_but_packing(Building.without_stamp(old), text):
		text = Building.without_stamp(old)
	result[path] = SceneStamp.stamped(text, key)


## Whether two scenes differ at most in where parts lie on their meshes' lightmaps.
## Computers pack those differently. The old scene is then kept, with its baked light.
static func _same_but_packing(old: String, new: String) -> bool:
	var before := old.split(COORDINATES)
	var after := new.split(COORDINATES)
	if before.size() != after.size() or before[0] != after[0]:
		return false
	for i: int in range(1, after.size()):
		if before[i] == after[i]:
			continue
		var end := after[i].find("\"")
		var rest := after[i].substr(end)
		var format := rest.get_slice("\"format\": ", 1).get_slice(",", 0).to_int()
		if before[i].find("\"") != end or before[i].substr(end) != rest \
				or format & (Mesh.ARRAY_FORMAT_COLOR | Mesh.ARRAY_FORMAT_TEX_UV):
			return false
	return true


func _scene_of(kind: String) -> String:
	return _props[kind].get("scene", PROP_SCENES + kind + ".tscn")


## Reads and checks all the data, before anything slow.
func _load() -> void:
	_load_props()
	_floors.clear()
	for id: String in only:
		if id not in floor_ids():
			problems.append("no floor called %s" % id)
	for id: String in floor_ids():
		if not only.is_empty() and id not in only:
			continue
		var data := _read(FLOORS + id + ".json", "floor")
		if data.is_empty():
			continue
		if data.id != id:
			problems.append("%s.json: id is '%s'" % [id, data.id])
		_check_names(id, data)
		_floors[id] = data


func _load_props() -> void:
	_props = _read(PROPS, "props").get("props", {}).duplicate()
	var more_files := DirAccess.get_files_at(MORE_PROPS) if DirAccess.dir_exists_absolute(MORE_PROPS) else PackedStringArray()
	for file: String in more_files:
		if file.get_extension() != "json":
			continue
		var more: Dictionary = _read(MORE_PROPS + file, "props").get("props", {})
		for kind: String in more:
			if _props.has(kind):
				problems.append("%s: there is already a prop called %s" % [file, kind])
			_props[kind] = more[kind]
	for kind: String in _props:
		for model: Dictionary in _props[kind].get("models", []):
			if not ResourceLoader.exists(model.scene):
				problems.append("props: %s: no model at %s" % [kind, model.scene])
		var script: String = _props[kind].get("script", "")
		if not script.is_empty() and not ResourceLoader.exists(script):
			problems.append("props: %s: no script at %s" % [kind, script])
		var scene: String = _props[kind].get("scene", "")
		if not scene.is_empty() and not ResourceLoader.exists(scene):
			problems.append("props.json: %s: no scene at %s" % [kind, scene])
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
	var storeys := Building.storeys(id).size()
	for list: String in ["rooms", "walls", "props", "lights", "wells", "stairs", "landings", "decks", "rails"]:
		var seen := {}
		for item: Dictionary in data.get(list, []):
			var where := "%s.json: %s/%s" % [id, list, item.id]
			if seen.has(item.id):
				problems.append("%s is used twice" % where)
			seen[item.id] = true
			if item.get("storey", item.get("to", 0) if list == "wells" else 0) >= maxi(storeys, 1):
				problems.append("%s: data/building.json has no stop for that storey" % where)
			if list == "stairs" and _slant(item) > STEEPEST:
				problems.append("%s is too steep to climb" % where)
			for key: String in ["material", "floor", "ceiling", "runner", "rail", "panel"]:
				if item.get(key) is String: # A light's "panel" is a yes or no.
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
		if opening.has("material"):
			_check_material(where, opening.material)
		end = start + opening.width


func _check_material(where: String, id: String) -> void:
	if id != NOTHING and not id.begins_with("#") and not ResourceLoader.exists(Blocks.MATERIAL_DIR + id + ".tres"):
		problems.append("%s: no material called %s" % [where, id])


func _build_prop(kind: String, prop: Dictionary) -> Node3D:
	var root := StaticBody3D.new()
	root.name = kind.to_pascal_case()
	if prop.has("script"):
		root.set_script(load(prop.script))
	var number := 0
	for box: Dictionary in prop.get("boxes", []):
		number += 1
		_part(root, "Box%d" % number, box)
	if prop.get("merge", false):
		_merge(root, kind, prop.get("lods", false))
	if prop.get("moves", false):
		for mesh: Node in root.find_children("*", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	for model: Dictionary in prop.get("models", []):
		_add_model(root, model)
	number = 0
	for spot: Dictionary in prop.get("seats", []):
		number += 1
		var seat := Seat.new()
		seat.name = "Seat%d" % number
		seat.position = _vector(spot.at)
		seat.rotation.y = deg_to_rad(spot.get("yaw", 0.0))
		seat.size = _vector(spot.size)
		root.add_child(seat)
	if prop.has("node"):
		var node := _instance(prop.node.scene)
		node.position = _vector(prop.node.at)
		root.add_child(node)
	return root


## Adds a downloaded model. Some come as a set, and `only` picks from it.
func _add_model(root: Node3D, model: Dictionary) -> void:
	var node := _instance(model.scene)
	node.name = String(model.scene).get_file().get_basename().to_pascal_case() + str(root.get_child_count())
	node.position = _vector(model.at)
	node.rotation_degrees = _vector(model.get("turn", [0, 0, 0]))
	node.scale = Vector3.ONE * float(model.get("scale", 1.0))
	root.add_child(node)
	if model.has("only"):
		root.set_editable_instance(node, true)
		for part: Node in node.get_children():
			(part as Node3D).visible = part.name in model.only
		for id: String in model.only:
			if not node.has_node(id):
				problems.append("%s: no part called %s" % [model.scene, id])


## Turns all of a prop's meshes into one, with a surface for each material. Props
## with many small parts would otherwise be slow to draw.
func _merge(root: Node3D, kind: String, lods := false) -> void:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for node: Node in root.get_children():
		var part := node as MeshInstance3D
		if part == null:
			continue
		var material := part.mesh.surface_get_material(0)
		if not tools.has(material):
			tools[material] = SurfaceTool.new()
			tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[material].set_material(material)
		# Shapes differ in what they store, so keep only what all of them have.
		var arrays := part.mesh.surface_get_arrays(0)
		for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			if extra != Mesh.ARRAY_TEX_UV or not part.has_meta(&"pictured"): # A model is painted by its own.
				arrays[extra] = null
		if arrays[Mesh.ARRAY_INDEX] == null: # Or it would be dropped beside parts that have them.
			arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		tools[material].append_from(plain, 0, part.transform)
		root.remove_child(part)
		part.free()
	var merged := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(merged)
	merged = _with_light_uvs(merged)
	if lods:
		merged = _with_lods(merged)
	_meshes.clear()
	_meshes["merged " + kind] = merged
	var model := Blocks.add_mesh(root, "Model", merged, Vector3.ZERO)
	root.move_child(model, 0)


func _build_floor(data: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = String(data.id).to_pascal_case()
	_floor = data
	var rooms := _group(root, "Rooms")
	for room: Dictionary in data.rooms:
		_build_room(rooms, room, data.height)
	var walls := _group(root, "Walls")
	var back := _set_back(data.walls, data.height)
	for wall: Dictionary in data.walls:
		_build_wall(walls, wall, data.height, data.get("baseboard", ""), back)
	var props := _group(root, "Props")
	for prop: Dictionary in data.get("props", []):
		for copy: Dictionary in _copies(prop):
			var node := _instance(_scene_of(prop.kind))
			node.name = copy.name
			node.position = Vector3(copy.at.x, _lift(prop) + ground_at(data.rooms, copy.at, prop.get("storey", 0)) + prop.get("y", 0.0), copy.at.y)
			var turn := float(prop.get("yaw", 0.0))
			if prop.has("yaw_vary"): # From the name, so a rebuild never moves anything.
				turn += prop.yaw_vary * (float(String(copy.name).md5_text().left(4).hex_to_int()) / 0x7fff - 1.0)
			node.rotation.y = deg_to_rad(snappedf(turn, 0.1))
			if prop.has("scale"):
				node.scale = Vector3.ONE * float(prop.scale)
			for key: String in prop.get("set", {}):
				if not key in node:
					problems.append("%s: %s has no value called %s" % [data.id, prop.id, key])
				node.set(key, _like(node.get(key), prop.set[key]))
			props.add_child(node)
	var lights := _group(root, "Lights")
	for light: Dictionary in data.get("lights", []):
		for copy: Dictionary in _copies(light):
			_build_light(lights, light, copy)
	var reflections := _group(root, "Reflections")
	var roofed: Array = data.rooms.filter(func(room: Dictionary) -> bool: return room.ceiling != NOTHING) # Open rooms mirror the sky.
	if roofed.size() > MOST_REFLECTIONS: # The smallest rooms go without.
		var areas: Array = roofed.map(func(room: Dictionary) -> float: return (room.rect[2] - room.rect[0]) * (room.rect[3] - room.rect[1]))
		areas.sort()
		var least: float = areas[-MOST_REFLECTIONS]
		roofed = roofed.filter(func(room: Dictionary) -> bool: return (room.rect[2] - room.rect[0]) * (room.rect[3] - room.rect[1]) >= least)
	for room: Dictionary in roofed:
		_build_reflection(reflections, room, data.height)
	for group: Array in [["wells", _build_well], ["stairs", _build_stairs], ["landings", _build_landing], ["decks", _build_deck], ["rails", _build_rail]]:
		if data.has(group[0]):
			var parent := _group(root, String(group[0]).to_pascal_case())
			for item: Dictionary in data[group[0]]:
				(group[1] as Callable).call(parent, item)
	if Building.storeys(data.id).size() > 1 or data.get("walls_hide", false):
		_build_occluder(root)
	return root


## The height of an item's storey above the floor's lowest one.
func _lift(item: Dictionary) -> float:
	return Building.lift(_floor.get("id", ""), item.get("storey", 0))


func _build_room(parent: Node3D, room: Dictionary, default_height: float) -> void:
	var rect: Array = room.rect
	var height := float(room.get("height", default_height))
	var body := StaticBody3D.new()
	body.name = String(room.id).to_pascal_case()
	body.position = Vector3((rect[0] + rect[2]) / 2.0, _lift(room), (rect[1] + rect[3]) / 2.0)
	parent.add_child(body)
	if room.has("slope"):
		_build_slope(body, room)
	else:
		_build_slab(body, "Floor", room, false, -SLAB / 2.0, room.floor)
	if room.ceiling != NOTHING:
		_build_slab(body, "Ceiling", room, true, height + SLAB / 2.0, room.ceiling)


## A floor or ceiling, in pieces around any wells that pass through it.
func _build_slab(body: StaticBody3D, id: String, room: Dictionary, above: bool, y: float, material: String) -> void:
	var whole := _rect(room.rect)
	var pieces: Array[Rect2] = [whole]
	var storey := int(room.get("storey", 0)) + (1 if above else 0)
	for well: Dictionary in _floor.get("wells", []):
		if storey > int(well.from) and storey <= int(well.to):
			var left: Array[Rect2] = []
			var hole := _rect(well.rect)
			if above and well.material == NOTHING: # Or its edge would flicker with that of the floor above.
				hole = hole.grow(SET_BACK)
			for piece: Rect2 in pieces:
				left.append_array(_without(piece, hole))
			pieces = left
	for i: int in pieces.size():
		var center := pieces[i].get_center() - whole.get_center()
		_box(body, id if pieces.size() == 1 else "%s%d" % [id, i + 1], Vector3(pieces[i].size.x, SLAB, pieces[i].size.y),
				Vector3(center.x, y, center.y), material)


## What is left of a rectangle outside a hole, in up to four pieces.
static func _without(whole: Rect2, hole: Rect2) -> Array[Rect2]:
	var cut := whole.intersection(hole)
	if not cut.has_area():
		return [whole]
	var pieces: Array[Rect2] = [
		Rect2(whole.position, Vector2(whole.size.x, cut.position.y - whole.position.y)),
		Rect2(whole.position.x, cut.end.y, whole.size.x, whole.end.y - cut.end.y),
		Rect2(whole.position.x, cut.position.y, cut.position.x - whole.position.x, cut.size.y),
		Rect2(cut.end.x, cut.position.y, whole.end.x - cut.end.x, cut.size.y),
	]
	return pieces.filter(func(piece: Rect2) -> bool: return minf(piece.size.x, piece.size.y) > 0.001)


## Lines the edge of a well, from each ceiling to the floor above it.
func _build_well(parent: Node3D, well: Dictionary) -> void:
	if well.material == NOTHING:
		return # Something else covers the edges.
	var rect := _rect(well.rect)
	var body := StaticBody3D.new()
	body.name = String(well.id).to_pascal_case()
	body.position = Vector3(rect.get_center().x, 0, rect.get_center().y)
	parent.add_child(body)
	# Not solid, or it would trip people at the top of a flight.
	for storey: int in range(int(well.from), int(well.to)):
		for side: int in 4:
			var out := Vector2.RIGHT.rotated(side * PI / 2.0).round()
			var reach := absf(out.dot(rect.size)) / 2.0
			var ceiling := _ceiling_at(rect.get_center() + out * (reach + 0.05), storey)
			var top := Building.lift(_floor.id, storey + 1)
			var bottom := Building.lift(_floor.id, storey) + ceiling - 0.03
			if ceiling <= 0.0 or top - bottom < 0.05:
				continue # Nothing above there, or one tall room.
			var length := absf(out.y) * rect.size.x + absf(out.x) * rect.size.y
			var size := Vector3(length, top - bottom, 0.03) if out.x == 0.0 else Vector3(0.03, top - bottom, length)
			var at := out * (reach - 0.015)
			_box(body, "Edge_%d_%d" % [storey, side + 1], size, Vector3(at.x, (top + bottom) / 2.0 - 0.001, at.y), well.material, false)


## The ceiling height over a point on a storey, or 0 outside every room.
func _ceiling_at(at: Vector2, storey: int) -> float:
	for room: Dictionary in _floor.rooms:
		if int(room.get("storey", 0)) == storey and _rect(room.rect).has_point(at):
			return float(room.get("height", _floor.height))
	return 0.0


static func _slant(flight: Dictionary) -> float:
	var steps := roundi(flight.rise / RISER)
	return (float(flight.rise) / steps) / (float(flight.run) / (steps - 1))


## One straight flight. Its body sits at the lowest riser with +X climbing.
func _build_stairs(parent: Node3D, flight: Dictionary) -> void:
	var rise := float(flight.rise)
	var run := float(flight.run)
	var width := float(flight.width)
	var steps := roundi(rise / RISER)
	var high := rise / steps
	var deep := run / (steps - 1)
	var body := StaticBody3D.new()
	body.name = String(flight.id).to_pascal_case()
	body.position = Vector3(flight.at[0], _lift(flight) + flight.get("y", 0.0), flight.at[1])
	body.rotation.y = deg_to_rad(float(flight.get("yaw", 0.0)) + 90.0)
	parent.add_child(body)
	var zigzag := PackedVector2Array()
	for i: int in steps:
		# The last riser stands just before the edge of the floor it leads to.
		var x := i * deep - (SET_BACK if i == steps - 1 else 0.0)
		zigzag.append(Vector2(x, i * high))
		zigzag.append(Vector2(x, (i + 1) * high))
	var outline := zigzag.duplicate()
	outline.append(Vector2(run - SET_BACK, rise - STAIR_DEPTH))
	outline.append(Vector2(run - (rise - STAIR_DEPTH) * deep / high, 0))
	_mesh(body, "Steps", "steps %s" % [flight], Vector3.ZERO, _unwrapped.bind(
			Shapes.prism.bind(outline, width, Blocks.material(flight.material))))
	if flight.has("runner"):
		var carpet := PackedVector2Array()
		for point: Vector2 in zigzag:
			carpet.append(point + Vector2(-0.012, 0.012))
		carpet[0].y = 0.0
		carpet[-1].x = run - SET_BACK
		carpet.append(Vector2(run - SET_BACK, rise))
		zigzag.reverse()
		carpet.append_array(zigzag.slice(1))
		_mesh(body, "Runner", "runner %s" % [flight], Vector3.ZERO, _unwrapped.bind(
				Shapes.prism.bind(carpet, width * 0.66, Blocks.material(flight.runner))))
	# People walk on a ramp that touches every step's edge.
	var foot := Vector3(-deep, 0, 0)
	var head := Vector3(run, rise, 0)
	var turn := Basis(Vector3.BACK, atan2(high, deep))
	_solid(body, "Ramp", Vector3(foot.distance_to(head), SLAB, width), (foot + head) / 2.0 - turn.y * SLAB / 2.0)
	(body.get_node(^"RampShape") as Node3D).basis = turn
	var sides: String = flight.get("rails", "both")
	for side: Array in [["left", -1.0], ["right", 1.0]]:
		if sides == "both" or sides == side[0]:
			var z: float = side[1] * (width / 2.0 - 0.05)
			_rail(body, String(side[0]).capitalize() + "Rail", Vector3(deep / 2.0, high, z), Vector3(run, rise + high / 2.0, z), flight, high)


## A platform between flights.
func _build_landing(parent: Node3D, landing: Dictionary) -> void:
	var rect := _rect(landing.rect)
	var body := StaticBody3D.new()
	body.name = String(landing.id).to_pascal_case()
	body.position = Vector3(rect.get_center().x, _lift(landing) + landing.y, rect.get_center().y)
	parent.add_child(body)
	_box(body, "Floor", Vector3(rect.size.x, STAIR_DEPTH, rect.size.y), Vector3(0, -STAIR_DEPTH / 2.0, 0), landing.material)


## A platform that is not a rectangle: a ring, or any outline without dents.
func _build_deck(parent: Node3D, deck: Dictionary) -> void:
	var body := StaticBody3D.new()
	body.name = String(deck.id).to_pascal_case()
	body.position.y = _lift(deck) + deck.get("y", 0.0)
	parent.add_child(body)
	var thick := float(deck.get("thickness", SLAB))
	var pieces: Array[PackedVector2Array] = []
	if deck.has("ring"):
		var ring: Dictionary = deck.ring
		var sides := int(ring.sides)
		for i: int in sides:
			var corners := PackedVector2Array()
			for corner: Array in [[ring.inner, i], [ring.outer, i], [ring.outer, i + 1], [ring.inner, i + 1]]:
				# Radii are to the middle of a side, and side 0 faces +X.
				corners.append(_point(ring.at) + Vector2.from_angle((corner[1] - 0.5) * TAU / sides) * corner[0] / cos(PI / sides))
			pieces.append(corners)
	else:
		pieces.append(PackedVector2Array((deck.points as Array).map(_point)))
	var build := func() -> Mesh:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(Blocks.material(deck.material))
		for piece: PackedVector2Array in pieces:
			var flat := Shapes.prism(piece, thick, Blocks.material(deck.material))
			tool.append_from(flat, 0, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.DOWN * thick / 2.0))
		return tool.commit()
	_mesh(body, "Deck", "deck %s" % [deck], Vector3.ZERO, _unwrapped.bind(build))
	for i: int in pieces.size():
		var points := PackedVector3Array()
		for corner: Vector2 in pieces[i]:
			points.append(Vector3(corner.x, 0, corner.y))
			points.append(Vector3(corner.x, -thick, corner.y))
		var shape := CollisionShape3D.new()
		shape.name = "DeckShape%d" % (i + 1)
		shape.shape = ConvexPolygonShape3D.new()
		(shape.shape as ConvexPolygonShape3D).points = points
		body.add_child(shape)


func _build_rail(parent: Node3D, rail: Dictionary) -> void:
	var from := _point(rail.from)
	var along := _point(rail.to) - from
	var body := StaticBody3D.new()
	body.name = String(rail.id).to_pascal_case()
	body.position = Vector3(from.x, _lift(rail) + rail.get("y", 0.0), from.y)
	body.rotation.y = -along.angle()
	parent.add_child(body)
	_rail(body, "Rail", Vector3.ZERO, Vector3(along.length(), 0, 0), rail, 0.0)


## Posts, a handrail and balusters or a panel between two points, as one mesh.
## On stairs the balusters reach `below` further down, onto the steps.
func _rail(body: Node3D, id: String, from: Vector3, to: Vector3, item: Dictionary, below: float) -> void:
	var material: String = item.get("rail", item.material)
	var flat := Vector2(to.x - from.x, to.y - from.y)
	var turn := Basis(Vector3.BACK, flat.angle())
	var middle := (from + to) / 2.0
	var build := func() -> Mesh:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(Blocks.material(material))
		var up := Vector3.UP * RAIL_HEIGHT
		tool.append_from(_plain_box(Vector3(flat.length() + 0.05, 0.05, 0.06)), 0, Transform3D(turn, middle + up))
		for end: Vector3 in [from, to]:
			tool.append_from(_plain_box(Vector3(0.08, RAIL_HEIGHT + 0.12 + below, 0.08)), 0,
					Transform3D(Basis.IDENTITY, end + Vector3.UP * (RAIL_HEIGHT + 0.12 - below) / 2.0))
		if not item.has("panel"):
			var count := maxi(roundi(flat.x / RAIL_GAP), 1)
			for i: int in range(1, count):
				var at := from.lerp(to, float(i) / count)
				tool.append_from(_plain_box(Vector3(0.018, RAIL_HEIGHT + below, 0.018)), 0,
						Transform3D(Basis.IDENTITY, at + Vector3.UP * (RAIL_HEIGHT - below) / 2.0))
		return tool.commit()
	_mesh(body, id, "rail %s %s %s %s %s" % [from, to, material, below, item.has("panel")], Vector3.ZERO, _unwrapped.bind(build))
	if item.has("panel"):
		var size := Vector3(flat.length() - 0.1, RAIL_HEIGHT - 0.18, 0.02)
		_box(body, id + "Panel", size, middle + Vector3.UP * (RAIL_HEIGHT / 2.0 + 0.03), item.panel, false)
		(body.get_node(id + "Panel") as Node3D).basis = turn
	_solid(body, id, Vector3(flat.length(), RAIL_HEIGHT + 0.15, 0.08), middle + Vector3.UP * (RAIL_HEIGHT + 0.15) / 2.0)
	(body.get_node(id + "Shape") as Node3D).basis = turn


func _plain_box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


## Gives a mesh made here the second UV set that baking needs.
func _unwrapped(build: Callable) -> Mesh:
	var made := build.call() as ArrayMesh
	var arrays := made.surface_get_arrays(0)
	for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		arrays[extra] = null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, made.surface_get_material(0))
	mesh.lightmap_unwrap(Transform3D.IDENTITY, MERGED_TEXEL)
	return mesh


## Lets walls and slabs hide what is behind them, so a tall floor only draws the
## part in view. Each counts as a sheet at its middle, clear of anything hung on it.
func _build_occluder(root: Node3D) -> void:
	var points := PackedVector3Array()
	var triangles := PackedInt32Array()
	for group: String in ["Rooms", "Walls", "Landings"]:
		for body: Node in root.get_node(group).get_children() if root.has_node(group) else []:
			for node: Node in body.get_children():
				var part := node as MeshInstance3D
				var box := part.mesh as BoxMesh if part != null else null
				if box == null or _is_clear(box.material):
					continue
				var thin := box.size.min_axis_index()
				var across := Vector3.ZERO
				var up := Vector3.ZERO
				across[(thin + 1) % 3] = box.size[(thin + 1) % 3] / 2.0
				up[(thin + 2) % 3] = box.size[(thin + 2) % 3] / 2.0
				if minf(across.length(), up.length()) * 2.0 < HIDING:
					continue
				var place := (body as Node3D).transform * part.transform
				var first := points.size()
				for corner: Vector3 in [-across - up, across - up, across + up, -across + up]:
					points.append((place * corner).snappedf(0.001))
				for step: int in [0, 1, 2, 0, 2, 3]:
					triangles.append(first + step)
	var shape := ArrayOccluder3D.new()
	shape.set_arrays(points, triangles)
	shape.set_scene_unique_id("occluder")
	var occluder := OccluderInstance3D.new()
	occluder.name = "Occluder"
	occluder.occluder = shape
	root.add_child(occluder)


static func _is_clear(material: Material) -> bool:
	var painted := material as ShaderMaterial
	if painted != null and painted.shader != null: # Clear only if it sets how clear it is.
		return RegEx.create_from_string("\\b(ALPHA\\s*[-+*]?=|discard\\b)").search(painted.shader.code) != null
	var standard := material as BaseMaterial3D
	return standard == null or standard.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED


static func _rect(of: Array) -> Rect2:
	return Rect2(of[0], of[1], of[2] - of[0], of[3] - of[1])


## A level part, a ramp and a lower level part. Parts with no length are left out.
func _build_slope(body: StaticBody3D, room: Dictionary) -> void:
	var rect: Array = room.rect
	var slope: Dictionary = room.slope
	var across: bool = slope.axis == "x"
	var first: float = rect[0] if across else rect[1]
	var last: float = rect[2] if across else rect[3]
	var wide: float = rect[3] - rect[1] if across else rect[2] - rect[0]
	var top: float = slope.from
	var foot: float = slope.to
	var drop: float = slope.drop
	var down := signf(foot - top)
	var middle := (first + last) / 2.0
	for part: Array in [["Floor", first if down > 0 else last, top, 0.0], ["FloorLow", foot, last if down > 0 else first, -drop]]:
		var length := absf(part[2] - part[1])
		if length > 0.001:
			var center: float = (part[1] + part[2]) / 2.0 - middle
			_box(body, part[0], Vector3(length, SLAB, wide) if across else Vector3(wide, SLAB, length),
					Vector3(center, part[3] - SLAB / 2.0, 0) if across else Vector3(0, part[3] - SLAB / 2.0, center), room.floor)
	var run := absf(foot - top)
	if run < 0.001: # A step, for a room that is lower all over.
		return
	var angle := atan2(drop, run)
	var long := Vector2(run, drop).length()
	var basis := Basis(Vector3.BACK, -down * angle) if across else Basis(Vector3.RIGHT, down * angle)
	var half := (top + foot) / 2.0 - middle
	var at := (Vector3(half, -drop / 2.0, 0) if across else Vector3(0, -drop / 2.0, half)) + basis * Vector3.DOWN * SLAB / 2.0
	var before := body.get_child_count()
	_box(body, "FloorSlope", Vector3(long, SLAB, wide) if across else Vector3(wide, SLAB, long), at, room.floor)
	for i: int in range(before, body.get_child_count()):
		(body.get_child(i) as Node3D).basis = basis


## The height of a storey's floor at a point on the plan: 0, or less on a slope.
static func ground_at(rooms: Array, at: Vector2, storey := 0) -> float:
	for room: Dictionary in rooms:
		var rect: Array = room.rect
		if room.has("slope") and int(room.get("storey", 0)) == storey and at.x >= rect[0] and at.x <= rect[2] and at.y >= rect[1] and at.y <= rect[3]:
			var slope: Dictionary = room.slope
			var along := at.x if slope.axis == "x" else at.y
			return -float(slope.drop) * clampf(inverse_lerp(slope.from, slope.to, along), 0.0, 1.0)
	return 0.0


## Makes shiny things in a room mirror that room instead of the sky.
func _build_reflection(parent: Node3D, room: Dictionary, default_height: float) -> void:
	var rect: Array = room.rect
	var height := float(room.get("height", default_height))
	var low: float = -room.slope.drop if room.has("slope") else 0.0
	var probe := ReflectionProbe.new()
	probe.name = String(room.id).to_pascal_case()
	probe.position = Vector3((rect[0] + rect[2]) / 2.0, _lift(room) + (height + low) / 2.0, (rect[1] + rect[3]) / 2.0)
	probe.size = Vector3(rect[2] - rect[0], height - low, rect[3] - rect[1]) + Vector3.ONE * 0.3
	probe.box_projection = true
	probe.blend_distance = 0.2
	probe.max_distance = 60.0
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	parent.add_child(probe)


## A wall's body sits at its start with +X running along it.
## Walls run past their ends, so two in one line overlap there. If they differ in
## material, their faces would flicker. Returns how much thinner to make some of them,
## which is too little to see and leaves baked light right.
func _set_back(walls: Array, default_height: float) -> Dictionary[String, float]:
	var result: Dictionary[String, float] = {}
	var before: Array[Dictionary] = []
	for wall: Dictionary in walls:
		var taken: Array[float] = []
		for other: Dictionary in before:
			if String(other.get("material", "plaster")) != String(wall.get("material", "plaster")) \
					and _faces_meet(wall, other, default_height):
				taken.append(result.get(other.id, 0.0))
		var back := 0.0
		while back in taken:
			back += SET_BACK
		if back > 0.0:
			result[wall.id] = back
		before.append(wall)
	return result


## How much earlier a wall must end where it meets one that was made thinner, to stay
## inside it.
func _held_back(wall: Dictionary, end: Vector2, back: Dictionary[String, float]) -> float:
	var most := 0.0
	var along := (_point(wall.to) - _point(wall.from)).normalized()
	for other: Dictionary in _floor.walls:
		if other.id == wall.id or not back.has(other.id):
			continue
		var from := _point(other.from)
		var to := _point(other.to)
		if absf(along.dot((to - from).normalized())) > 0.5:
			continue
		if Geometry2D.get_closest_point_to_segment(end, from, to).distance_to(end) < float(other.get("thickness", 0.2)):
			most = maxf(most, back[other.id] / 2.0)
	return most


## Whether a wall's top would lie in the floor of the storey above, and flicker there.
func _reaches_floor_above(wall: Dictionary, default_height: float) -> bool:
	var top := _lift(wall) + float(wall.get("height", default_height))
	return range(1, Building.storeys(_floor.get("id", "")).size()).any(func(storey: int) -> bool:
		return absf(Building.lift(_floor.id, storey) - top) < 0.0005)


## Whether two walls have a face in the same plane and overlap there.
func _faces_meet(one: Dictionary, two: Dictionary, default_height: float) -> bool:
	var from := _point(one.from)
	var along := (_point(one.to) - from).normalized()
	var ends := [_point(two.from) - from, _point(two.to) - from]
	var half := float(one.get("thickness", 0.2)) / 2.0
	var other_half := float(two.get("thickness", 0.2)) / 2.0
	var off := along.cross(ends[0])
	if absf(off - along.cross(ends[1])) > 0.0005:
		return false # Not parallel.
	if absf(absf(off) - absf(half - other_half)) > 0.0005:
		return false
	var starts := minf(along.dot(ends[0]), along.dot(ends[1])) - other_half
	var stops := maxf(along.dot(ends[0]), along.dot(ends[1])) + other_half
	var length := from.distance_to(_point(one.to))
	return minf(stops, length + half) - maxf(starts, -half) > 0.005 \
			and minf(_lift(one) + one.get("height", default_height), _lift(two) + two.get("height", default_height)) \
			- maxf(_lift(one) + one.get("bottom", 0.0), _lift(two) + two.get("bottom", 0.0)) > 0.01


func _build_wall(parent: Node3D, wall: Dictionary, default_height: float, baseboard: String, back: Dictionary[String, float]) -> void:
	var from := _point(wall.from)
	var along := _point(wall.to) - from
	var length := along.length()
	var height := float(wall.get("height", default_height))
	if _reaches_floor_above(wall, default_height):
		height -= SET_BACK
	var thinner: float = back.get(wall.id, 0.0)
	var thickness := float(wall.get("thickness", 0.2)) - thinner
	var material := String(wall.get("material", "plaster"))
	var body := StaticBody3D.new()
	body.name = String(wall.id).to_pascal_case()
	body.position = Vector3(from.x, _lift(wall), from.y)
	body.rotation.y = -along.angle()
	parent.add_child(body)
	# Run past each end so corners meet, just short of the next wall's face.
	var cursor := -thickness / 2.0 + 0.002 + _held_back(wall, from, back)
	var stop := length + thickness / 2.0 - 0.002 - _held_back(wall, _point(wall.to), back)
	var number := 0
	var bottom := float(wall.get("bottom", 0.0))
	for opening: Dictionary in _openings(wall, length):
		var id := String(opening.id).to_pascal_case()
		var width := float(opening.width)
		var middle := float(opening.at)
		var sill := float(opening.get("sill", 0.0))
		var top := sill + float(opening.height)
		number += 1
		_span(body, "Part%d" % number, cursor, middle - width / 2.0, bottom, height, thickness, material)
		# Under a way through, it stays just below the floor on both sides.
		_span(body, id + "Below", middle - width / 2.0, middle + width / 2.0, bottom, sill if sill > 0.0 else -SET_BACK, thickness, material)
		_span(body, id + "Above", middle - width / 2.0, middle + width / 2.0, top, height, thickness, material)
		cursor = middle + width / 2.0
		if opening.kind == "door":
			var door := _instance(DOOR)
			door.name = id
			door.set(&"width", width)
			door.set(&"height", float(opening.height))
			if opening.has("material"):
				door.set(&"material", opening.material)
			if opening.has("style"):
				door.set(&"model", load(DOOR_STYLE % [opening.style, opening.style]))
			door.position = Vector3(middle, 0, 0)
			body.add_child(door)
		elif opening.kind == "window":
			_box(body, id + "Glass", Vector3(width, opening.height, GLASS),
					Vector3(middle, (sill + top) / 2.0, 0), "glass")
			var frame := Blocks.add_mesh(body, id + "Frame", _window_frame(width, opening.height),
					Vector3(middle, (sill + top) / 2.0, 0))
			frame.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			if sill > 0.0:
				_box(body, id + "Sill", Vector3(width, SILL.x, thickness + 2.0 * SILL.y),
						Vector3(middle, sill + SILL.x / 2.0, 0), "sill", false)
	_span(body, "Part%d" % (number + 1), cursor, stop, bottom, height,
			thickness, material)
	if not baseboard.is_empty() and bottom >= 0.0:
		_build_baseboard(body, wall, thickness, baseboard, -thickness / 2.0 + 0.002 + _held_back(wall, from, back), stop)


## One strip along each stretch of wall that has no way through.
func _build_baseboard(body: StaticBody3D, wall: Dictionary, thickness: float, material: String,
		start: float, stop: float) -> void:
	var length := _point(wall.from).distance_to(_point(wall.to))
	var cursor := start + SET_BACK # Just short of the wall's own ends.
	var number := 0
	var ends: Array[Vector2] = []
	for opening: Dictionary in _openings(wall, length):
		if opening.get("sill", 0.0) < BASEBOARD.x:
			ends.append(Vector2(opening.at - opening.width / 2.0 - SET_BACK, opening.at + opening.width / 2.0 + SET_BACK))
	ends.append(Vector2(stop - SET_BACK, 0))
	for gap: Vector2 in ends:
		number += 1
		if gap.x - cursor > 0.001:
			_box(body, "Baseboard%d" % number,
					Vector3(gap.x - cursor, BASEBOARD.x, thickness + 2.0 * BASEBOARD.y),
					Vector3((gap.x + cursor) / 2.0, BASEBOARD.x / 2.0, 0), material, false)
		cursor = gap.y


## The bars around a pane, as one mesh.
func _window_frame(width: float, height: float) -> Mesh:
	var key := "frame %.4f %.4f" % [width, height]
	if _meshes.has(key):
		return _meshes[key]
	var side := Vector3(FRAME.x, height, FRAME.y)
	var rail := Vector3(width - 2.0 * FRAME.x, FRAME.x, FRAME.y)
	var bars: Array[Array] = [
		[side, Vector3((FRAME.x - width) / 2.0, 0, 0)], [side, Vector3((width - FRAME.x) / 2.0, 0, 0)],
		[rail, Vector3(0, (FRAME.x - height) / 2.0, 0)], [rail, Vector3(0, (height - FRAME.x) / 2.0, 0)],
	]
	if width > WIDE_WINDOW:
		bars.append([Vector3(FRAME.x, height - 2.0 * FRAME.x, FRAME.y), Vector3.ZERO])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for bar: Array in bars:
		var mesh := BoxMesh.new()
		mesh.size = bar[0]
		tool.append_from(mesh, 0, Transform3D(Basis.IDENTITY, bar[1]))
	tool.set_material(Blocks.material("window_frame"))
	_meshes[key] = tool.commit()
	return _meshes[key]


func _span(body: StaticBody3D, id: String, from: float, to: float, bottom: float, top: float,
		thickness: float, material: String) -> void:
	if to - from > 0.001 and top - bottom > 0.001:
		_box(body, id, Vector3(to - from, top - bottom, thickness),
				Vector3((from + to) / 2.0, (bottom + top) / 2.0, 0), material)


func _build_light(parent: Node3D, light: Dictionary, copy: Dictionary) -> void:
	var node: Light3D
	var reach := float(light.get("range", 6.0))
	if light.has("spot"):
		var spot := SpotLight3D.new()
		spot.spot_angle = light.spot
		spot.spot_range = reach
		spot.spot_attenuation = 0.8
		spot.rotation = Vector3(deg_to_rad(light.get("pitch", -90.0)), deg_to_rad(light.get("yaw", 0.0)), 0)
		node = spot
	else:
		var omni := OmniLight3D.new()
		omni.omni_range = reach
		omni.omni_attenuation = 0.8
		node = omni
	var drop := LIGHT_DROP if light.get("panel", true) else 0.0
	node.name = copy.name
	node.position = Vector3(copy.at.x, _lift(light) + light.y - drop, copy.at.y)
	node.light_color = Color(String(light.color)) if light.has("color") else Color(1.0, 0.95, 0.87)
	node.light_energy = light.get("energy", 1.0) * LIGHT_ENERGY
	node.light_size = 0.3
	node.light_specular = 0.0 # Or windows would mirror it as a white disc.
	node.light_bake_mode = Light3D.BAKE_STATIC # On baked floors it costs nothing to draw.
	parent.add_child(node)
	if not light.get("panel", true):
		return
	var size := Vector3(light.size[0], 0.04, light.size[1])
	_box(node, "Panel", size, Vector3(0, LIGHT_DROP, 0), light.get("material", "light_panel"), false)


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


## Turns a list from the data into a vector if that is what the script wants.
func _like(old: Variant, new: Variant) -> Variant:
	if old is Vector3 and new is Array:
		return Vector3(new[0], new[1], new[2])
	return new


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


## One shape of a prop, as data/props.json describes it.
func _part(root: Node3D, id: String, part: Dictionary) -> void:
	var size := _vector(part.size)
	var at := _vector(part.at) + Vector3.UP * size.y / 2.0
	var solid: bool = part.get("solid", true)
	var first := root.get_child_count()
	var shape: String = part.get("shape", "box")
	if shape == "model":
		var key := "model %s %s %s%s" % [part.scene, part.only, size, " fit %s" % [part.fit] if part.has("fit") else ""]
		for surface: int in _surfaces(part): # One mesh for each, so that merging keeps them all.
			_mesh(root, id if surface == 0 else "%s_%d" % [id, surface + 1], key if surface == 0 else "%s surface %d" % [key, surface], at,
					_model_mesh.bind(part, size, surface))
			root.get_child(-1).set_meta(&"pictured", true)
	elif part.material == NOTHING:
		pass
	elif shape in ["lathe", "sphere", "tube", "prism"]:
		_mesh(root, id, "%s %s %s %s" % [shape, size, part.get("points", []), part.material], at,
				_turned_mesh.bind(shape, part, size))
	elif part.get("shape", "box") == "cylinder":
		_mesh(root, id, "cylinder %s %s" % [size, part.material], at,
				Blocks.cylinder_mesh.bind(size, part.material))
	elif part.has("radius"):
		_mesh(root, id, "rounded %s %s %s" % [size, part.radius, part.material], at,
				Blocks.rounded_mesh.bind(size, float(part.radius), part.material))
	else:
		_box(root, id, size, at, part.material, solid)
		solid = false # Done above.
	if solid:
		_solid(root, id, size, at)
	if part.has("turn"):
		for i: int in range(first, root.get_child_count()):
			(root.get_child(i) as Node3D).rotation_degrees = _vector(part.turn)


## The shapes with points. Points count from the bottom middle of the part.
func _turned_mesh(shape: String, part: Dictionary, size: Vector3) -> Mesh:
	var material := Blocks.material(part.material)
	var points: Array = part.get("points", [])
	var down := size.y / 2.0
	var mesh: ArrayMesh
	match shape:
		"sphere":
			mesh = Shapes.sphere(size, material, int(part.get("sides", 20)))
		"tube":
			var path := PackedVector3Array()
			for point: Array in points:
				path.append(_vector(point) + Vector3.DOWN * down)
			mesh = Shapes.tube(path, float(part.get("radius", 0.01)), material, int(part.get("sides", 8)))
		_:
			var outline := PackedVector2Array()
			for point: Array in points:
				outline.append(_point(point) + Vector2(0, -down))
			if shape == "lathe":
				mesh = Shapes.lathe(outline, material, int(part.get("sides", 24)))
			else:
				mesh = Shapes.prism(outline, size.z, material)
	return _with_light_uvs(mesh)


## How many materials the model's part has. 1 where there is no such part, which _model_mesh reports.
func _surfaces(part: Dictionary) -> int:
	var scene := _instance(part.scene)
	var found := scene.get_node_or_null(NodePath(String(part.only))) as MeshInstance3D
	var count := found.mesh.get_surface_count() if found != null else 1
	scene.free()
	return count


## One surface of one mesh of a downloaded model, as high as the whole part, or stretched by its `fit`
## along each axis. Its foot is on y = 0 in its file.
func _model_mesh(part: Dictionary, size: Vector3, surface: int) -> Mesh:
	var scene := _instance(part.scene)
	var found := scene.get_node_or_null(NodePath(String(part.only))) as MeshInstance3D
	if found == null:
		problems.append("%s: no part called %s" % [part.scene, part.only])
		scene.free()
		return BoxMesh.new()
	var arrays := found.mesh.surface_get_arrays(surface)
	var points := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var bounds := found.mesh.get_aabb()
	var scale := Vector3.ONE * (size.y / bounds.end.y)
	if part.has("fit"):
		scale = _vector(part.fit)
		var normals := arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array
		for i: int in normals.size():
			normals[i] = (normals[i] / scale).normalized()
		arrays[Mesh.ARRAY_NORMAL] = normals
	for i: int in points.size():
		points[i] = points[i] * scale + Vector3.DOWN * size.y / 2.0
	arrays[Mesh.ARRAY_VERTEX] = points
	for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV2]:
		arrays[extra] = null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, found.mesh.surface_get_material(surface))
	scene.free()
	return _with_light_uvs(mesh)


## Gives a mesh its second UV set, for baked light. Unwrapping throws away every
## triangle with an edge shorter than about 0.35 mm, so thin wires would vanish.
## A mesh that would lose something you can see is unwrapped as if it were larger.
func _with_light_uvs(mesh: ArrayMesh) -> ArrayMesh:
	var made := mesh.duplicate() as ArrayMesh
	made.lightmap_unwrap(Transform3D.IDENTITY, MERGED_TEXEL)
	if _keeps(made, mesh):
		return made
	made = mesh.duplicate() as ArrayMesh
	made.lightmap_unwrap(Transform3D.IDENTITY.scaled(Vector3.ONE * ENLARGED), MERGED_TEXEL * ENLARGED)
	return made


## Adds plainer versions, which Godot draws where nobody could tell them apart.
func _with_lods(mesh: ArrayMesh) -> ArrayMesh:
	var importer := ImporterMesh.from_mesh(mesh)
	importer.generate_lods(25.0, 60.0, [])
	return importer.get_mesh()


## True if every surface still has nearly all of its area.
func _keeps(after: ArrayMesh, before: ArrayMesh) -> bool:
	if after.get_surface_count() != before.get_surface_count():
		return false
	for i: int in before.get_surface_count():
		if _corners(after, i).size() != _corners(before, i).size() and _area(after, i) < _area(before, i) * 0.99:
			return false
	return true


## The corners of a surface's triangles, three for each.
func _corners(mesh: ArrayMesh, surface: int) -> PackedVector3Array:
	var arrays := mesh.surface_get_arrays(surface)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if arrays[Mesh.ARRAY_INDEX] == null:
		return points
	var corners := PackedVector3Array()
	for i: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
		corners.append(points[i])
	return corners


func _area(mesh: ArrayMesh, surface: int) -> float:
	var corners := _corners(mesh, surface)
	var area := 0.0
	for i: int in range(0, corners.size(), 3):
		area += (corners[i + 1] - corners[i]).cross(corners[i + 2] - corners[i]).length() / 2.0
	return area


func _box(parent: Node3D, id: String, size: Vector3, at: Vector3, material: String, solid := true) -> void:
	size = size.snappedf(0.0001)
	_mesh(parent, id, "%s %s" % [size, material], at, Blocks.box_mesh.bind(size, material))
	if solid:
		_solid(parent, id, size, at)


## Adds a mesh, sharing it with every other part that has the same key.
func _mesh(parent: Node3D, id: String, key: String, at: Vector3, build: Callable) -> void:
	if not _meshes.has(key):
		_meshes[key] = build.call()
	Blocks.add_mesh(parent, id, _meshes[key], at)


func _solid(parent: Node3D, id: String, size: Vector3, at: Vector3) -> void:
	var key := str(size)
	if not _shapes.has(key):
		_shapes[key] = BoxShape3D.new()
		_shapes[key].size = size
	var shape := CollisionShape3D.new()
	shape.name = id + "Shape"
	shape.shape = _shapes[key]
	shape.position = at
	parent.add_child(shape)


## Reads each scene again only after a prop was written, because it is slow.
func _instance(path: String) -> Node3D:
	if not _scenes.has(path):
		_scenes[path] = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE) as PackedScene
		if _scenes[path] == null:
			problems.append("cannot load %s" % path)
	if _scenes[path] == null:
		return Node3D.new()
	return _scenes[path].instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node3D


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
	var error := ResourceSaver.save(scene, temporary)
	var text := FileAccess.get_file_as_string(temporary)
	DirAccess.remove_absolute(temporary)
	# A full disk cuts the file short, and Godot doesn't always say so.
	if error != OK or text.count("\n[node ") != scene.get_state().get_node_count() or not text.ends_with("\n"):
		problems.append("could not save %s" % temporary)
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
		if "ExtResource(\"" in lines[i]:
			var parts := lines[i].split("ExtResource(\"")
			for j: int in range(1, parts.size()):
				var old := parts[j].get_slice("\"", 0)
				parts[j] = externals.get(old, old) + parts[j].substr(old.length())
			lines[i] = "ExtResource(\"".join(parts)
	return "\n".join(lines)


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
	# Moved into place when whole, so stopping half way never leaves a cut-short scene.
	var temporary := "%s.%d.tmp" % [path, OS.get_process_id()]
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file != null:
		file.store_string(text)
		file.close()
	if FileAccess.get_md5(temporary) != text.md5_text() or DirAccess.rename_absolute(temporary, path) != OK:
		problems.append("could not write %s" % path)
		DirAccess.remove_absolute(temporary)
		return false
	if path.begins_with(PROP_SCENES): # Floors use it.
		_scenes.clear()
	return true


static func _point(value: Array) -> Vector2:
	return Vector2(value[0], value[1])


func _vector(value: Array) -> Vector3:
	return Vector3(value[0], value[1], value[2])
