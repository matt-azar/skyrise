class_name SuburbStill
## Joins the parts a prop has made into a few meshes, so that a street full of
## small things costs few draws. Anything the prop's script still holds in a
## variable, hides or paints by itself is left alone, and so are sculpted
## parts, which are joined already and have simpler shapes for far away.

const FAR := 12.5 # How far off the things in a room are drawn, in metres.
const HOUSES: Array[Rect2] = [Rect2(-19.6, 3.4, 8.6, 10.2), Rect2(11, 3.4, 8.6, 10.2), Rect2(-7.2, -4.7, 14.4, 5.9)]

static var _coats: Dictionary[String, StandardMaterial3D] = {}


static func settle(props: Node) -> void:
	for wall: Node in props.get_node(^"../Walls").get_children():
		for piece: Node in wall.get_children():
			if piece is Door:
				_dress(piece as Door, _thickness(wall))
			elif String(piece.name).ends_with("Frame") and not String(wall.name).begins_with("Facade"):
				piece.free() # The houses' models have the sashes.
		join(wall as Node3D)
	for node: Node in props.get_children():
		var prop := node as Node3D
		_drop_unused(node)
		for sashes: Node in node.find_children("front_*", "MeshInstance3D", true, false) + node.find_children("four_windows", "MeshInstance3D", true, false):
			(sashes as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # They lie flat on a wall that does.
		if prop == null or prop is SuburbTown or prop is SuburbSky or prop is SuburbTree:
			continue
		if prop is Prop and (prop.get_script() as Script).resource_path.contains("/suburb/") or prop is SuburbFrontDoor:
			join(prop)
			_steady(prop)
		if prop.position.y > 1.0 or HOUSES.any(func(house: Rect2) -> bool: return house.has_point(Vector2(prop.position.x, prop.position.z))):
			_keep_in(prop)
		for label: Node in prop.find_children("*", "Label3D", true, false):
			var words := label as Label3D
			if words.visibility_range_end <= 0.0:
				words.visibility_range_end = clampf(words.pixel_size * words.font_size * 130.0, 3.5, 24.0)


## A file of models brings all of them. Only those that a prop shows are kept.
static func _drop_unused(prop: Node) -> void:
	for model: Node in prop.get_children():
		if model.scene_file_path.ends_with(".glb"):
			for node: Node in model.get_children():
				if not (node as Node3D).visible:
					node.free()


## Turns a plain door of the building into a panel door with knobs.
static func _dress(door: Door, thick: float) -> void:
	const WIDE := 0.94 # The model's size.
	const TALL := 2.035
	var hinge := door.find_children("*", "AnimatableBody3D", false, false)[0] as Node3D
	for node: Node in hinge.get_children():
		if node is MeshInstance3D:
			node.free()
	for id: String in ["leaf", "metal"]:
		var made := MeshInstance3D.new()
		made.name = id.capitalize()
		made.mesh = SuburbKit.mesh("doors/room", id)
		made.position.x = 0.005
		made.scale = Vector3((door.width - 0.01) / WIDE, (door.height - 0.015) / TALL, 1)
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if id == "metal":
			made.visibility_range_end = 14.0
		hinge.add_child(made)
	for side: float in [-1.0, 1.0]:
		var casing := MeshInstance3D.new()
		casing.name = "Casing"
		casing.mesh = SuburbKit.mesh("doors/casing", "casing")
		casing.transform = Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3(0, 0, side * thick / 2.0))
		casing.scale = Vector3(door.width, door.height / 2.05, 1)
		casing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		casing.visibility_range_end = FAR
		door.add_child(casing)


static func _thickness(wall: Node) -> float:
	for node: Node in wall.get_children():
		if node is MeshInstance3D:
			return (node as MeshInstance3D).mesh.get_aabb().size.z
	return 0.1


## Parts that can move cast no shadow, or every one of the big lamps would draw all its shadows again.
static func _steady(prop: Node3D) -> void:
	for node: Node in prop.find_children("*", "GeometryInstance3D", true, false):
		if node.get_parent() != prop:
			(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Things in a room cast no shadow from the lights outdoors, and aren't drawn from across the street.
static func _keep_in(prop: Node3D) -> void:
	for node: Node in prop.find_children("*", "GeometryInstance3D", true, false):
		var seen := node as GeometryInstance3D
		seen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if seen.visibility_range_end <= 0.0 and not (prop is SuburbCurtain or prop is SuburbLight or prop is SuburbFrontDoor or prop is SuburbTrolley or prop is SuburbLabel) and seen.get_aabb().get_longest_axis_size() < 4.0:
			seen.visibility_range_end = FAR


static func join(prop: Node3D) -> void:
	var held := _held_by(prop)
	var parents: Array[Node] = [prop]
	parents.append_array(prop.find_children("*", "Node3D", true, false))
	for parent: Variant in parents:
		if is_instance_valid(parent):
			_join_children(parent as Node3D, held)


static func _held_by(prop: Node3D) -> Dictionary:
	var held := {}
	for property: Dictionary in prop.get_property_list():
		if int(property.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var value: Variant = prop.get(property.name)
			var list: Array = value if value is Array else ((value as Dictionary).values() if value is Dictionary else [value])
			for one: Variant in list:
				if one is Object and is_instance_valid(one):
					held[one] = true
	return held


static func _join_children(parent: Node3D, held: Dictionary) -> void:
	if parent is GeometryInstance3D or parent == null:
		return
	var heaps: Dictionary[Material, Array] = {}
	for child: Node in parent.get_children():
		var piece := child as MeshInstance3D
		if piece == null or SuburbKit.is_sculpted(piece) or held.has(piece) or not piece.visible or piece.material_override != null or piece.mesh == null or piece.get_child_count() > 0:
			continue
		if piece.mesh.get_surface_count() != 1:
			continue
		var material := piece.mesh.surface_get_material(0)
		if material == null:
			continue
		var coat := _coat(material)
		if not heaps.has(coat):
			heaps[coat] = []
		heaps[coat].append(piece)
	var joined := ArrayMesh.new()
	var gone: Array[MeshInstance3D] = []
	for coat: Material in heaps:
		if gone.is_empty() and heaps.size() == 1 and heaps[coat].size() == 1:
			return
		_add(joined, coat, heaps[coat])
		for piece: MeshInstance3D in heaps[coat]:
			gone.append(piece)
	if gone.is_empty():
		return
	for piece: MeshInstance3D in gone:
		piece.free()
	var node := MeshInstance3D.new()
	node.name = "Joined"
	node.mesh = joined
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	var size := joined.get_aabb().get_longest_axis_size()
	if size < 0.3:
		node.visibility_range_end = 14.0
	parent.add_child(node)


## Plain paints share one material that takes its color from the mesh.
static func _coat(material: Material) -> Material:
	var paint := material as StandardMaterial3D
	if paint == null or paint.albedo_texture != null or paint.emission_enabled or paint.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or paint.normal_enabled or paint.cull_mode != BaseMaterial3D.CULL_BACK or paint.uv1_triplanar:
		return material
	var shine := "smooth" if paint.roughness < 0.55 else "rough"
	if paint.metallic > 0.4:
		shine = "metal"
	if not _coats.has(shine):
		var coat := StandardMaterial3D.new()
		coat.vertex_color_use_as_albedo = true
		coat.vertex_color_is_srgb = true
		coat.roughness = {"smooth": 0.38, "rough": 0.85, "metal": 0.32}[shine]
		coat.metallic = 0.8 if shine == "metal" else 0.0
		_coats[shine] = coat
	return _coats[shine]


static func _add(joined: ArrayMesh, coat: Material, pieces: Array) -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var tinted := coat is StandardMaterial3D and (coat as StandardMaterial3D).vertex_color_use_as_albedo
	for piece: MeshInstance3D in pieces:
		var arrays := piece.mesh.surface_get_arrays(0)
		var from: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var start := points.size()
		points.append_array(piece.transform * from)
		normals.append_array(Transform3D(piece.basis.inverse().transposed().orthonormalized(), Vector3.ZERO) * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		if tinted:
			var color := PackedColorArray()
			color.resize(from.size())
			color.fill((piece.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color)
			colors.append_array(color)
		if arrays[Mesh.ARRAY_INDEX] == null:
			for i: int in from.size():
				indices.append(start + i)
		else:
			var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for i: int in order.size():
				order[i] += start
			indices.append_array(order)
	var made := []
	made.resize(Mesh.ARRAY_MAX)
	made[Mesh.ARRAY_VERTEX] = points
	made[Mesh.ARRAY_NORMAL] = normals
	if tinted:
		made[Mesh.ARRAY_COLOR] = colors
	made[Mesh.ARRAY_INDEX] = indices
	joined.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made)
	joined.surface_set_material(joined.get_surface_count() - 1, coat)
