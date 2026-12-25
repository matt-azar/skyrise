class_name Kitchen
## What is in the kitchen: food, cups, odds and ends, and how each looks.
##
## `make(id)` gives something to hold: "food:curry", "mug:amber", "glass",
## "paper_cup", "odd:spoon" or "napkin". The food is in data/kitchen.json.

const PATH := "res://data/kitchen.json"
const HOT_SECONDS := 90.0
const FOOD := "res://art/models/kitchen_food/kitchen_food.gltf"

static var _data: Dictionary = {}
static var _meshes: Dictionary[String, Mesh] = {}
static var _paints: Dictionary[String, Material] = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(PATH)
	return _data


static func make(id: String) -> Held:
	var kind := id.get_slice(":", 0)
	match kind:
		"food":
			return KitchenFood.new(id.get_slice(":", 1))
		"mug", "glass", "paper_cup":
			return KitchenCup.new(id)
		"odd":
			return KitchenOdd.new(id.get_slice(":", 1))
		"napkin":
			return KitchenNapkin.new()
	push_error("Nothing in the kitchen is called " + id)
	return null


## Something held, as plain data for a save, and back again.
static func pack(held: Held) -> Dictionary:
	if held is KitchenFood or held is KitchenCup:
		return {"id": String(held.id), "data": held.data.duplicate(true)}
	return {}


static func unpack(state: Dictionary) -> Held:
	if not state.has("id"):
		return null
	var held := make(state.id)
	if held != null:
		held.data.merge(state.get("data", {}) as Dictionary, true)
		held.call(&"show_state")
	return held


## The player, for things that happen without being used.
static func player_near(from: Node) -> Player:
	return from.get_tree().get_first_node_in_group(&"player") as Player


# Hot things

## Makes something steam for a while.
static func warm(held: Held, height: float) -> void:
	cool(held)
	var steam := CPUParticles3D.new()
	steam.name = "Steam"
	steam.amount = 7
	steam.lifetime = 1.8
	steam.position.y = height
	steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	steam.emission_sphere_radius = 0.018
	steam.direction = Vector3.UP
	steam.spread = 12.0
	steam.gravity = Vector3.ZERO
	steam.initial_velocity_min = 0.04
	steam.initial_velocity_max = 0.08
	steam.scale_amount_min = 0.7
	steam.scale_amount_max = 1.3
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.0))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	fade.add_point(0.3, Color(1, 1, 1, 0.16))
	steam.color_ramp = fade
	steam.mesh = _mesh_once("steam", func() -> Mesh:
		var quad := QuadMesh.new()
		quad.size = Vector2(0.05, 0.05)
		var soft := GradientTexture2D.new()
		soft.fill = GradientTexture2D.FILL_RADIAL
		soft.fill_from = Vector2(0.5, 0.5)
		soft.fill_to = Vector2(0.5, 0.0)
		soft.width = 32
		soft.height = 32
		soft.gradient = Gradient.new()
		soft.gradient.set_color(0, Color.WHITE)
		soft.gradient.set_color(1, Color(1, 1, 1, 0))
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		paint.vertex_color_use_as_albedo = true
		paint.albedo_texture = soft
		quad.material = paint
		return quad)
	held.add_child(steam)
	var timer := Timer.new()
	timer.name = "Cooling"
	timer.wait_time = HOT_SECONDS
	timer.one_shot = true
	timer.autostart = true
	held.add_child(timer)
	timer.timeout.connect(func() -> void: held.call(&"go_cold"))


static func cool(held: Held) -> void:
	for id: String in ["Steam", "Cooling"]:
		var old := held.get_node_or_null(NodePath(id))
		if old != null:
			held.remove_child(old)
			old.queue_free()


# Shapes

static func _mesh_once(key: String, build: Callable) -> Mesh:
	if not _meshes.has(key):
		_meshes[key] = build.call()
	return _meshes[key]


## Builds something from parts once, then draws every copy of it as one mesh.
static func model(key: String, build: Callable) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = _mesh_once(key, func() -> Mesh:
		var root := Node3D.new()
		build.call(root)
		var mesh := fuse(root)
		root.free()
		return mesh)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node


## A part of the food models, stretched. `paints` colors its surfaces by name,
## such as {"c0": "#e08c1c r0.3"}, and keeps the soft shadow in its creases.
static func shaped(root: Node3D, part: String, stretch := Vector3.ONE, paints: Dictionary = {}) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = _mesh_once("shape " + part, func() -> Mesh:
		var file := (load(FOOD) as PackedScene).instantiate()
		for found: Node in file.find_children("*", "MeshInstance3D", true, false):
			_meshes["shape " + String(found.name)] = (found as MeshInstance3D).mesh
		file.free()
		return _meshes["shape " + part])
	for i: int in node.mesh.get_surface_count():
		var surface := node.mesh.surface_get_material(i).resource_name
		if paints.has(surface):
			node.set_surface_override_material(i, _shadowed(paints[surface]))
	node.scale = stretch
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(node)
	return node


static func _shadowed(paint: String) -> Material:
	if not _paints.has(paint):
		var made := Blocks.material(paint).duplicate() as StandardMaterial3D
		made.vertex_color_use_as_albedo = true
		_paints[paint] = made
	return _paints[paint]


## All the meshes under a node as one, with a surface for each material.
static func fuse(root: Node3D) -> ArrayMesh:
	var points: Dictionary[Material, PackedVector3Array] = {}
	var normals: Dictionary[Material, PackedVector3Array] = {}
	for found: Node in root.find_children("*", "MeshInstance3D", true, false):
		var part := found as MeshInstance3D
		var at := part.transform
		var parent := part.get_parent() as Node3D
		while parent != root:
			at = parent.transform * at
			parent = parent.get_parent() as Node3D
		var turn := at.basis.inverse().transposed()
		for surface: int in part.mesh.get_surface_count():
			var arrays := Shapes.arrays_of(part.mesh, surface)
			var material := part.material_override if part.material_override != null else part.mesh.surface_get_material(surface)
			if not points.has(material):
				points[material] = PackedVector3Array()
				normals[material] = PackedVector3Array()
			var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var ways: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var order := PackedInt32Array()
			if arrays[Mesh.ARRAY_INDEX] != null:
				order = arrays[Mesh.ARRAY_INDEX]
			if order.is_empty():
				order = PackedInt32Array(range(corners.size()))
			for i: int in order:
				points[material].append(at * corners[i])
				normals[material].append((turn * ways[i]).normalized())
	var mesh := ArrayMesh.new()
	for material: Material in points:
		if points[material].is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points[material]
		arrays[Mesh.ARRAY_NORMAL] = normals[material]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	return mesh


static func put(root: Node3D, mesh: Mesh, at: Vector3, turn := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.rotation = turn
	root.add_child(node)
	return node


static func box(root: Node3D, size: Vector3, at: Vector3, paint: String, turn := Vector3.ZERO) -> MeshInstance3D:
	return put(root, Blocks.box_mesh(size, paint), at, turn)


static func soft_box(root: Node3D, size: Vector3, radius: float, at: Vector3, paint: String) -> MeshInstance3D:
	return put(root, Blocks.rounded_mesh(size, radius, paint), at)


static func disc(root: Node3D, radius: float, height: float, at: Vector3, paint: String, turn := Vector3.ZERO) -> MeshInstance3D:
	return put(root, Blocks.cylinder_mesh(Vector3(radius * 2, height, radius * 2), paint), at, turn)


static func turned(root: Node3D, outline: Array[Vector2], paint: String, at := Vector3.ZERO, sides := 24) -> MeshInstance3D:
	return put(root, Shapes.lathe(PackedVector2Array(outline), Blocks.material(paint), sides), at)


static func pipe(root: Node3D, path: Array[Vector3], radius: float, paint: String, sides := 8) -> MeshInstance3D:
	return put(root, Shapes.tube(PackedVector3Array(path), radius, Blocks.material(paint), sides), Vector3.ZERO)


static func ball(root: Node3D, size: Vector3, at: Vector3, paint: String, sides := 14) -> MeshInstance3D:
	return put(root, Shapes.sphere(size, Blocks.material(paint), sides), at)


## Printed words made of real shapes, so they can be part of a fused mesh.
static func print_on(root: Node3D, text: String, height: float, at: Vector3, paint: String, font := "bold", width := 0.0) -> MeshInstance3D:
	var mesh := TextMesh.new()
	mesh.text = text
	mesh.font = Lettering.font(font)
	mesh.font_size = 32
	mesh.pixel_size = height / 32.0
	mesh.depth = 0.0
	mesh.curve_step = 4.0
	if width > 0.0:
		mesh.width = width * 32.0 / height
		var wide := mesh.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x * mesh.pixel_size
		if wide > width: # Shrink long words to fit instead of wrapping.
			mesh.pixel_size *= width / wide
		mesh.width = 0.0
	mesh.material = Blocks.material(paint)
	return put(root, mesh, at)
