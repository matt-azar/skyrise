class_name MoonSurfacePrints
## Marks pressed into the dust, many drawn at once. Each lies on the ground as it slopes there.

enum { BOOT, BARE, ROUND, ANGEL }


## One mark: which, where in the world, the way it points, how large, and whether it is the left foot.
static func mark(kind: int, at: Vector3, way: float, size: float, left := false) -> Dictionary:
	var up := MoonGround.normal(at, 0.35)
	var ahead := Vector3(sin(way), 0, cos(way))
	var right := ahead.cross(up).normalized()
	ahead = up.cross(right).normalized()
	at.y = MoonGround.height(at) + 0.014
	return {"kind": kind, "left": left, "at": Transform3D(Basis(right * size, up, -ahead * size), at)}


## Steps along a path of [x, z] in the world, left and right by turns. `aside` keeps two walkers apart.
static func walk(path: PackedVector2Array, kind: int, stride: float, size: float, aside := 0.0, luck := 1) -> Array[Dictionary]:
	var curve := Curve2D.new()
	for i: int in path.size():
		var before := path[maxi(i - 1, 0)]
		var after := path[mini(i + 1, path.size() - 1)]
		var pull := (after - before) / 5.5
		curve.add_point(path[i], -pull, pull)
	var dice := RandomNumberGenerator.new()
	dice.seed = luck
	var result: Array[Dictionary] = []
	var gone := 0.0
	var left := luck % 2 == 0
	var length := curve.get_baked_length()
	while gone < length:
		var here := curve.sample_baked(gone)
		var way := (curve.sample_baked(minf(gone + 0.4, length)) - curve.sample_baked(maxf(gone - 0.4, 0.0))).normalized()
		var side := Vector2(-way.y, way.x)
		# Apart on the way, together at both ends.
		var apart := aside * smoothstep(0.0, 6.0, minf(gone, length - gone)) + 0.5 * sin(gone * 0.09 + luck)  * smoothstep(0.0, 9.0, minf(gone, length - gone))
		here += side * (apart + (-0.12 if left else 0.12) * size / 0.36 + dice.randf_range(-0.02, 0.02))
		result.append(mark(kind, Vector3(here.x, 0, here.y), atan2(way.x, way.y) + dice.randf_range(-0.12, 0.12) + (0.1 if left else -0.1), size, left))
		left = not left
		gone += stride * dice.randf_range(0.88, 1.12)
	return result


## Shows marks beside a prop, in pieces so that far ones aren't drawn.
static func show_in(prop: Prop, marks: Array[Dictionary], reach := 55.0) -> Node3D:
	var holder := Node3D.new()
	prop.add_child(holder)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE
	var look := MoonSurfaceKit.look("print", {&"pressed": load(MoonSurfaceKit.OWN + "prints.png")})
	var groups: Dictionary[Vector2i, Array] = {}
	for one: Dictionary in marks:
		var at := (one.at as Transform3D).origin
		groups.get_or_add(Vector2i(floori(at.x / 16.0), floori(at.z / 16.0)), []).append(one)
	for key: Vector2i in groups:
		var middle := ((groups[key][0] as Dictionary).at as Transform3D).origin
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = sheet
		many.instance_count = groups[key].size()
		for i: int in groups[key].size():
			var one: Dictionary = groups[key][i]
			var at: Transform3D = one.at
			at.origin -= middle
			many.set_instance_transform(i, at)
			many.set_instance_custom_data(i, Color(float(one.kind) / 255.0, 1.0 if one.left else 0.0, 1.0 if one.kind == BARE else 0.0))
		var shown := MultiMeshInstance3D.new()
		shown.multimesh = many
		shown.material_override = look
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shown.visibility_range_end = reach
		holder.add_child(shown)
		shown.global_position = middle
		shown.global_rotation = Vector3.ZERO
		shown.layers = City.OUTDOORS
	return holder
