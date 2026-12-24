class_name HotelOddRoom
extends Prop
## A room of the hotel that is somewhere else. It is only drawn, heard and moved
## while someone is in it or can see in at its open door.

const HOME := "res://game/props/hotel/"
const CHECK_SECONDS := 0.25

## The inside of the room, from this prop's origin.
var place := AABB()
## Everything drawn beyond the walls and inside them that sleeps with the room.
var scenery: Node3D
var awake := false
var door: Door

var _materials: Array[ShaderMaterial] = []


## Call first from _ready. `door_path` is from the floor's Walls.
func settle_in(inside: AABB, door_path: String) -> void:
	place = inside
	scenery = pivot(Vector3.ZERO)
	scenery.name = "Scenery"
	var props := get_parent()
	if props != null and props.get_parent() != null:
		door = props.get_parent().get_node_or_null(NodePath("Walls/" + door_path)) as Door
	var clock := Timer.new()
	clock.wait_time = CHECK_SECONDS
	clock.autostart = true
	clock.timeout.connect(check)
	add_child(clock)
	scenery.hide()
	set_process(false)


## Wakes or sleeps, depending on where the eyes are.
func check() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := to_local(camera.global_position)
	var near := place.grow(0.35).has_point(eye)
	if not near and (door == null or door.is_open):
		near = eye.distance_to(place.get_center()) < 26.0 and absf(eye.y - 1.6) < 7.0
	if near != awake:
		awake = near
		scenery.visible = near
		set_process(near)
		_on_wake(near)


## The player's eyes, from this prop's origin, or far away if there is no player.
func eyes() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	return to_local(camera.global_position) if camera != null else Vector3.UP * 1000.0


func player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func player_inside() -> bool:
	return place.has_point(eyes())


func _on_wake(_now: bool) -> void:
	pass


## A material with one of this folder's shaders that knows where the walls are.
func shade(shader: String, values: Dictionary = {}) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load(HOME + shader + ".gdshader") as Shader
	var low := place.position + global_position
	made.set_shader_parameter(&"room_min", low)
	made.set_shader_parameter(&"room_max", low + place.size)
	for key: String in values:
		made.set_shader_parameter(key, values[key])
	_materials.append(made)
	return made


## Sets a value on every material made by `shade`.
func shade_all(key: StringName, value: Variant) -> void:
	for made: ShaderMaterial in _materials:
		made.set_shader_parameter(key, value)


## Adds a mesh to the scenery. What reaches past the walls must never be culled
## by them.
func stand(mesh: Mesh, material: Material, at := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var node := part(mesh, at, parent if parent != null else scenery)
	node.material_override = material
	_free_of_walls(node)
	return node


func crowd(mesh: Mesh, material: Material, places: Array[Transform3D], colors: Array[Color] = []) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = not colors.is_empty()
	many.mesh = mesh
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
		if not colors.is_empty():
			many.set_instance_color(i, colors[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	scenery.add_child(node)
	_free_of_walls(node)
	return node


## Draws the still meshes right under a node at once, one mesh for each material.
## Mark one that moves or hides with the "apart" meta.
func join(parent: Node3D) -> void:
	var groups: Dictionary[Material, Array] = {}
	for node: Node in parent.get_children():
		var one := node as MeshInstance3D
		if one != null and one.material_override != null and one.visible and not one.has_meta(&"apart") \
				and one.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and one.extra_cull_margin == 0.0:
			(groups.get_or_add(one.material_override, []) as Array).append(one)
	for material: Material in groups:
		if groups[material].size() < 2:
			continue
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var flat := true
		for one: MeshInstance3D in groups[material]:
			flat = _add_to(tool, one) and flat
			parent.remove_child(one)
			one.free()
		tool.index()
		if flat: # Without a layout for pictures the tangents would be NaN, which spreads as black.
			tool.generate_tangents()
		stand(tool.commit(), material, Vector3.ZERO, parent)


func _add_to(tool: SurfaceTool, one: MeshInstance3D) -> bool:
	var laid_out := true
	var turn := one.basis.inverse().transposed()
	for surface: int in one.mesh.get_surface_count():
		var arrays := one.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var flat := PackedVector2Array()
		if arrays[Mesh.ARRAY_TEX_UV] != null:
			flat = arrays[Mesh.ARRAY_TEX_UV]
		else:
			laid_out = false
		var order := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] != null:
			order = arrays[Mesh.ARRAY_INDEX]
		if order.is_empty():
			order = PackedInt32Array(range(points.size()))
		for i: int in order:
			tool.set_uv(flat[i] if not flat.is_empty() else Vector2.ZERO)
			tool.set_color(Color.WHITE)
			tool.set_normal((turn * normals[i]).normalized())
			tool.add_vertex(one.transform * points[i])
	return laid_out


func _free_of_walls(node: GeometryInstance3D) -> void:
	node.ignore_occlusion_culling = true
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED


## Something solid, such as a trunk.
func block(size: Vector3, at: Vector3, yaw := 0.0) -> void:
	var node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	node.shape = shape
	node.position = at
	node.rotation.y = yaw
	add_child(node)


func lie_down(prompt: String, size: Vector3, at: Vector3, eye: Vector3, focus: Vector3, parent: Node3D = null) -> HotelOddLying:
	var made := HotelOddLying.new()
	made.prompt = prompt
	made.hint = "Look around. Walk to get up."
	made.position = at
	(parent if parent != null else self).add_child(made)
	Blocks.add_shape(made, "Shape", size, Vector3.ZERO)
	made.view = Marker3D.new()
	made.add_child(made.view)
	made.view.transform = Transform3D(Basis.looking_at(focus - eye, Vector3.UP if absf((focus - eye).normalized().y) < 0.98 else Vector3.FORWARD), eye - at)
	made.rest = made.view.basis
	return made
