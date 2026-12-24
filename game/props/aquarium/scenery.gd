class_name Scenery
## Fills a tank with sand, rock and plants. "scenery" in tanks.json says which.
## The shapes were made by the sculptor and lie in generated/. Here they get
## their materials, and the water gets its snow, bubbles and beams of light.

const FOLDER := "res://game/props/aquarium/generated/"
const HARD := preload("res://game/props/aquarium/scenery.gdshader")
const SOFT := preload("res://game/props/aquarium/scenery_soft.gdshader")
const DRIFT := preload("res://game/props/aquarium/scenery_drift.gdshader")
const SHAFT := preload("res://game/props/aquarium/scenery_shaft.gdshader")
const DETAIL := preload("res://art/textures/aq_sea/detail.png")
const LOOKS: Dictionary[String, Dictionary] = {
	"ground": {"bump": 0.05, "cavity": 0.3},
	"rock": {"bump": 0.16, "cavity": 0.5, "gain": 1.35},
	"coral": {"bump": 0.1, "cavity": 0.55, "gain": 1.35},
	"things": {"bump": 0.05, "cavity": 0.45, "gain": 1.5},
	"soft": {"bump": 0.0, "cavity": 0.3, "thin": 0.55, "gain": 1.2, "sway": 0.035},
}


static func dress(tank: Tank) -> void:
	var kind: String = tank.facts.scenery
	var random := RandomNumberGenerator.new()
	random.seed = hash(tank.tank_id)
	if ResourceLoader.exists(FOLDER + kind + ".res"):
		_stand(tank, load(FOLDER + kind + ".res") as ArrayMesh)
	match kind:
		"ocean":
			_drift(tank, _snow(tank, random, 420, 0.007), {"strength": 0.4})
			_beams(tank, random, 7)
			_set_lamp(tank, Vector3(3.33, 1.2, 8.93), 1.0, Color(1.0, 0.6, 0.22) * 1.3) # The button that is lit.
		"reef":
			_drift(tank, _snow(tank, random, 60, 0.004), {"strength": 0.25})
			_drift(tank, _bubbles(random, [Vector3(-19.35, 4.9, -1.5), Vector3(-18.1, 4.8, 0.55)], 34), {"ring": true, "rise": 0.42, "wander": 0.02, "strength": 0.9})
		"kelp":
			_plant(tank, random)
			_drift(tank, _snow(tank, random, 160, 0.005), {"strength": 0.35, "color": Color(1.0, 0.95, 0.75)})
			_beams(tank, random, 3)
		"harbor":
			_drift(tank, _snow(tank, random, 130, 0.004), {"strength": 0.3, "color": Color(0.9, 0.95, 0.7)})
			_drift(tank, _bubbles(random, [Vector3(-18.5, 4.6, 6.6), Vector3(-18.6, 4.6, 12.4)], 20), {"ring": true, "rise": 0.36, "wander": 0.02, "strength": 0.8})
		"nine":
			_drift(tank, _snow(tank, random, 90, 0.004), {"strength": 0.3, "rise": -0.012, "wander": 0.05})
			_set_lamp(tank, Vector3(-14.92, tank.water.position.y + 1.45, 14.38), 3.4, Color(1.0, 0.62, 0.3) * 1.7)
		"den":
			_drift(tank, _snow(tank, random, 30, 0.003), {"strength": 0.25})
		"midnight":
			_drift(tank, _snow(tank, random, 130, 0.006), {"strength": 5.0, "rise": -0.045})


static func _set_lamp(tank: Tank, at: Vector3, reach: float, color: Color) -> void:
	tank.set_lamp(tank.global_transform * at if tank.is_inside_tree() else at, reach, color)


static func _stand(tank: Tank, mesh: ArrayMesh) -> void:
	for i: int in mesh.get_surface_count():
		var id := mesh.surface_get_name(i)
		var material := tank.wet(SOFT if id == "soft" else HARD, LOOKS[id].merged({"detail": DETAIL}))
		mesh.surface_set_material(i, material)
	var node := _show(tank, "Scenery", mesh)
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED


static func _show(tank: Tank, id: String, mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = id
	node.mesh = mesh
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tank.add_child(node)
	return node


## Giant kelp, one plant drawn many times.
static func _plant(tank: Tank, random: RandomNumberGenerator) -> void:
	var places := Sculptor.kelp_places()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = load(FOLDER + "kelp_plant.res") as ArrayMesh
	many.mesh.surface_set_material(0, tank.wet(SOFT, {"detail": DETAIL, "bump": 0.05, "cavity": 0.45, "thin": 0.6, "sway": 0.19}))
	many.instance_count = places.size()
	for i: int in places.size():
		# The tops trail along the surface, away from the glass.
		var tall := random.randf_range(0.9, 0.985)
		var basis := Basis(Vector3.UP, random.randf_range(-1.5, 1.5)).scaled(Vector3(1, tall, 1))
		many.set_instance_transform(i, Transform3D(basis, Vector3(places[i].x, tank.water.position.y + 0.15, places[i].z)))
	var node := MultiMeshInstance3D.new()
	node.name = "Kelp"
	node.multimesh = many
	node.custom_aabb = tank.water
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tank.add_child(node)


# --- In the water ---

static func _snow(tank: Tank, random: RandomNumberGenerator, count: int, size: float) -> ArrayMesh:
	var at: Array[Vector3] = []
	var sizes: Array[float] = []
	for i: int in count:
		at.append(tank.water.position + tank.water.size * Vector3(random.randf(), random.randf(), random.randf()))
		sizes.append(size * random.randf_range(0.35, 1.0) * (1.7 if i % 11 == 0 else 1.0))
	return _flecks(random, at, sizes)


static func _bubbles(random: RandomNumberGenerator, from: Array[Vector3], count: int) -> ArrayMesh:
	var at: Array[Vector3] = []
	var sizes: Array[float] = []
	for i: int in count:
		at.append(from[i % from.size()])
		sizes.append(random.randf_range(0.004, 0.013))
	return _flecks(random, at, sizes)


## Squares that scenery_drift.gdshader turns to the camera and moves.
static func _flecks(random: RandomNumberGenerator, at: Array[Vector3], sizes: Array[float]) -> ArrayMesh:
	var points := PackedVector3Array()
	var corners := PackedVector2Array()
	var facts := PackedVector2Array()
	var order := PackedInt32Array()
	for i: int in at.size():
		var luck := random.randf()
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			points.append(at[i])
			corners.append(corner)
			facts.append(Vector2(sizes[i], luck))
		for k: int in [0, 1, 2, 0, 2, 3]:
			order.append(i * 4 + k)
	return _sheet(points, corners, facts, order)


static func _sheet(points: PackedVector3Array, corners: PackedVector2Array, facts: PackedVector2Array, order: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = corners
	arrays[Mesh.ARRAY_TEX_UV2] = facts
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _drift(tank: Tank, mesh: ArrayMesh, values: Dictionary) -> void:
	mesh.surface_set_material(0, tank.wet(DRIFT, values))
	var node := _show(tank, "Bubbles" if values.has("ring") else "Snow", mesh)
	node.custom_aabb = tank.water


## Beams from the surface, leaning the way the light does.
static func _beams(tank: Tank, random: RandomNumberGenerator, count: int) -> void:
	var points := PackedVector3Array()
	var corners := PackedVector2Array()
	var facts := PackedVector2Array()
	var order := PackedInt32Array()
	var water := tank.water
	for i: int in count:
		var wide := random.randf_range(0.35, 0.95) * water.size.x / 15.0
		var x := water.position.x + (i + random.randf_range(0.2, 0.8)) / count * water.size.x
		var z := water.position.z + water.size.z * random.randf_range(0.3, 0.85)
		var deep := water.size.y * random.randf_range(0.6, 0.85)
		# It stops above the tunnel.
		if not tank.hollows.is_empty():
			deep = minf(deep, water.end.y - tank.hollows[0].end.y - 0.1)
		var lean := Vector3(-0.3, -1, 0.05) * deep
		var luck := random.randf()
		var top := Vector3(x, water.end.y - 0.02, z)
		var first := points.size()
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			var out := (corner.x - 0.5) * wide * (1.0 + corner.y * 1.1)
			points.append(top + lean * corner.y + (Vector3(out, 0, 0) if water.size.x > water.size.z else Vector3(0, 0, out * 3.0)))
			corners.append(corner)
			facts.append(Vector2(luck, 0.0))
		for k: int in [0, 1, 2, 0, 2, 3]:
			order.append(first + k)
	var mesh := _sheet(points, corners, facts, order)
	mesh.surface_set_material(0, tank.wet(SHAFT))
	_show(tank, "Beams", mesh)
