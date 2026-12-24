class_name CasinoShowLook
extends Object
## The Perihelion Room's wardrobe: what the gowns and headdresses look like, where each one
## is now, and beams of light. The dressing room, the stage and the player all use these.

const GOWNS: Array[Array] = [ # Name, color, cut
	["Coral Flare", "#e2543a", 0], ["Turquoise Nights", "#22b0a8", 1], ["Gold Rush", "#e8a92e", 0],
	["After Hours", "#7d2f96", 2], ["Cactus Flower", "#df3f7d", 1], ["Silver Dollar", "#b4c2d0", 2], ["Perihelion", "#fbe2ae", 2]]
const DINAH := 6 ## Her own gown, which isn't on the rail.
const HATS: Array[Array] = [ # Name, feathers, tips, count, length, width, spread, bend
	["Sunburst", "#d9502c", "#ffc65a", 19, 0.5, 0.1, 1.45, 0.1],
	["Peacock", "#12726c", "#3fc4a4", 17, 0.52, 0.12, 1.3, 0.12],
	["Flamingo", "#e8578a", "#ffc2cf", 15, 0.6, 0.17, 1.5, 0.3],
	["Comet's Tail", "#d8dde6", "#ffffff", 15, 0.62, 0.13, 1.0, 0.22],
	["Crown of Stars", "#d9a441", "#fff0c8", 11, 0.34, 0.1, 1.35, 0.06]]
const STARTS := [0, 1, 2]
const WORN := &"casino_show_hat"
const GOLD := "#d9a441 r0.35 m0.6"

static var _meshes: Dictionary[String, Mesh] = {}
static var _cloth: Dictionary[String, ShaderMaterial] = {}


# --- Where everything is. -1 is nothing.

## What the three forms wear, which is also what goes on stage.
static func forms(from: Node, what: String) -> Array:
	var book := Casino.book(from, "show")
	if not book.has(what):
		book[what] = STARTS.duplicate()
	return book[what]


static func on_form(from: Node, what: String, form: int) -> int:
	return int(forms(from, what)[form])


static func dress(from: Node, what: String, form: int, piece: int) -> void:
	forms(from, what)[form] = piece
	from.get_tree().call_group(&"casino_show_wardrobe", &"refresh")


static func is_out(from: Node, what: String, piece: int) -> bool:
	return forms(from, what).any(func(one: Variant) -> bool: return int(one) == piece)


## The headdress the player has on, or -1.
static func worn(from: Node) -> int:
	var player := from.get_tree().get_first_node_in_group(&"player") as Player
	return int(player.get_meta(WORN, -1)) if player != null else -1


static func wear(from: Node, which: int) -> void:
	var player := from.get_tree().get_first_node_in_group(&"player") as Player
	player.set_meta(WORN, which)
	Sounds.play(player, "casino_show_glitter", Vector3.ZERO, -16.0)
	from.get_tree().call_group(&"casino_show_wardrobe", &"refresh")


# --- Gowns

static func sequins(color: String, glow := 1.0) -> ShaderMaterial:
	var key := "%s %s" % [color, glow]
	if not _cloth.has(key):
		var made := ShaderMaterial.new()
		made.shader = load("res://game/props/casino/show_sequin.gdshader")
		made.set_shader_parameter(&"color", Color(color))
		made.set_shader_parameter(&"glow", glow)
		_cloth[key] = made
	return _cloth[key]


## An empty gown, its hem down and its shoulders at 1.42.
static func gown_mesh(which: int) -> Mesh:
	var key := "gown %d" % which
	if not _meshes.has(key):
		var skirt := PackedVector2Array()
		match int(GOWNS[which][2]):
			0:
				skirt = [Vector2(0.4, 0.62), Vector2(0.36, 0.64), Vector2(0.26, 0.82)]
			1:
				skirt = [Vector2(0.27, 0.16), Vector2(0.24, 0.3), Vector2(0.205, 0.7)]
			2:
				skirt = [Vector2(0.47, 0.06), Vector2(0.38, 0.12), Vector2(0.21, 0.42), Vector2(0.19, 0.66)]
		skirt.append_array(PackedVector2Array([Vector2(0.195, 0.93), Vector2(0.165, 1.04), Vector2(0.128, 1.13), Vector2(0.14, 1.22), Vector2(0.172, 1.32), Vector2(0.158, 1.4)]))
		var tool := SurfaceTool.new()
		tool.append_from(Shapes.loose(Shapes.lathe(skirt, null, 20, Vector2(1.0, 0.72))), 0, Transform3D.IDENTITY)
		tool.set_material(sequins(GOWNS[which][1]))
		_meshes[key] = tool.commit()
	return _meshes[key]


static func glove_mesh() -> Mesh:
	if not _meshes.has("glove"):
		var tool := SurfaceTool.new()
		tool.append_from(Shapes.loose(Shapes.tube(PackedVector3Array([Vector3(0, -0.1, 0), Vector3(0.02, -0.27, 0.02), Vector3(0, -0.52, 0.09)]), 0.03, null, 7)), 0, Transform3D.IDENTITY)
		tool.append_from(Shapes.loose(Shapes.sphere(Vector3(0.055, 0.1, 0.075), null, 8)), 0, Transform3D(Basis.IDENTITY, Vector3(0, -0.57, 0.1)))
		for i: int in 4:
			tool.append_from(Shapes.loose(Shapes.tube(PackedVector3Array([Vector3(0, -0.59, 0.08 + i * 0.016), Vector3(0.004, -0.665, 0.085 + i * 0.022)]), 0.008, null, 4)), 0, Transform3D.IDENTITY)
		tool.set_material(Blocks.material("#f3e9d6 r0.35"))
		_meshes["glove"] = tool.commit()
	return _meshes["glove"]


static func shoe_mesh() -> Mesh:
	if not _meshes.has("shoe"):
		var tool := SurfaceTool.new()
		tool.append_from(Shapes.loose(Shapes.prism(PackedVector2Array([Vector2(-0.12, 0), Vector2(-0.02, 0.0), Vector2(0.06, 0.05), Vector2(0.09, 0.05), Vector2(0.1, 0), Vector2(0.12, 0), Vector2(0.12, 0.1), Vector2(0.06, 0.085), Vector2(-0.03, 0.03), Vector2(-0.11, 0.022)]), 0.06, null)), 0, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO))
		tool.set_material(Blocks.material(GOLD))
		_meshes["shoe"] = tool.commit()
	return _meshes["shoe"]


## A gown that nobody is in, with gloves and shoes that keep up. Its children are Dress,
## Left and Right (arms), ShoeLeft, ShoeRight and Head, where a headdress goes.
static func dancer(parent: Node3D, at: Vector3) -> Node3D:
	var made := Node3D.new()
	made.position = at
	parent.add_child(made)
	_mesh(null, "Dress", made, Vector3.ZERO)
	_mesh(glove_mesh(), "Left", made, Vector3(-0.2, 1.38, 0))
	_mesh(glove_mesh(), "Right", made, Vector3(0.2, 1.38, 0)).scale.x = -1.0
	_mesh(shoe_mesh(), "ShoeLeft", made, Vector3(-0.1, 0, 0.02))
	_mesh(shoe_mesh(), "ShoeRight", made, Vector3(0.1, 0, 0.02))
	var wires := SurfaceTool.new()
	for x: float in [-0.13, 0.13]:
		wires.append_from(Shapes.loose(Shapes.tube(PackedVector3Array([Vector3(x, 1.39, 0), Vector3(x, 6.2, 0)]), 0.0025, null, 3)), 0, Transform3D.IDENTITY)
	wires.set_material(Blocks.material("#2a2a30 r0.5"))
	_mesh(wires.commit(), "Wires", made, Vector3.ZERO)
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 1.6, 0)
	made.add_child(head)
	return made


static func _mesh(mesh: Mesh, called: String, parent: Node3D, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = called
	node.mesh = mesh
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node


# --- Headdresses

## The origin is where the band rests on the head.
static func hat_mesh(which: int) -> Mesh:
	var key := "hat %d" % which
	if not _meshes.has(key):
		var about := HATS[which]
		var paint := ShaderMaterial.new()
		paint.shader = load("res://game/props/casino/show_feather.gdshader")
		paint.set_shader_parameter(&"color", Color(about[1]))
		paint.set_shader_parameter(&"tip", Color(about[2]))
		paint.set_shader_parameter(&"eye", 1.0 if which == 1 else 0.0)
		var mesh := _feathers(about, which == 3)
		mesh.surface_set_material(0, paint)
		var band := SurfaceTool.new()
		band.append_from(Shapes.loose(Shapes.lathe(PackedVector2Array([Vector2(0.092, -0.02), Vector2(0.099, 0.0), Vector2(0.092, 0.04)]), null, 18)), 0, Transform3D.IDENTITY)
		for i: int in 9:
			var turn := Basis(Vector3.UP, (i - 4) * 0.36)
			band.append_from(Shapes.loose(Shapes.prism(_star(0.034 if i != 4 else 0.055), 0.012, null)), 0, Transform3D(turn, turn * Vector3(0, 0.03 if i != 4 else 0.05, 0.1)))
		if which == 4: # Stars on rods, over the feathers.
			for i: int in 9:
				var lean := Basis(Vector3.BACK, (i - 4) * 0.3)
				var long := 0.44 - absi(i - 4) * 0.02
				band.append_from(Shapes.loose(Shapes.tube(PackedVector3Array([lean * Vector3(0, 0.05, 0.01), lean * Vector3(0, long, 0.01)]), 0.004, null, 4)), 0, Transform3D.IDENTITY)
				band.append_from(Shapes.loose(Shapes.prism(_star(0.075 if i % 2 == 0 else 0.055), 0.01, null)), 0, Transform3D(Basis.IDENTITY, lean * Vector3(0, long, 0.012)))
		band.set_material(Blocks.material("#e8b04a r0.25 m0.7 g0.12"))
		_meshes[key] = band.commit(mesh)
	return _meshes[key]


static func _star(radius: float) -> PackedVector2Array:
	var shape := PackedVector2Array()
	for i: int in 16:
		var reach := radius * ((1.0 if i % 4 == 0 else 0.6) if i % 2 == 0 else 0.22)
		shape.append(Vector2.from_angle(PI * i / 8.0 + PI / 2.0) * reach)
	return shape


## Two rows of feathers in a fan, each a strip that bends back toward its tip.
static func _feathers(about: Array, to_one_side: bool) -> ArrayMesh:
	const STEPS := 5
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var order := PackedInt32Array()
	var count := int(about[3])
	for row: int in 2:
		for i: int in count - row:
			var share := (i + 0.5 * row) / (count - 1.0) * 2.0 - 1.0
			var lean := share * float(about[6]) + (0.45 if to_one_side else 0.0)
			var long := float(about[4]) * (1.0 - 0.16 * absf(share)) * (1.0 if row == 0 else 0.68)
			if to_one_side:
				long *= 1.0 + 0.35 * share
			var up := Vector3(-sin(lean), cos(lean), 0.0)
			var across := Vector3(up.y, -up.x, 0.0)
			var from := Vector3(up.x * 0.075, 0.02 + up.y * 0.03, -0.045 + row * 0.03 + (i % 2) * 0.008)
			for s: int in STEPS + 1:
				var part := float(s) / STEPS
				var middle := from + up * long * part + Vector3(0, -0.1 * absf(share) * part * part, -float(about[7]) * part * part * (1.0 + 0.4 * row))
				var tilt := (Vector3(0, 0, 1) + up * float(about[7]) * 2.0 * part).normalized()
				for side: float in [-0.5, 0.5]:
					points.append(middle + across * side * float(about[5]) * (0.55 + 0.45 * part))
					normals.append((tilt + across * side * 0.7).normalized())
					uvs.append(Vector2(side + 0.5, part))
				if s > 0:
					var at := points.size() - 4
					order.append_array([at, at + 2, at + 1, at + 1, at + 2, at + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# --- Light in the air

## A cone from a lamp and the pool it makes. Point it with `aim_beam`.
static func beam(parent: Node3D, pool := true) -> Node3D:
	var made := Node3D.new()
	made.top_level = true
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/props/casino/show_beam.gdshader")
	var cone := CylinderMesh.new()
	cone.top_radius = 0.09
	cone.bottom_radius = 1.0
	cone.height = 1.0
	cone.radial_segments = 24
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	cone.material = paint
	var air := _mesh(cone, "Air", made, Vector3.ZERO)
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if pool:
		var flat := paint.duplicate() as ShaderMaterial
		flat.set_shader_parameter(&"pool", true)
		var disc := PlaneMesh.new()
		disc.size = Vector2.ONE * 2.0
		disc.material = flat
		_mesh(disc, "Pool", made, Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.visible = false
	parent.add_child(made)
	return made


static func aim_beam(made: Node3D, from: Vector3, to: Vector3, radius: float) -> void:
	var way := from - to
	var up := way.normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	(made.get_node(^"Air") as Node3D).global_transform = Transform3D(Basis(side * radius, way, side.cross(up) * radius), (from + to) / 2.0)
	var pool := made.get_node_or_null(^"Pool") as Node3D
	if pool != null:
		pool.global_transform = Transform3D(Basis.from_scale(Vector3(radius, 1, radius)), to + Vector3.UP * 0.012)


static func light_beam(made: Node3D, color: Color, power: float) -> void:
	made.visible = power > 0.01
	for node: Node in made.get_children():
		var paint := (node as MeshInstance3D).mesh.surface_get_material(0) as ShaderMaterial
		paint.set_shader_parameter(&"color", color)
		paint.set_shader_parameter(&"power", power)
