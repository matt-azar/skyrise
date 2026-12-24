extends Prop
## The ground at Philippi: what feet stand on, the grass that grows on it, and the birds
## and smoke over it. "Ravens, crows, and kites fly o'er our heads."

const TUFTS := 3400
const PATCH := 4.0
const GRASS := preload("res://game/props/rome/field_grass.gdshader")
const BIRDS := preload("res://game/props/rome/field_birds.gdshader")
const SMOKE := preload("res://game/props/rome/field_smoke.gdshader")
## Where birds wheel: the middle, how wide, how many. Never over the hill, where eyes are high.
const FLOCKS: Array[Array] = [[Vector3(1.5, 3.5, 9.0), 3.6, 9], [Vector3(13.5, 3.48, 5.5), 3.6, 12], [Vector3(10.6, 3.5, -8.5), 1.6, 5]]
## Smoke far off, in front of the painted hills: where it stands and how it is turned.
const FIRES: Array[Array] = [[Vector3(19.7, 0.9, -1.5), -90.0], [Vector3(4.0, 0.85, 14.7), 180.0], [Vector3(11.2, 0.9, -14.7), 0.0], [Vector3(19.7, 0.8, 9.0), -90.0]]

var _wind: AudioStreamPlayer3D


func _ready() -> void:
	var land := find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var solid := CollisionShape3D.new()
	solid.name = "Ground"
	solid.shape = land.mesh.create_trimesh_shape()
	add_child(solid)
	_grow(land.mesh)
	_fly()
	for fire: Array in FIRES:
		_burn(fire[0], fire[1])
	_wind = loop("loop_rome_field_wind", Vector3(8, 2, 6), -8.0, 40.0)
	_wind.unit_size = 14.0
	FloorManager.when_complete(_wind.play)


func _grow(land: Mesh) -> void:
	var arrays := land.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var dice := RandomNumberGenerator.new()
	dice.seed = 42
	var blade := ArrayMesh.new()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 7:
		var way := Vector3.FORWARD.rotated(Vector3.UP, i * 0.9 + 0.3)
		var foot := way * 0.035
		var across := way.cross(Vector3.UP) * 0.008
		var tip := way * dice.randf_range(0.05, 0.13) + Vector3.UP * dice.randf_range(0.11, 0.24)
		for corner: Vector3 in [foot - across, foot + across, tip]:
			tool.set_normal(Vector3.UP)
			tool.set_uv(Vector2(0, corner.y))
			tool.add_vertex(corner)
	tool.commit(blade)
	var paint := ShaderMaterial.new()
	paint.shader = GRASS
	blade.surface_set_material(0, paint)
	var places: Array[Transform3D] = []
	for tries: int in TUFTS * 4:
		if places.size() == TUFTS:
			break
		var i := dice.randi() % points.size()
		if colors[i].r < dice.randf_range(0.5, 1.0):
			continue
		var at := points[i] + Vector3(dice.randf_range(-0.14, 0.14), -0.015, dice.randf_range(-0.14, 0.14))
		if absf(at.x) > 7.8 and at.x < 8.3 and at.z < 1.6: # Not in the wall.
			continue
		var turn := Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * dice.randf_range(0.6, 1.5))
		places.append(Transform3D(turn, at))
	# In patches, so that those out of sight aren't drawn and each is lit for where it is.
	var patches: Dictionary[Vector2i, Array] = {}
	for at: Transform3D in places:
		var tuft := [at, Color(dice.randf(), dice.randf(), 0, 0)]
		(patches.get_or_add(Vector2i((Vector2(at.origin.x, at.origin.z) / PATCH).floor()), []) as Array).append(tuft)
	for patch: Vector2i in patches:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = blade
		many.instance_count = patches[patch].size()
		for i: int in many.instance_count:
			many.set_instance_transform(i, patches[patch][i][0])
			many.set_instance_custom_data(i, patches[patch][i][1])
		_show(many, "Grass%d" % patches.keys().find(patch))


func _fly() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]: # Fingered wings, a wedge of tail.
		for corners: Array in [
			[Vector3(0, 0, 0.016), Vector3(side * 0.05, 0, 0.026), Vector3(0, 0, -0.018)],
			[Vector3(side * 0.05, 0, 0.026), Vector3(side * 0.045, 0, -0.012), Vector3(0, 0, -0.018)],
			[Vector3(side * 0.05, 0, 0.026), Vector3(side * 0.1, 0, 0.004), Vector3(side * 0.045, 0, -0.012)],
			[Vector3(0, 0, 0.042), Vector3(side * 0.008, 0, 0.016), Vector3(0, 0, -0.02)],
			[Vector3(0, 0, -0.01), Vector3(side * 0.016, 0, -0.05), Vector3(0, 0, -0.046)],
		]:
			for corner: Vector3 in corners:
				tool.add_vertex(corner)
	var bird := tool.commit()
	var ink := ShaderMaterial.new()
	ink.shader = BIRDS
	bird.surface_set_material(0, ink)
	var dice := RandomNumberGenerator.new()
	dice.seed = 9
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = bird
	var count := 0
	for flock: Array in FLOCKS:
		count += flock[2]
	many.instance_count = count
	var n := 0
	for flock: Array in FLOCKS:
		for i: int in flock[2]:
			var middle: Vector3 = flock[0]
			many.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * dice.randf_range(0.7, 1.25)), middle + Vector3(dice.randf_range(-0.8, 0.8), dice.randf_range(-0.16, 0.12), dice.randf_range(-0.8, 0.8))))
			many.set_instance_custom_data(n, Color(float(flock[1]) * dice.randf_range(0.45, 1.0), dice.randf_range(0.14, 0.3), dice.randf() * TAU, dice.randf()))
			n += 1
	many.custom_aabb = AABB(Vector3(-8, 2, -15), Vector3(28, 2, 30))
	_show(many, "Birds")


func _show(many: MultiMesh, id: String) -> void:
	var node := MultiMeshInstance3D.new()
	node.name = id
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)


func _burn(at: Vector3, turn: float) -> void:
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2.4, 2.7)
	sheet.center_offset = Vector3(0, 1.35, 0)
	var ink := ShaderMaterial.new()
	ink.shader = SMOKE
	ink.set_shader_parameter(&"seed", at.x * 0.37 + at.z)
	sheet.material = ink
	var node := part(sheet, at)
	node.rotation.y = deg_to_rad(turn)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
