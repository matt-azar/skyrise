class_name RomeHeavensKit
## Helpers for the machines in the Heavens.


## Turns all the still meshes straight under a node into one, so a drum of thirty slats
## draws as one thing.
static func merge(root: Node3D) -> MeshInstance3D:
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
		var arrays := part.mesh.surface_get_arrays(0)
		for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			arrays[extra] = null
		if arrays[Mesh.ARRAY_INDEX] == null:
			arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		tools[material].append_from(Shapes.loose(plain), 0, part.transform)
		root.remove_child(part)
		part.free()
	var merged := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(merged)
	var made := MeshInstance3D.new()
	made.mesh = merged
	made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(made)
	return made


## A straight bar between two points.
static func bar(prop: Prop, from: Vector3, to: Vector3, thick: Vector2, material: String, parent: Node3D) -> MeshInstance3D:
	var made := prop.box(Vector3(thick.x, thick.y, from.distance_to(to)), (from + to) / 2.0, material, parent)
	var along := (to - from).normalized()
	made.basis = Basis.looking_at(along, Vector3.UP if absf(along.y) < 0.98 else Vector3.FORWARD)
	return made


## A wheel with pegs to turn it by, facing +Z.
static func wheel(prop: Prop, radius: float, at: Vector3, parent: Node3D, pegs := 8) -> Node3D:
	var made := prop.pivot(at, parent)
	var rim: Array[Vector3] = []
	for i: int in 25:
		rim.append(Vector3(cos(TAU * i / 24.0), sin(TAU * i / 24.0), 0) * radius)
	prop.tube(rim, 0.026, "rome_timber_moving", made)
	for i: int in pegs:
		var way := Vector3(cos(TAU * i / pegs), sin(TAU * i / pegs), 0)
		if i < pegs / 2:
			bar(prop, -way * radius, way * radius, Vector2(0.035, 0.03), "rome_timber_moving", made)
		var peg := prop.cylinder(0.014, 0.15, way * radius + Vector3(0, 0, 0.05), "#8a5a34 r0.5", made)
		peg.rotation.x = PI / 2.0
	var hub := prop.cylinder(0.06, 0.09, Vector3.ZERO, "#34322f r0.6 m0.6", made)
	hub.rotation.x = PI / 2.0
	merge(made)
	return made


## The outline of a painted cloud: round billows above and a flatter belly.
static func billows(wide: float, tall: float, lumps: int, seed_from: int) -> PackedVector2Array:
	var dice := RandomNumberGenerator.new()
	dice.seed = 90 + seed_from
	var balls: Array[Vector3] = [] # Middle, its height and its radius.
	for i: int in lumps:
		var u := (i + 0.5) / lumps
		var big := 0.45 + 0.8 * sin(PI * u)
		balls.append(Vector3((u - 0.5) * wide * 0.62, tall * 0.42 * sin(PI * u) * dice.randf_range(0.6, 1.1), wide / lumps * 0.7 * big * dice.randf_range(0.85, 1.15)))
	var outline := PackedVector2Array()
	const STEPS := 44
	for i: int in STEPS + 1:
		var x := (float(i) / STEPS - 0.5) * wide
		var top := -tall * 0.2
		for one: Vector3 in balls:
			top = maxf(top, one.y + sqrt(maxf(one.z * one.z - (x - one.x) * (x - one.x), 0.0)) - one.z * 0.25)
		outline.append(Vector2(x, lerpf(-tall * 0.2, top, smoothstep(0.0, 0.12, 0.5 - absf(x / wide)))))
	for i: int in range(1, 22):
		var u := 1.0 - i / 22.0
		outline.append(Vector2((u - 0.5) * wide * 0.98, -tall * (0.22 + 0.2 * sin(PI * u) * (0.75 + 0.25 * absf(sin(PI * u * lumps + seed_from))))))
	return outline


## True while the player is up here, so nothing need move for anybody else.
static func is_near(node: Node3D, reach := 30.0) -> bool:
	var player := node.get_tree().get_first_node_in_group(&"player") as Node3D
	return player != null and absf(player.global_position.y - node.global_position.y) < 3.9 and player.global_position.distance_to(node.global_position) < reach
