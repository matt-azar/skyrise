class_name PenthouseMini
## Reads the penthouse's own floor data and works out the dollhouse from it: a
## block for every wall, floor and piece of furniture. Change the penthouse and
## the dollhouse follows. All of it is plain sums, so it can run on a thread.

const CUT := 2.7 # Walls stop here, in real meters, so one can look in.
const MOST_PARTS := 16 # For one piece of furniture.
const SMALLEST := 0.09
const COLORS: Dictionary[String, Color] = {
	"pent_walnut": Color(0.27, 0.16, 0.09), "pent_brass": Color(0.72, 0.53, 0.27), "pent_velvet": Color(0.08, 0.2, 0.16),
	"pent_rust": Color(0.42, 0.16, 0.09), "pent_cream": Color(0.78, 0.7, 0.55), "pent_plaster": Color(0.72, 0.68, 0.6),
	"pent_parquet": Color(0.36, 0.23, 0.13), "pent_wallpaper": Color(0.11, 0.2, 0.17), "pent_deck": Color(0.34, 0.27, 0.2),
	"pent_rug": Color(0.13, 0.25, 0.21), "marble_black": Color(0.06, 0.06, 0.065), "travertine": Color(0.66, 0.58, 0.46),
	"stone_dark": Color(0.16, 0.16, 0.17), "stone": Color(0.5, 0.48, 0.44), "terrazzo": Color(0.6, 0.57, 0.5), "leather": Color(0.24, 0.13, 0.08),
	"metal_dark": Color(0.09, 0.09, 0.1), "metal": Color(0.5, 0.5, 0.5), "steel": Color(0.5, 0.5, 0.5), "chrome": Color(0.7, 0.7, 0.72),
	"glass": Color(0.32, 0.42, 0.44), "lamp_glow": Color(1.0, 0.75, 0.42), "light_panel": Color(1.0, 0.85, 0.6), "wood": Color(0.42, 0.29, 0.18),
	"plant": Color(0.12, 0.25, 0.1), "book_green": Color(0.12, 0.24, 0.17), "book_red": Color(0.35, 0.1, 0.08), "book_tan": Color(0.5, 0.38, 0.24),
	"plaster": Color(0.72, 0.7, 0.66), "white_gloss": Color(0.8, 0.8, 0.78), "plastic_black": Color(0.05, 0.05, 0.05), "fabric": Color(0.4, 0.38, 0.35),
}


## One storey: its rooms, and the boxes that stand in it.
class Storey:
	var rooms: Dictionary[String, Rect2] = {}
	var walls: Array = [] # The data, for drawing plans.
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var glow_points := PackedVector3Array()
	var glow_normals := PackedVector3Array()
	var glow_colors := PackedColorArray()
	var solid: Array[Rect2] = [] # Furniture on the plan, so figures stand clear of it.


## Every storey, lowest first. `sizes` gives the shape of downloaded models by path.
static func read(sizes: Dictionary, shapes := true) -> Array[Storey]:
	var result: Array[Storey] = []
	var kinds := {}
	if shapes:
		kinds = _kinds()
	for data: Dictionary in floors():
		var base := result.size()
		for list: String in ["rooms", "walls", "props"]:
			for item: Dictionary in data.get(list, []):
				var number := base + int(item.get("storey", 0))
				while result.size() <= number:
					result.append(Storey.new())
				var storey := result[number]
				match list:
					"rooms":
						_add_room(storey, item, shapes)
					"walls":
						storey.walls.append(item)
						if shapes:
							_add_wall(storey, item, float(data.height))
					"props":
						if shapes and kinds.has(item.kind):
							_add_prop(storey, item, kinds[item.kind], sizes)
	return result


## Where the plan's [0, 0] lies on the floor. In the finale the rooms stand in the castle on B10.
static func origin() -> Vector2:
	if not Building.with_finale:
		return Vector2.ZERO
	var at: Array = Building.read_json("res://data/finale/b10.json").house
	return Vector2(at[0], at[1])


## The data of every floor that is part of the penthouse, lowest first.
static func floors() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if Building.with_finale:
		result.append(_castle())
		return result
	var done: Array[String] = []
	for stop: Dictionary in Building.stops_above_ground():
		var id := String(stop.floor)
		if id.begins_with("penthouse") and not id in done:
			done.append(id)
			result.append(Building.read_json("res://data/floors/%s.json" % id))
	return result


## The rooms in the castle, as if they stood round [0, 0].
static func _castle() -> Dictionary:
	var data := Building.read_json("res://data/floors/inferno_1.json")
	var from := origin()
	var near := func(at: Array) -> bool: return absf(at[0] - from.x) < 22.0 and absf(at[1] - from.y) < 17.0
	var back := func(at: Array) -> Array: return [at[0] - from.x, at[1] - from.y]
	for room: Dictionary in data.rooms:
		room.rect = back.call(room.rect.slice(0, 2)) + back.call(room.rect.slice(2, 4))
	data.walls = data.walls.filter(func(wall: Dictionary) -> bool: return near.call(wall.from))
	for wall: Dictionary in data.walls:
		wall.from = back.call(wall.from)
		wall.to = back.call(wall.to)
	data.props = data.props.filter(func(prop: Dictionary) -> bool: return near.call(prop.at))
	for prop: Dictionary in data.props:
		prop.at = back.call(prop.at)
	return data


static func _kinds() -> Dictionary:
	var result: Dictionary = (Building.read_json("res://data/props.json").props as Dictionary).duplicate()
	if DirAccess.dir_exists_absolute("res://data/props"):
		for file: String in DirAccess.get_files_at("res://data/props"):
			if file.get_extension() == "json":
				result.merge(Building.read_json("res://data/props/" + file).props)
	return result


## Paths of the downloaded models in the penthouse, to be measured beforehand.
static func models() -> PackedStringArray:
	var kinds := _kinds()
	var result := PackedStringArray()
	for data: Dictionary in floors():
		for item: Dictionary in data.get("props", []):
			var kind: Dictionary = kinds.get(item.kind, {})
			for model: Dictionary in kind.get("models", []):
				if not model.scene in result:
					result.append(model.scene)
			if kind.has("scene") and not kind.scene in result:
				result.append(kind.scene)
	return result


static func _add_room(storey: Storey, room: Dictionary, shapes: bool) -> void:
	var rect: Array = room.rect
	var area := Rect2(rect[0], rect[1], rect[2] - rect[0], rect[3] - rect[1])
	storey.rooms[room.id] = area
	if shapes:
		_box(storey, Transform3D(Basis.IDENTITY, Vector3(area.get_center().x, -0.1, area.get_center().y)), Vector3(area.size.x, 0.2, area.size.y), room.floor)


static func _add_wall(storey: Storey, wall: Dictionary, default_height: float) -> void:
	var from := Vector2(wall.from[0], wall.from[1])
	var along := Vector2(wall.to[0], wall.to[1]) - from
	var length := along.length()
	var height := minf(float(wall.get("height", default_height)), CUT)
	var thick := maxf(float(wall.get("thickness", 0.2)), 0.1)
	var paint: String = wall.get("material", "plaster")
	var place := Transform3D(Basis(Vector3.UP, -along.angle()), Vector3(from.x, 0, from.y))
	var openings: Array = wall.get("openings", [])
	if wall.has("windows"):
		var windows: Dictionary = wall.windows
		var step: float = windows.width + windows.gap
		var count := floori((length - windows.gap) / step)
		openings = []
		for i: int in count:
			openings.append({"at": (length - (count - 1) * step) / 2.0 + i * step, "width": windows.width, "sill": windows.sill, "height": windows.height})
	openings = openings.duplicate()
	openings.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
	var cursor := -thick / 2.0
	for opening: Dictionary in openings:
		var start: float = opening.at - opening.width / 2.0
		_piece(storey, place, cursor, start, 0.0, height, thick, paint)
		var sill: float = opening.get("sill", 0.0)
		_piece(storey, place, start, start + opening.width, 0.0, minf(sill, height), thick, paint)
		_piece(storey, place, start, start + opening.width, sill + opening.height, height, thick, paint)
		cursor = start + opening.width
	_piece(storey, place, cursor, length + thick / 2.0, 0.0, height, thick, paint)


static func _piece(storey: Storey, place: Transform3D, from: float, to: float, low: float, high: float, thick: float, paint: String) -> void:
	if to - from > 0.01 and high - low > 0.01:
		_box(storey, place * Transform3D(Basis.IDENTITY, Vector3((from + to) / 2.0, (low + high) / 2.0, 0)), Vector3(to - from, high - low, thick), paint)


static func _add_prop(storey: Storey, item: Dictionary, kind: Dictionary, sizes: Dictionary) -> void:
	var parts: Array[Array] = [] # Transform, size, material.
	for box: Dictionary in kind.get("boxes", []):
		var size := _vector(box.size)
		if box.material == "none" or size[size.max_axis_index()] < SMALLEST:
			continue
		var turn := _vector(box.get("turn", [0, 0, 0])) * (PI / 180.0)
		var middle := _vector(box.at) + Vector3.UP * size.y / 2.0
		var shape: String = box.get("shape", "box")
		if shape == "tube": # As thick as it is, and along its longest side.
			size = size.max(Vector3.ONE * float(box.get("radius", 0.01)) * 2.0)
			if size.x * size.y * size.z > 0.05:
				continue
		elif shape in ["cylinder", "lathe", "sphere"]:
			size *= Vector3(0.84, 1.0, 0.84)
		parts.append([Transform3D(Basis.from_euler(turn), middle), size, String(box.material)])
	parts.sort_custom(func(a: Array, b: Array) -> bool: return _bulk(a[1]) > _bulk(b[1]))
	parts = parts.slice(0, MOST_PARTS)
	var models: Array = (kind.get("models", []) as Array).duplicate()
	if kind.has("scene"):
		models.append({"scene": kind.scene, "at": [0, 0, 0]})
	for model: Dictionary in models:
		var known: Array = sizes.get(model.scene, [])
		if known.is_empty():
			continue
		var bounds: AABB = known[0]
		var scale := Vector3.ONE * float(model.get("scale", 1.0))
		var basis := Basis.from_euler(_vector(model.get("turn", [0, 0, 0])) * (PI / 180.0)).scaled_local(scale)
		var middle := _vector(model.at) + basis * bounds.get_center()
		parts.append([Transform3D(basis, middle), bounds.size, known[1]])
	var repeat: Dictionary = item.get("repeat", {"count": [1, 1], "step": [0, 0]})
	var ground: float = item.get("y", 0.0)
	for column: int in int(repeat.count[0]):
		for row: int in int(repeat.count[1]):
			var at := Vector3(item.at[0] + repeat.step[0] * column, ground, item.at[1] + repeat.step[1] * row)
			var place := Transform3D(Basis(Vector3.UP, deg_to_rad(item.get("yaw", 0.0))).scaled(Vector3.ONE * float(item.get("scale", 1.0))), at)
			for part: Array in parts:
				var there: Transform3D = place * (part[0] as Transform3D)
				if there.origin.y - (part[1] as Vector3).y / 2.0 > CUT + 0.2: # Things on the ceiling went with it.
					continue
				_box(storey, there, part[1], part[2])
				var bounds := there * AABB(-(part[1] as Vector3) / 2.0, part[1])
				if bounds.position.y < 1.6 and bounds.end.y > 0.12:
					storey.solid.append(Rect2(bounds.position.x, bounds.position.z, bounds.size.x, bounds.size.z))


static func _bulk(size: Vector3) -> float:
	return size.x * size.y + size.y * size.z + size.x * size.z


## A box, straight into the lists a mesh is made from.
static func _box(storey: Storey, place: Transform3D, size: Vector3, paint: String) -> void:
	var color := color_of(paint)
	var glows := paint == "lamp_glow" or paint == "light_panel" or " g" in paint
	var half := size / 2.0
	for axis: int in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for side: float in [-1.0, 1.0]:
			var normal := Vector3.ZERO
			normal[axis] = side
			var corners: Array[Vector3] = []
			for step: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var corner := Vector3.ZERO
				corner[axis] = half[axis] * side
				corner[u] = half[u] * step.x
				corner[v] = half[v] * step.y
				corners.append(place * corner)
			var way := (place.basis * normal).normalized()
			for i: int in ([0, 2, 1, 0, 3, 2] if side > 0.0 else [0, 1, 2, 0, 2, 3]): # Clockwise from outside.
				if glows:
					storey.glow_points.append(corners[i])
					storey.glow_normals.append(way)
					storey.glow_colors.append(color)
				else:
					storey.points.append(corners[i])
					storey.normals.append(way)
					storey.colors.append(color)


static func color_of(paint: String) -> Color:
	if paint.begins_with("#"):
		return Color(paint.get_slice(" ", 0)).srgb_to_linear()
	return COLORS.get(paint, Color(0.35, 0.32, 0.28))


## The mesh of a storey. Only the main thread may call this.
static func mesh_of(storey: Storey) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for set_of: Array in [[storey.points, storey.normals, storey.colors, false], [storey.glow_points, storey.glow_normals, storey.glow_colors, true]]:
		if (set_of[0] as PackedVector3Array).is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = set_of[0]
		arrays[Mesh.ARRAY_NORMAL] = set_of[1]
		arrays[Mesh.ARRAY_COLOR] = set_of[2]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.roughness = 0.62
		if set_of[3]:
			paint.emission_enabled = true
			paint.emission = Color(1.0, 0.68, 0.34)
			paint.emission_energy_multiplier = 1.6
		mesh.surface_set_material(mesh.get_surface_count() - 1, paint)
	return mesh


## The room at a place on the plan, or "".
static func room_at(storey: Storey, at: Vector2) -> String:
	for id: String in storey.rooms:
		if storey.rooms[id].grow(0.05).has_point(at):
			return id
	return ""


## Somewhere to stand in a room, clear of the furniture.
static func free_spot(storey: Storey, room: String, random: RandomNumberGenerator) -> Vector2:
	var area := storey.rooms[room].grow(-0.7)
	var best := area.get_center()
	for attempt: int in 60:
		var at := area.position + area.size * Vector2(random.randf(), random.randf())
		var clear := true
		for thing: Rect2 in storey.solid:
			if thing.grow(0.3).has_point(at):
				clear = false
				break
		if clear:
			return at
	return best


static func _vector(value: Array) -> Vector3:
	return Vector3(value[0], value[1], value[2])
