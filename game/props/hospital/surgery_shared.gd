class_name HospitalSurgery
## What the things in the operating room share: paint, what they remember, and a
## way to join many small shapes into one mesh.

const WOOD := "#a9672e r0.24"
const WOOD_DARK := "#6e3c18 r0.28"
const BRASS := "#c79a48 r0.28 m0.75"
const STEEL := "#c6cacb r0.24 m0.7"
const STEEL_DARK := "#8b9092 r0.35 m0.7"
const ENAMEL := "#ece9de r0.22"
const COBALT := "#17307f r0.22"
const COBALT_CLOTH := "#1d3a94 r0.95"
const LINEN := "#e9e5d8 r0.95"
const LEATHER := "#4c1712 r0.5"
const RUBBER := "#1c1a19 r0.8"
const CANVAS := "#cdb88c r0.95"
const VELVET := "#3a0f14 r0.98"
const PAPER := "#ece4cc r0.9"
const INK := Color("2a2622")
const HANDWRITING := Color("25356b")
const VOICE := "hospital_surgery/"


## Something kept in the hospital's memory, by a name in this room.
static func recall(node: Node, key: String, fallback: Variant) -> Variant:
	var hospital := Hospital.of(node)
	return hospital.memory.get("surgery_" + key, fallback) if hospital != null else fallback


static func keep(node: Node, key: String, value: Variant) -> void:
	var hospital := Hospital.of(node)
	if hospital != null:
		hospital.memory["surgery_" + key] = value


## Another thing in this room, such as "Pemberton", or null.
static func other(node: Node, id: String) -> Prop:
	var root := node.get_parent()
	return root.get_node_or_null("Surgery" + id) as Prop if root != null else null


## How far the player is, or a very long way.
static func distance(node: Node3D) -> float:
	var player := node.get_tree().get_first_node_in_group(&"player") as Node3D
	return player.global_position.distance_to(node.global_position) if player != null else INF


## True if the player might see this point. It ignores what stands between.
static func is_seen(node: Node3D, point: Vector3) -> bool:
	var camera := node.get_viewport().get_camera_3d()
	return camera != null and camera.is_position_in_frustum(point) and camera.global_position.distance_to(point) < 14.0


## Joins every mesh under `root` into one, with a surface for each material, and
## frees the parts. Use it for things of many small shapes that never move apart.
static func weld(root: Node3D) -> MeshInstance3D:
	var points: Dictionary[Material, PackedVector3Array] = {}
	var normals: Dictionary[Material, PackedVector3Array] = {}
	var parts: Array[MeshInstance3D] = []
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		parts.append(node as MeshInstance3D)
	for piece: MeshInstance3D in parts:
		var place := piece.transform
		var above := piece.get_parent()
		while above != root:
			place = (above as Node3D).transform * place
			above = above.get_parent()
		var turn := place.basis.inverse().transposed()
		for layer: int in piece.mesh.get_surface_count():
			var arrays := Shapes.arrays_of(piece.mesh, layer)
			var paint := piece.mesh.surface_get_material(layer)
			if not points.has(paint):
				points[paint] = PackedVector3Array()
				normals[paint] = PackedVector3Array()
			var from: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var way: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(from.size()))
			for i: int in order:
				points[paint].append(place * from[i])
				normals[paint].append((turn * way[i]).normalized())
	for piece: MeshInstance3D in parts:
		piece.get_parent().remove_child(piece)
		piece.free()
	var mesh := ArrayMesh.new()
	for paint: Material in points:
		var surface := []
		surface.resize(Mesh.ARRAY_MAX)
		surface[Mesh.ARRAY_VERTEX] = points[paint]
		surface[Mesh.ARRAY_NORMAL] = normals[paint]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
		mesh.surface_set_material(mesh.get_surface_count() - 1, paint)
	var whole := MeshInstance3D.new()
	whole.name = "Whole"
	whole.mesh = mesh
	whole.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(whole)
	return whole


## A mesh in a place, for parts that a `Prop` doesn't make.
static func add(parent: Node3D, mesh: Mesh, at := Vector3.ZERO, turned := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.rotation = turned
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node


static func bar(parent: Node3D, path: Array[Vector3], radius: float, paint: String, sides := 8) -> MeshInstance3D:
	return add(parent, Shapes.tube(PackedVector3Array(path), radius, Blocks.material(paint)))


## A flat outline lying in x and y, `thick` deep.
static func cut(parent: Node3D, outline: Array[Vector2], thick: float, paint: String, at := Vector3.ZERO, turned := Vector3.ZERO) -> MeshInstance3D:
	return add(parent, Shapes.prism(PackedVector2Array(outline), thick, Blocks.material(paint)), at, turned)


## A circle of points around the z axis.
static func hoop(radius: float, sides := 20, z := 0.0, tall := 1.0) -> Array[Vector3]:
	var path: Array[Vector3] = []
	for i: int in sides + 1:
		path.append(Vector3(cos(TAU * i / sides) * radius, sin(TAU * i / sides) * radius * tall, z))
	return path


## A gear seen from +Z, its middle at the origin.
static func gear(parent: Node3D, radius: float, teeth: int, thick: float, paint: String, at := Vector3.ZERO) -> Node3D:
	var wheel := Node3D.new()
	wheel.position = at
	parent.add_child(wheel)
	var outline: Array[Vector2] = []
	for i: int in teeth:
		for step: Array in [[-0.3, -0.06], [-0.16, 0.06], [0.16, 0.06], [0.3, -0.06]]:
			var angle := TAU * (i + float(step[0])) / teeth
			outline.append(Vector2.from_angle(angle) * (radius + float(step[1]) * radius * 14.0 / teeth))
	cut(wheel, outline, thick, paint)
	add(wheel, Blocks.cylinder_mesh(Vector3(radius * 0.5, thick * 1.8, radius * 0.5), STEEL), Vector3.ZERO, Vector3(PI / 2.0, 0, 0))
	for i: int in 5: # Dark holes between its spokes.
		var spot := Vector2.from_angle(TAU * i / 5.0) * radius * 0.6
		add(wheel, Blocks.cylinder_mesh(Vector3(radius * 0.32, thick * 1.04, radius * 0.32), VELVET), Vector3(spot.x, spot.y, 0), Vector3(PI / 2.0, 0, 0))
	weld(wheel)
	return wheel


## Small print is only drawn for somebody near enough to read it.
static func small_print(root: Node3D, until := 5.0) -> void:
	for node: Node in root.find_children("*", "Label3D", true, false):
		(node as Label3D).visibility_range_end = until
