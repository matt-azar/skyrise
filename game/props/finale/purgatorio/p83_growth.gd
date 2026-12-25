class_name P83Growth
extends Prop
## What moves in the wind of level 83, and the water: grass and flowers, pines, leaves in the air, the pennons of
## the last stretch and the waterfall under the bridge. Their places are from tools/finale/p83_growth.py.

const DATA := "res://data/finale/p83_growth.json"
const GRASS := preload("res://game/props/finale/purgatorio/p83_grass.gdshader")
const NEEDLES := preload("res://game/props/finale/purgatorio/p83_needles.gdshader")
const DRIFT := preload("res://game/props/finale/purgatorio/p83_drift.gdshader")
const PENNON := preload("res://game/props/finale/purgatorio/p83_pennon.gdshader")
const FALL := preload("res://game/props/finale/purgatorio/p83_fall.gdshader")
const BARK := preload("res://game/finale/finale_rock.gdshader")
const CLOUDS := preload("res://art/textures/purgatorio_air/clouds.png")
const LEAVES := 240
const SECTOR := 10.0 ## Degrees. Grass is drawn in pieces of the ring.
const LEAN_FROM := 10.0 ## Meters.
const HIDDEN_FROM := 59.0 ## Meters. The mountain stands between the player and any pine that is farther.
const BLOOMS: Array[Color] = [Color("#ffffff"), Color("#9a6fae"), Color("#f4f0e2"), Color("#6f8fd0")]


func _ready() -> void:
	var data := Building.read_json(DATA)
	_plant(data.grass)
	await FloorManager.breathe(self)
	_raise_pines(data)
	_let_leaves_fly()
	_raise_pennons()
	_let_water_fall()


func _plant(grass: Array) -> void:
	var parts: Dictionary[int, Array] = {}
	for tuft: Array in grass:
		var angle := P83Plan.angle_of(Vector3(tuft[0], 0, tuft[2]))
		var id := int(tuft[4]) * 100 + int(angle / SECTOR)
		if not parts.has(id):
			parts[id] = []
		parts[id].append(tuft)
	var meshes: Array[Mesh] = [_tuft(false, 0), _tuft(true, 1), _tuft(true, 2), _tuft(true, 3)]
	var plain := _plain_tuft()
	var materials: Array[ShaderMaterial] = []
	for kind: int in 4:
		var paint := ShaderMaterial.new()
		paint.shader = GRASS
		paint.set_shader_parameter(&"bloom", BLOOMS[kind])
		if kind == 1:
			paint.set_shader_parameter(&"tip", Color("#6d7a45"))
		materials.append(paint)
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	for id: int in parts:
		var kind := id / 100
		var tufts: Array = parts[id]
		var middle := Vector3.ZERO
		for tuft: Array in tufts:
			middle += Vector3(tuft[0], tuft[1], tuft[2]) / tufts.size()
		var many := _many(meshes[kind], tufts.size())
		for i: int in tufts.size():
			var tuft: Array = tufts[i]
			var body := Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * float(tuft[3]))
			many.set_instance_transform(i, Transform3D(body, Vector3(tuft[0], tuft[1] - 0.02, tuft[2]) - middle))
			many.set_instance_custom_data(i, Color(tuft[5], tuft[6], tuft[7], dice.randf()))
		var node := _show(many, materials[kind], middle)
		node.visibility_range_end = LEAN_FROM
		var lean := _many(plain, tufts.size())
		for i: int in tufts.size():
			lean.set_instance_transform(i, many.get_instance_transform(i))
			lean.set_instance_custom_data(i, many.get_instance_custom_data(i))
		var far := _show(lean, materials[kind], middle)
		far.visibility_range_begin = LEAN_FROM
		far.visibility_range_end = 50.0


## Three broad blades, for grass that is some way off.
func _plain_tuft() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 3:
		var a := TAU * i / 3.0 + 0.4
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x) * 0.03
		for corner: Array in [[-side, 0.0], [side, 0.0], [out * 0.08 + Vector3.UP * 0.19, 1.0]]:
			tool.set_color(Color.WHITE)
			tool.set_uv(Vector2(0, corner[1]))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(corner[0])
	return tool.commit()


## Nine blades, or five and a few flowers on stalks.
func _tuft(flowers: bool, seed_: int) -> Mesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 10 + seed_
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blades := 6 if flowers else 9
	for i: int in blades:
		var a := TAU * i / blades + dice.randf()
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x) * 0.011
		var tall := dice.randf_range(0.12, 0.27) * (0.6 if flowers else 1.0)
		var root := out * dice.randf() * 0.05
		var knee := root + out * tall * 0.18 + Vector3.UP * tall * 0.6
		var tip := root + out * tall * dice.randf_range(0.4, 0.75) + Vector3.UP * tall
		for corner: Array in [[root - side, 0.0], [root + side, 0.0], [knee + side * 0.7, 0.6], [root - side, 0.0], [knee + side * 0.7, 0.6], [knee - side * 0.7, 0.6], [knee - side * 0.7, 0.6], [knee + side * 0.7, 0.6], [tip, 1.0]]:
			tool.set_color(Color.WHITE)
			tool.set_uv(Vector2(0, corner[1]))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(corner[0])
	if flowers:
		for i: int in 5:
			var foot := Vector3(dice.randf_range(-0.09, 0.09), 0, dice.randf_range(-0.09, 0.09))
			var head := foot * 1.5 + Vector3.UP * dice.randf_range(0.10, 0.22)
			var petals := 5
			for k: int in petals:
				var a := TAU * k / petals
				var b := a + TAU / petals * 0.8
				for corner: Vector3 in [head, head + Vector3(cos(a), 0.35, sin(a)) * 0.017, head + Vector3(cos(b), 0.35, sin(b)) * 0.017] as Array[Vector3]:
					tool.set_color(Color.BLACK)
					tool.set_uv(Vector2(0, 0.8))
					tool.set_normal(Vector3.UP)
					tool.add_vertex(corner)
			for corner: Vector3 in [foot, foot + Vector3(0.004, 0, 0), head] as Array[Vector3]:
				tool.set_color(Color.WHITE)
				tool.set_uv(Vector2(0, 0.8 if corner == head else 0.0))
				tool.set_normal(Vector3.UP)
				tool.add_vertex(corner)
	return tool.commit()


func _raise_pines(data: Dictionary) -> void:
	var bark := ShaderMaterial.new()
	bark.shader = BARK
	bark.set_shader_parameter(&"rock_color", load("res://art/textures/greenhouse_bark/color.jpg"))
	bark.set_shader_parameter(&"rock_normal", load("res://art/textures/greenhouse_bark/normal.jpg"))
	bark.set_shader_parameter(&"second_color", load("res://art/textures/greenhouse_bark/color.jpg"))
	bark.set_shader_parameter(&"meters", 0.8)
	bark.set_shader_parameter(&"bright", 0.95)
	bark.set_shader_parameter(&"tint", Color("#d8a98a"))
	var green := ShaderMaterial.new()
	green.shader = NEEDLES
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var star := _star()
	for entry: Array in data.pines:
		var tree := pivot(P83Plan.place(entry[1], entry[2]))
		tree.basis = Basis(Vector3.UP, deg_to_rad(float(entry[1]) + 180.0 + float(entry[3]))).scaled(Vector3.ONE * float(entry[4]))
		var wood := (load("res://art/models/finale_rock/%s.glb" % entry[0]) as PackedScene).instantiate()
		for piece: Node in wood.find_children("part_*", "MeshInstance3D", true, false):
			part((piece as MeshInstance3D).mesh, Vector3.ZERO, tree).material_override = bark
		wood.free()
		var tufts: Array = data.needles[entry[0]]
		var many := _many(star, tufts.size())
		for i: int in tufts.size():
			var tuft: Array = tufts[i]
			var turned := Basis.from_euler(Vector3(dice.randf_range(-0.5, 0.5), dice.randf() * TAU, dice.randf_range(-0.5, 0.5))).scaled(Vector3.ONE * float(tuft[3]))
			many.set_instance_transform(i, Transform3D(turned, Vector3(tuft[0], tuft[1], tuft[2])))
			many.set_instance_custom_data(i, Color(tuft[4], 1, 1, dice.randf()))
		var crown := _show(many, green, Vector3.ZERO)
		crown.reparent(tree, false)
		crown.visibility_range_end = 17.0
		var few := _many(star, tufts.size() / 3) # Some way off, a third of them, larger.
		for i: int in few.instance_count:
			var turned := many.get_instance_transform(i * 3)
			few.set_instance_transform(i, Transform3D(turned.basis.scaled(Vector3.ONE * 1.65), turned.origin))
			few.set_instance_custom_data(i, many.get_instance_custom_data(i * 3))
		var thin := _show(few, green, Vector3.ZERO)
		thin.reparent(tree, false)
		thin.visibility_range_begin = 17.0
		thin.visibility_range_end = HIDDEN_FROM
		var trunk := CollisionShape3D.new()
		var post := CylinderShape3D.new()
		post.radius = 0.24
		post.height = 3.0
		trunk.shape = post
		trunk.position = tree.position + Vector3.UP * 1.5
		add_child(trunk)


## Needles that stand out to all sides and a little up.
func _star() -> Mesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 16:
		var a := i * 2.4
		var way := Vector3(cos(a), dice.randf_range(0.25, 1.8), sin(a)).normalized() * dice.randf_range(0.09, 0.15)
		var side := way.cross(Vector3(0.3, 1, 0.2)).normalized() * 0.006
		for corner: Array in [[-side, 0.0], [side, 0.0], [way, 1.0]]:
			tool.set_uv(Vector2(0, corner[1]))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(corner[0])
	return tool.commit()


func _let_leaves_fly() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline: Array[Vector3] = [Vector3(0, 0, -0.034), Vector3(0.012, 0.004, -0.004), Vector3(0, 0, 0.036), Vector3(-0.012, 0.004, -0.004)]
	for i: int in [0, 1, 2, 0, 2, 3]:
		tool.set_normal(Vector3.UP)
		tool.add_vertex(outline[i])
	var many := _many(tool.commit(), LEAVES)
	var dice := RandomNumberGenerator.new()
	dice.seed = 12
	for i: int in LEAVES:
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
	many.custom_aabb = AABB(Vector3(-60, -10, -60), Vector3(120, 30, 120))
	var air := ShaderMaterial.new()
	air.shader = DRIFT
	_show(many, air, Vector3.ZERO)


func _raise_pennons() -> void:
	var bronze := FinaleFigures.stone(Color("#8a6a3c"), 0.4, 0.8, 0.0)
	bronze.set_shader_parameter(&"shine", 0.5)
	var cloth := PlaneMesh.new()
	cloth.orientation = PlaneMesh.FACE_X
	cloth.size = Vector2.ONE
	cloth.subdivide_width = 36
	cloth.subdivide_depth = 6
	var pole := CylinderMesh.new()
	pole.top_radius = 0.022
	pole.bottom_radius = 0.034
	pole.height = 4.4
	pole.radial_segments = 10
	var knob := SphereMesh.new()
	knob.radius = 0.065
	knob.height = 0.15
	for i: int in 14: # Nine toward the finish, and five after the start with a full disc: the sun.
		var angle := 247.0 + i * 5.4 if i < 9 else 326.0 + (i - 9) * 7.0
		var at := P83Plan.place(angle, P83Plan.at("outer", angle) - 0.20)
		part(pole, at + Vector3.UP * 2.2).material_override = bronze
		part(knob, at + Vector3.UP * 4.45).material_override = bronze
		var flag := part(cloth, at + Vector3.UP * 3.88)
		flag.basis = Basis(Vector3.UP, deg_to_rad(angle) + PI)
		var paint := ShaderMaterial.new()
		paint.shader = PENNON
		paint.set_shader_parameter(&"phase", minf((i + 1) / 9.0, 1.0))
		flag.material_override = paint
		flag.custom_aabb = AABB(Vector3(-1, -1.5, -0.5), Vector3(2, 3, 4))
		flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _let_water_fall() -> void:
	var angle := 22.5
	var a := deg_to_rad(angle)
	var out := Vector3(cos(a), 0, -sin(a))
	var side := Vector3(-sin(a), 0, -cos(a))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 40
	for i: int in rows + 1:
		var down := 26.0 * i / rows
		var far := 30.0 + 1.75 * sqrt(clampf(down / 26.0, 0.0, 1.0)) + 0.25 * smoothstep(0.0, 1.0, down)
		for j: int in 7:
			var x := j / 6.0
			tool.set_normal(out)
			tool.set_uv(Vector2(x, down))
			tool.add_vertex(out * (far + 0.12 * sin(x * PI)) + side * (x - 0.5) * lerpf(2.0, 2.9, down / 26.0) + Vector3.UP * (13.0 - down))
	for i: int in rows:
		for j: int in 6:
			for k: int in [0, 1, 7, 7, 1, 8]:
				tool.add_index(i * 7 + j + k)
	var water := ShaderMaterial.new()
	water.shader = FALL
	water.set_shader_parameter(&"clouds", CLOUDS)
	var fall := part(tool.commit(), Vector3.ZERO)
	fall.material_override = water
	fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spray := water.duplicate() as ShaderMaterial
	spray.set_shader_parameter(&"mist", true)
	spray.render_priority = 1
	var quad := QuadMesh.new()
	quad.size = Vector2(6.5, 5.0)
	for i: int in 3:
		var puff := part(quad, out * (31.6 + i * 0.5) + Vector3.UP * (-0.6 + i * 1.3) + side * (i - 1) * 0.6)
		puff.basis = Basis(Vector3.UP, a + PI / 2.0)
		puff.material_override = spray
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	loop("loop_finale_p83_water", out * 32.0 + Vector3.UP, -6.0, 30.0).play()


func _many(mesh: Mesh, count: int) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = count
	return many


func _show(many: MultiMesh, material: Material, at: Vector3) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(node)
	return node
