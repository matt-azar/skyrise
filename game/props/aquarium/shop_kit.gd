class_name ShopKit
## Small things the public rooms share: printed sheets, the visit's number and
## the till.

const SHOP := "aquarium_shop/"


## How many times the player has come to this floor. 1 on the first visit.
static func visit(from: Node) -> int:
	var floors := FloorManager.containing(from)
	return maxi(int(Facts.value("floor_entered:%d" % floors.level, 1)), 1) if floors != null else 1


## Flat sheets that share one printed page. Each is [where, size, part of the
## page from 0 to 1]. They face their own +Z.
static func sheets(list: Array[Array], material: Material) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var places := PackedVector2Array()
	for sheet: Array in list:
		var at: Transform3D = sheet[0]
		var half: Vector2 = (sheet[1] as Vector2) / 2.0
		var part: Rect2 = sheet[2]
		for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			points.append(at * Vector3(corner.x * half.x, corner.y * half.y, 0))
			normals.append(at.basis.z.normalized())
			places.append(part.position + part.size * Vector2(corner.x + 1.0, 1.0 - corner.y) / 2.0)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = places
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	return mesh


## Leaves out what a script made for a prop when it is far away. The prop's own
## boxes stay.
static func hide_far(prop: Node3D, meters := 15.0) -> void:
	for node: Node in prop.find_children("*", "GeometryInstance3D", true, false):
		if node.name != &"Model":
			(node as GeometryInstance3D).visibility_range_end = meters
			(node as GeometryInstance3D).visibility_range_end_margin = 1.0


static func sheet(size: Vector2, material: Material) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = material
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node


static func place(at: Vector3, turn := Vector3.ZERO, size := 1.0) -> Transform3D:
	return Transform3D(Basis.from_euler(turn).scaled(Vector3.ONE * size), at)


## The model comes with its drawer out.
static func shut_till(prop: Node3D) -> void:
	var drawer := prop.find_child("*drawer*", true, false) as Node3D
	if drawer != null:
		drawer.position.z = 0.006


## Opens and shuts the drawer of a till that is part of `prop`.
static func ring_till(prop: Node3D) -> void:
	var drawer := prop.find_child("*drawer*", true, false) as Node3D
	if drawer == null or drawer.has_meta(&"busy"):
		return
	drawer.set_meta(&"busy", true)
	Sounds.play(prop, "aquarium_till", prop.to_local(drawer.global_position), -5.0)
	var shut := drawer.position.z
	var tween := drawer.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.17)
	tween.tween_property(drawer, "position:z", shut + 0.15, 0.3)
	tween.tween_interval(2.2)
	tween.set_trans(Tween.TRANS_SINE)
	tween.tween_property(drawer, "position:z", shut, 0.35)
	tween.tween_callback(func() -> void: drawer.remove_meta(&"busy"))
