class_name CityBuilder
extends RefCounted
## Builds the city's meshes from data/city into game/city/generated.
##
## Each building is its real footprint raised to its real height. Its age and
## height choose a facade style, prewar towers step back as they rise, and roofs
## near the tower get stair houses and water tanks.

const OUT := "res://game/city/generated/"
const CHUNK := 650.0
const NEAR := 900.0
const DIRECTIONS := 8
const PARK: Array[Vector2] = [Vector2(-230, -150), Vector2(622, -150), Vector2(622, -4190), Vector2(-230, -4190)]
const LAMP_STEP := 32.0

enum Style {WALK_UP, PREWAR, POSTWAR, GLASS, PLAIN}

var _tools: Dictionary[Vector2i, SurfaceTool] = {}
var _tool: SurfaceTool
var _color := Color()


func build() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	for old: String in DirAccess.get_files_at(OUT):
		DirAccess.remove_absolute(OUT + old)
	var root := Node3D.new()
	root.name = "Blocks"
	_build_buildings(root)
	_build_streets(root)
	_build_park(root)
	var scene := PackedScene.new()
	for child: Node in root.get_children():
		child.owner = root
	scene.pack(root)
	ResourceSaver.save(scene, OUT + "blocks.scn", ResourceSaver.FLAG_COMPRESS)
	root.free()


func _build_buildings(root: Node3D) -> void:
	for building: Array in Building.read_json("res://data/city/buildings.json").buildings:
		var ring := points_of(building[3])
		var middle := _middle(ring)
		var key := Vector2i((middle / CHUNK).round()) if middle.length() < 2700.0 else Vector2i(999, signi(int(middle.y)))
		if not _tools.has(key):
			_tools[key] = SurfaceTool.new()
			_tools[key].begin(Mesh.PRIMITIVE_TRIANGLES)
		_tool = _tools[key]
		_raise(ring, building[2], building[1], middle.length(), hash(building[0]) % 1009 / 1009.0)
	var material := ShaderMaterial.new()
	material.shader = load("res://game/city/facade.gdshader")
	for key: Vector2i in _tools:
		_add(root, "Buildings_%d_%d" % [key.x, key.y], _tools[key], material)


static func points_of(flat: Array) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for i: int in range(0, flat.size(), 2):
		ring.append(Vector2(flat[i], flat[i + 1]) / 10.0)
	return ring


static func style_of(year: int, height: float) -> Style:
	if year >= 1985 or (year >= 1958 and height > 130.0):
		return Style.GLASS if height > 45.0 else Style.POSTWAR
	if year >= 1946:
		return Style.POSTWAR
	return Style.PREWAR if height > 26.0 else Style.WALK_UP


func _raise(ring: PackedVector2Array, height: float, year: int, distance: float, seed_value: float) -> void:
	var style := style_of(year, height)
	_color = Color(seed_value, style / 8.0, height / 500.0)
	var tiers: Array[Vector2] = [Vector2(0, height)] # Bottom and top of each.
	var step := 0.0
	if year < 1946 and height > 60.0:
		tiers = [Vector2(0, height * 0.42), Vector2(height * 0.42, height * 0.72), Vector2(height * 0.72, height * 0.9), Vector2(height * 0.9, height)]
		step = clampf(sqrt(absf(_area(ring))) * 0.09, 1.5, 9.0)
	elif height > 200.0 and year < 2000:
		tiers = [Vector2(0, height * 0.12), Vector2(height * 0.12, height)]
		step = 5.0
	for tier: Vector2 in tiers:
		if tier.x > 0.0:
			var smaller := Geometry2D.offset_polygon(ring, -step, Geometry2D.JOIN_MITER)
			# A shape too small to step back keeps going straight up.
			if not smaller.is_empty() and absf(_area(smaller[0])) > 90.0:
				ring = smaller[0]
		if _area(ring) < 0.0:
			ring.reverse()
		_walls(ring, tier.x, tier.y, style)
		_cap(ring, tier.y)
	if distance < NEAR and height > 9.0:
		_roof_things(ring, height, style, seed_value)


func _walls(ring: PackedVector2Array, bottom: float, top: float, style: Style) -> void:
	var bay: float = [2.6, 2.7, 3.2, 1.6][style]
	var storey: float = [3.5, 3.6, 3.7, 3.9][style]
	var low := roundf(bottom / storey)
	var high := maxf(roundf(top / storey), low + 1.0)
	for i: int in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var bays := maxf(roundf(a.distance_to(b) / bay), 1.0)
		var out := (b - a).orthogonal().normalized()
		_quad([Vector3(a.x, bottom, a.y), Vector3(b.x, bottom, b.y), Vector3(b.x, top, b.y), Vector3(a.x, top, a.y)],
				[Vector2(0, low), Vector2(bays, low), Vector2(bays, high), Vector2(0, high)],
				Vector3(out.x, 0, out.y))


func _cap(ring: PackedVector2Array, height: float) -> void:
	var indices := Geometry2D.triangulate_polygon(ring)
	for i: int in range(0, indices.size(), 3):
		var corners: Array[Vector3] = []
		for j: int in 3:
			var point := ring[indices[i + j]]
			corners.append(Vector3(point.x, height, point.y))
		_triangle(corners, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Vector3.UP)


func _roof_things(ring: PackedVector2Array, height: float, style: Style, seed_value: float) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = int(seed_value * 100000.0)
	var area := absf(_area(ring))
	_color.g = Style.PLAIN / 8.0
	for i: int in clampi(int(area / 160.0) + 1, 1, 5):
		var at := _inside(ring, random, 2.5)
		if at == Vector2.INF:
			continue
		var size := Vector3(random.randf_range(2.5, 6.5), random.randf_range(2.2, 4.5), random.randf_range(2.5, 6.5))
		_box(Vector3(at.x, height, at.y), size)
	if style <= Style.PREWAR and height > 18.0 and random.randf() < 0.6:
		var at := _inside(ring, random, 2.5)
		if at != Vector2.INF:
			_tank(Vector3(at.x, height, at.y))


## A random point well inside a shape, or INF.
func _inside(ring: PackedVector2Array, random: RandomNumberGenerator, margin: float) -> Vector2:
	var inner := Geometry2D.offset_polygon(ring, -margin)
	if inner.is_empty():
		return Vector2.INF
	var box := Rect2(inner[0][0], Vector2.ZERO)
	for point: Vector2 in inner[0]:
		box = box.expand(point)
	for attempt: int in 12:
		var at := box.position + box.size * Vector2(random.randf(), random.randf())
		if Geometry2D.is_point_in_polygon(at, inner[0]):
			return at
	return Vector2.INF


func _box(base: Vector3, size: Vector3) -> void:
	var half := Vector2(size.x, size.z) / 2.0
	var ring := PackedVector2Array([Vector2(-half.x, -half.y), Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)])
	for i: int in 4:
		ring[i] += Vector2(base.x, base.z)
	_prism(ring, base.y, base.y + size.y)
	_cap(ring, base.y + size.y)


## A wooden water tank on legs with a pointed lid.
func _tank(base: Vector3) -> void:
	for leg: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_box(base + Vector3(leg.x, 0, leg.y), Vector3(0.2, 3.0, 0.2))
	var ring := PackedVector2Array()
	for i: int in 10:
		ring.append(Vector2.from_angle(TAU * i / 10.0) * 1.9 + Vector2(base.x, base.z))
	_prism(ring, base.y + 3.0, base.y + 6.6)
	for i: int in 10:
		var a := ring[i]
		var b := ring[(i + 1) % 10]
		var corners: Array[Vector3] = [Vector3(a.x, base.y + 6.6, a.y), Vector3(b.x, base.y + 6.6, b.y), base + Vector3.UP * 7.8]
		_triangle(corners, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Vector3(a.x + b.x - 2 * base.x, 3, a.y + b.y - 2 * base.z).normalized())


func _prism(ring: PackedVector2Array, bottom: float, top: float) -> void:
	for i: int in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var out := (b - a).orthogonal().normalized()
		_quad([Vector3(a.x, bottom, a.y), Vector3(b.x, bottom, b.y), Vector3(b.x, top, b.y), Vector3(a.x, top, a.y)],
				[Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Vector3(out.x, 0, out.y))


func _quad(corners: Array[Vector3], uvs: Array[Vector2], normal: Vector3) -> void:
	_triangle([corners[0], corners[1], corners[2]], [uvs[0], uvs[1], uvs[2]], normal)
	_triangle([corners[0], corners[2], corners[3]], [uvs[0], uvs[2], uvs[3]], normal)


## Winds the triangle to face its normal, whichever way it was given.
func _triangle(corners: Array[Vector3], uvs: Array[Vector2], normal: Vector3) -> void:
	var order: Array[int] = [0, 1, 2]
	if (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(normal) > 0.0:
		order = [0, 2, 1]
	for i: int in order:
		_tool.set_color(_color)
		_tool.set_uv(uvs[i])
		_tool.set_normal(normal)
		_tool.add_vertex(corners[i])


func _build_streets(root: Node3D) -> void:
	var tool_mesh := SurfaceTool.new()
	tool_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lamps := PackedVector3Array()
	for street: Array in Building.read_json("res://data/city/streets.json").streets:
		var half := maxf(float(street[1]), 6.0) / 2.0
		var line := points_of(street[2])
		var along := 0.0
		for i: int in line.size() - 1:
			var way := (line[i + 1] - line[i]).normalized()
			var side := way.orthogonal() * half
			var length := line[i].distance_to(line[i + 1])
			# Run on a little at each end so corners fill in.
			var a := line[i] - way * minf(half, 4.0)
			var b := line[i + 1] + way * minf(half, 4.0)
			for corner: Vector3 in [Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(-1, 0, 0), Vector3(1, 1, 0), Vector3(-1, 1, 0)]:
				var at := (b if corner.y > 0.5 else a) + side * corner.x
				tool_mesh.set_normal(Vector3.UP)
				tool_mesh.set_uv(Vector2(corner.x * half, along + length * corner.y))
				tool_mesh.set_uv2(Vector2(half, 0))
				tool_mesh.add_vertex(Vector3(at.x, 0, at.y))
			var next := ceilf((along - LAMP_STEP / 2.0) / LAMP_STEP) * LAMP_STEP + LAMP_STEP / 2.0
			while next < along + length:
				var side_sign := fposmod(floorf(next / LAMP_STEP), 2.0) * 2.0 - 1.0
				var at := line[i] + way * (next - along) + side * side_sign
				lamps.append(Vector3(at.x, 8.5, at.y))
				next += LAMP_STEP
			along += length
	var asphalt := ShaderMaterial.new()
	asphalt.shader = load("res://game/city/ground.gdshader")
	# The strips may wind either way.
	_add(root, "Streets", tool_mesh, asphalt)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.72, 0.42) * 1.6
	var places: Array[Transform3D] = []
	for lamp: Vector3 in lamps:
		places.append(Transform3D(Basis.IDENTITY, lamp))
	_scatter(root, "StreetLamps", places, glow, 0.35, 0.7, [[150.0, 6, 3], [INF, 4, 1]])


func _build_park(root: Node3D) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 59
	var leaves := StandardMaterial3D.new()
	leaves.albedo_color = Color(0.045, 0.06, 0.04)
	leaves.roughness = 1.0
	leaves.metallic_specular = 0.1
	var places: Array[Transform3D] = []
	while places.size() < 9000:
		# Denser near the tower, where single trees can be made out.
		var at := Vector2(random.randf_range(PARK[0].x + 8, PARK[1].x - 8), PARK[0].y - 8 - 4020.0 * pow(random.randf(), 1.7))
		if in_lake(at) or sin(at.x * 0.021) * sin(at.y * 0.017) > 0.55: # Lawns.
			continue
		var size := random.randf_range(3.5, 7.0) * (1.0 + absf(at.y) / 3000.0)
		var shape := Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3(size, size * random.randf_range(0.8, 1.15), size))
		places.append(Transform3D(shape, Vector3(at.x, size * 1.1, at.y)))
	_scatter(root, "ParkTrees", places, leaves, 1.0, 1.7, [[230.0, 7, 4], [1000.0, 6, 2], [INF, 5, 1]])


static func in_lake(at: Vector2) -> bool:
	return ((at - Vector2(90, -1230)) / Vector2(190, 110)).length() < 1.0 \
			or ((at - Vector2(500, -330)) / Vector2(60, 90)).length() < 1.0


## Round things all over the city. `looks` are how far from the tower each kind reaches,
## and its sides and rings: few are needed for what covers a few dots of the screen. They
## are split by direction too, so that those out of sight can be left out.
func _scatter(root: Node3D, id: String, places: Array[Transform3D], material: Material, radius: float, height: float, looks: Array) -> void:
	var groups: Dictionary[Vector2i, Array] = {}
	for place: Transform3D in places:
		var far := Vector2(place.origin.x, place.origin.z).length()
		var look := 0
		while far > float(looks[look][0]):
			look += 1
		var way := int(floorf(fposmod(atan2(place.origin.x, -place.origin.z) / TAU, 1.0) * DIRECTIONS))
		(groups.get_or_add(Vector2i(look, way), []) as Array).append(place)
	for group: Vector2i in groups:
		var mesh := SphereMesh.new()
		mesh.radius = radius
		mesh.height = height
		mesh.radial_segments = looks[group.x][1]
		mesh.rings = looks[group.x][2]
		mesh.material = material
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = groups[group].size()
		var buffer := PackedFloat32Array()
		for place: Transform3D in groups[group]: # Set as one block, which also works headless.
			for row: int in 3:
				buffer.append_array([place.basis.x[row], place.basis.y[row], place.basis.z[row], place.origin[row]])
		many.buffer = buffer
		var node := MultiMeshInstance3D.new()
		node.name = "%s_%d_%d" % [id, group.x, group.y]
		node.multimesh = many
		root.add_child(node)


func _add(root: Node3D, id: String, tool_mesh: SurfaceTool, material: Material) -> void:
	tool_mesh.index()
	tool_mesh.set_material(material)
	var mesh := tool_mesh.commit()
	var node := MeshInstance3D.new()
	node.name = id
	node.mesh = mesh
	root.add_child(node)


func _middle(ring: PackedVector2Array) -> Vector2:
	var total := Vector2.ZERO
	for point: Vector2 in ring:
		total += point
	return total / ring.size()


func _area(ring: PackedVector2Array) -> float:
	var total := 0.0
	for i: int in ring.size():
		total += ring[i].cross(ring[(i + 1) % ring.size()])
	return total / 2.0
