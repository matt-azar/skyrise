class_name RomeStreet
## What the shops of the street have in common: food to carry, and moving things about.


## Something to eat or drink a little at a time. `show` gets how much is left, from 1 to 0.
static func food(id: StringName, title: String, verb: String, bites: int, size: Vector3, show: Callable, lines: Array, noise := "bite") -> Held:
	var item := Held.new(id, title, size)
	item.verb = verb
	item.data = {"left": bites, "of": bites, "lines": lines, "verb": verb, "noise": noise}
	item.on_use = func(player: Player) -> void: _bite(item, player, show)
	return item


## Fills it up again, such as a bowl under the ladle.
static func fill(item: Held, title: String, lines: Array, show: Callable) -> void:
	item.data.left = item.data.of
	item.data.lines = lines
	item.data["tasted"] = false
	item.title = title
	item.verb = item.data.verb
	show.call(1.0)


static func _bite(item: Held, player: Player, show: Callable) -> void:
	var left := int(item.data.left) - 1
	if left < 0:
		return
	item.data.left = left
	Sounds.play(player.camera, item.data.noise, Vector3(0, -0.1, -0.3), -13.0, randf_range(0.92, 1.08))
	var lines: Array = item.data.lines
	if not bool(item.data.get("tasted", false)) and not lines.is_empty():
		Captions.say(item, lines[0] if player.seat == null or lines.size() < 2 else lines[1])
	item.data["tasted"] = true
	if left == 0:
		item.verb = ""
	show.call(float(left) / float(item.data.of))
	if is_instance_valid(item) and Hands.of(player).item == item:
		Hands.of(player).describe()


## A soft puff of steam or smoke that goes on by itself.
static func steam(parent: Node3D, at: Vector3, wide := 0.06, amount := 8, tint := Color(1, 1, 1, 0.14)) -> GPUParticles3D:
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE * wide
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.vertex_color_use_as_albedo = true
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, tint)
	soft.gradient.set_color(1, Color(tint, 0.0))
	paint.albedo_texture = soft
	puff.material = paint
	var way := ParticleProcessMaterial.new()
	way.direction = Vector3.UP
	way.spread = 14.0
	way.initial_velocity_min = wide * 0.6
	way.initial_velocity_max = wide * 1.3
	way.gravity = Vector3(0, wide * 0.3, 0)
	way.scale_min = 0.8
	way.scale_max = 1.8
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	way.emission_sphere_radius = wide * 0.4
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	fade.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	way.color_ramp = fade
	var made := GPUParticles3D.new()
	made.amount = amount
	made.lifetime = 2.4
	made.process_material = way
	made.draw_pass_1 = puff
	made.position = at
	made.visibility_range_end = 10.0
	parent.add_child(made)
	return made


## Letters painted on something, lit like the thing they are on.
static func paint(label: Label3D) -> Label3D:
	label.shaded = true
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.alpha_scissor_threshold = 0.4
	return label


## A piece of cloth hung along a path, `wide` across, falling into folds toward its end.
static func cloth(path: Array[Vector3], across: Vector3, wide: float, material: Material, ripple := 0.03, folds := 3.0, seed_ := 0.0) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 24
	for i: int in path.size():
		var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var out := across.cross(along).normalized()
		var part := float(i) / (path.size() - 1)
		for j: int in steps + 1:
			var u := float(j) / steps
			var fold := sin((u * folds + seed_) * TAU + sin(part * 3.0 + seed_) * 0.6) * ripple * (0.25 + 0.75 * part)
			tool.set_uv(Vector2(u * wide, part * wide))
			tool.add_vertex(path[i] + across * (u - 0.5) * wide * (1.0 - 0.06 * part) + out * fold)
	for i: int in path.size() - 1:
		for j: int in steps:
			var a := i * (steps + 1) + j
			for corner: int in [a, a + 1, a + steps + 1, a + 1, a + steps + 2, a + steps + 1]:
				tool.add_index(corner)
	tool.generate_normals()
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = both_sides(material)
	return node


static func both_sides(material: Material) -> Material:
	var paint := material.duplicate() as StandardMaterial3D
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint


## Points along a hanging edge, from `from` straight down to `to`.
static func line(from: Vector3, to: Vector3, count := 9) -> Array[Vector3]:
	var made: Array[Vector3] = []
	for i: int in count:
		made.append(from.lerp(to, float(i) / (count - 1)))
	return made
