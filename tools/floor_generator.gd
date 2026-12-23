class_name FloorGenerator
## Turns data/props.json and data/floors/*.json into scenes.
##
## Each floor gets two scenes in floors/<id>/:
##   generated.tscn  rebuilt from data every time. Never edit it.
##   floor.tscn      instances generated.tscn and belongs to people. It is
##                   created once and never written again.
## The same data always gives the same bytes, so a rebuild shows only real changes.

const PROPS := "res://data/props.json"
const MORE_PROPS := "res://data/props/" # One file for each floor that has its own.
const FLOORS := "res://data/floors/"
const SCHEMAS := "res://data/schema/"
const PROP_SCENES := "res://game/props/generated/"
const DOOR := "res://game/core/door.tscn"
const SLAB := 0.2
const GLASS := 0.03
const LIGHT_DROP := 0.35
const LIGHT_ENERGY := 2.6
const BASEBOARD := Vector2(0.09, 0.012) # Height, and depth out from the wall.
const FRAME := Vector2(0.05, 0.09) # Width and depth of a window's bars.
const WIDE_WINDOW := 2.0 # Wider windows get a bar down the middle.
const MERGED_TEXEL := 0.05 # Lightmap detail for merged props, in metres.
const NOTHING := "none" # The material of a part that is solid but unseen.
const SILL := Vector2(0.03, 0.05) # Height, and depth out from the wall.

var problems := PackedStringArray()
## Where floor scenes go. Tests point this at a temporary folder.
var floors_out := "res://floors/"

var _meshes: Dictionary[String, Mesh] = {}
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
	_remove_old_props()
	for id: String in floor_ids():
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
		_merge(root, kind)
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
func _merge(root: Node3D, kind: String) -> void:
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
			arrays[extra] = null
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		tools[material].append_from(plain, 0, part.transform)
		root.remove_child(part)
		part.free()
	var merged := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(merged)
	merged.lightmap_unwrap(Transform3D.IDENTITY, MERGED_TEXEL)
	_meshes.clear()
	_meshes["merged " + kind] = merged
	var model := Blocks.add_mesh(root, "Model", merged, Vector3.ZERO)
	root.move_child(model, 0)


func _build_floor(data: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = String(data.id).to_pascal_case()
	var rooms := _group(root, "Rooms")
	for room: Dictionary in data.rooms:
		_build_room(rooms, room, data.height)
	var walls := _group(root, "Walls")
	for wall: Dictionary in data.walls:
		_build_wall(walls, wall, data.height, data.get("baseboard", ""))
	var props := _group(root, "Props")
	for prop: Dictionary in data.get("props", []):
		var definition: Dictionary = _props[prop.kind]
		var path: String = definition.get("scene", PROP_SCENES + prop.kind + ".tscn")
		for copy: Dictionary in _copies(prop):
			var node := _instance(path)
			node.name = copy.name
			node.position = Vector3(copy.at.x, ground_at(data.rooms, copy.at) + prop.get("y", 0.0), copy.at.y)
			var turn := float(prop.get("yaw", 0.0))
			if prop.has("yaw_vary"): # From the name, so a rebuild never moves anything.
				turn += prop.yaw_vary * (float(String(copy.name).md5_text().left(4).hex_to_int()) / 0x7fff - 1.0)
			node.rotation.y = deg_to_rad(snappedf(turn, 0.1))
			if prop.has("scale"):
				node.scale = Vector3.ONE * float(prop.scale)
			for key: String in prop.get("set", {}):
				if not key in node:
					problems.append("%s: %s has no value called %s" % [data.id, prop.id, key])
				node.set(key, prop.set[key])
			props.add_child(node)
	var lights := _group(root, "Lights")
	for light: Dictionary in data.get("lights", []):
		for copy: Dictionary in _copies(light):
			_build_light(lights, light, copy)
	var reflections := _group(root, "Reflections")
	for room: Dictionary in data.rooms:
		_build_reflection(reflections, room, data.height)
	return root


func _build_room(parent: Node3D, room: Dictionary, default_height: float) -> void:
	var rect: Array = room.rect
	var size := Vector3(rect[2] - rect[0], SLAB, rect[3] - rect[1])
	var height := float(room.get("height", default_height))
	var body := StaticBody3D.new()
	body.name = String(room.id).to_pascal_case()
	body.position = Vector3((rect[0] + rect[2]) / 2.0, 0, (rect[1] + rect[3]) / 2.0)
	parent.add_child(body)
	if room.has("slope"):
		_build_slope(body, room)
	else:
		_box(body, "Floor", size, Vector3(0, -SLAB / 2.0, 0), room.floor)
	_box(body, "Ceiling", size, Vector3(0, height + SLAB / 2.0, 0), room.ceiling)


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
	var angle := atan2(drop, run)
	var long := Vector2(run, drop).length()
	var basis := Basis(Vector3.BACK, -down * angle) if across else Basis(Vector3.RIGHT, down * angle)
	var half := (top + foot) / 2.0 - middle
	var at := (Vector3(half, -drop / 2.0, 0) if across else Vector3(0, -drop / 2.0, half)) + basis * Vector3.DOWN * SLAB / 2.0
	var before := body.get_child_count()
	_box(body, "FloorSlope", Vector3(long, SLAB, wide) if across else Vector3(wide, SLAB, long), at, room.floor)
	for i: int in range(before, body.get_child_count()):
		(body.get_child(i) as Node3D).basis = basis


## The height of the floor at a point on the plan: 0, or less on a slope.
static func ground_at(rooms: Array, at: Vector2) -> float:
	for room: Dictionary in rooms:
		var rect: Array = room.rect
		if room.has("slope") and at.x >= rect[0] and at.x <= rect[2] and at.y >= rect[1] and at.y <= rect[3]:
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
	probe.position = Vector3((rect[0] + rect[2]) / 2.0, (height + low) / 2.0, (rect[1] + rect[3]) / 2.0)
	probe.size = Vector3(rect[2] - rect[0], height - low, rect[3] - rect[1]) + Vector3.ONE * 0.3
	probe.box_projection = true
	probe.blend_distance = 0.2
	probe.max_distance = 60.0
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	parent.add_child(probe)


## A wall's body sits at its start with +X running along it.
func _build_wall(parent: Node3D, wall: Dictionary, default_height: float, baseboard: String) -> void:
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
	var bottom := float(wall.get("bottom", 0.0))
	for opening: Dictionary in _openings(wall, length):
		var id := String(opening.id).to_pascal_case()
		var width := float(opening.width)
		var middle := float(opening.at)
		var sill := float(opening.get("sill", 0.0))
		var top := sill + float(opening.height)
		number += 1
		_span(body, "Part%d" % number, cursor, middle - width / 2.0, bottom, height, thickness, material)
		_span(body, id + "Below", middle - width / 2.0, middle + width / 2.0, bottom, sill, thickness, material)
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
			var frame := Blocks.add_mesh(body, id + "Frame", _window_frame(width, opening.height),
					Vector3(middle, (sill + top) / 2.0, 0))
			frame.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			if sill > 0.0:
				_box(body, id + "Sill", Vector3(width, SILL.x, thickness + 2.0 * SILL.y),
						Vector3(middle, sill + SILL.x / 2.0, 0), "sill", false)
	_span(body, "Part%d" % (number + 1), cursor, length + thickness / 2.0 - 0.002, bottom, height,
			thickness, material)
	if not baseboard.is_empty() and bottom >= 0.0:
		_build_baseboard(body, wall, length, thickness, baseboard)


## One strip along each stretch of wall that has no way through.
func _build_baseboard(body: StaticBody3D, wall: Dictionary, length: float, thickness: float,
		material: String) -> void:
	var cursor := -thickness / 2.0 + 0.002
	var number := 0
	var ends: Array[Vector2] = []
	for opening: Dictionary in _openings(wall, length):
		if opening.get("sill", 0.0) < BASEBOARD.x:
			ends.append(Vector2(opening.at - opening.width / 2.0, opening.at + opening.width / 2.0))
	ends.append(Vector2(length + thickness / 2.0 - 0.002, 0))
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
	node.position = Vector3(copy.at.x, light.y - drop, copy.at.y)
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
	if part.material == NOTHING:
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
	mesh.lightmap_unwrap(Transform3D.IDENTITY, MERGED_TEXEL)
	return mesh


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
