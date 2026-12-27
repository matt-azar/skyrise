class_name WhiteRoomBathFitting
extends WhiteRoomProp
## Base for the furniture of the white room's bathroom and wardrobe: doors and
## drawers that remember, steam, and lettering that is not quite right.

const GOLD := "#c2b48e r0.3 m0.6"
const WHITE := "#e6e8e0 r0.45"
const CHINA := "#eef1f2 r0.12"
const LINEN := "#eef0ec r0.85"
const WATER := "#d8ecf4 r0.05 a0.5"
const S := "white_room_bath_"
const PUFF := "res://art/textures/penthouse_bedroom/puff.png"

## Something that opens: a drawer, a door, a lid.
class Moving extends RefCounted:
	var node: Node3D
	var property: NodePath
	var shut_at := 0.0
	var open_at := 0.0
	var title := ""
	var sounds: Array[String] = ["cupboard_open", "cupboard_close"]
	var line := ""
	var handle: Interactable
	var is_open := false
	var tween: Tween

var moving: Array[Moving] = []


func capture() -> Variant:
	return {"open": moving.map(func(one: Moving) -> bool: return one.is_open), "more": more()}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	var opened: Array = saved.get("open", [])
	for i: int in mini(opened.size(), moving.size()):
		move(moving[i], bool(opened[i]), true)
	restore_more(saved.get("more"))


## What else a prop wants remembered.
func more() -> Variant:
	return null


func restore_more(_state: Variant) -> void:
	pass


## Makes a node open and shut when its handle, `size` big at `at`, is used.
func opens(node: Node3D, property: NodePath, open_at: float, title: String, size: Vector3, at: Vector3) -> Moving:
	var one := Moving.new()
	one.node = node
	one.property = property
	one.shut_at = float(node.get_indexed(property))
	one.open_at = open_at
	one.title = title
	one.handle = handle("Open " + title, size, at, _toggle.bind(one), node)
	moving.append(one)
	return one


func _toggle(_player: Player, one: Moving) -> void:
	move(one, not one.is_open)


func move(one: Moving, now: bool, instant := false) -> void:
	one.is_open = now
	one.handle.prompt = ("Close " if now else "Open ") + one.title
	var goal := one.open_at if now else one.shut_at
	if one.tween != null:
		one.tween.kill()
	if instant:
		one.node.set_indexed(one.property, goal)
		return
	sound(one.sounds[0 if now else 1], one.node.position, -10.0)
	one.tween = create_tween().set_trans(Tween.TRANS_SINE)
	one.tween.tween_property(one.node, one.property, goal, 0.5)
	if now and not one.line.is_empty():
		Captions.say(self, one.line)


## True while the player is within `reach` of this prop.
func near(reach: float) -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	return player != null and player.global_position.distance_to(global_position) < reach


func age_now() -> int:
	return room.age if room != null else WhiteRoom.ARRIVED


## One of four lines, for the age the room is.
func by_age(lines: Array[String]) -> String:
	return lines[age_now()]


## Soft white puffs drifting up. They start off.
static func steam(parent: Node3D, at: Vector3, spread: Vector3, count: int, large: float) -> CPUParticles3D:
	var dots := CPUParticles3D.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(PUFF) as Texture2D
	paint.vertex_color_use_as_albedo = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.billboard_keep_scale = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * large
	quad.material = paint
	dots.mesh = quad
	dots.amount = count
	dots.lifetime = 4.0
	dots.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dots.emission_box_extents = spread
	dots.direction = Vector3.UP
	dots.spread = 25.0
	dots.gravity = Vector3.ZERO
	dots.initial_velocity_min = 0.08
	dots.initial_velocity_max = 0.2
	dots.scale_amount_min = 0.7
	dots.scale_amount_max = 1.4
	var fade := Gradient.new()
	var tint := Color(0.92, 0.95, 0.97, 0.16)
	fade.set_color(0, Color(tint, 0.0))
	fade.set_color(1, Color(tint, 0.0))
	fade.add_point(0.35, tint)
	dots.color_ramp = fade
	dots.emitting = false
	dots.position = at
	dots.visibility_range_end = 16.0
	dots.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(dots)
	return dots


## One part of a model from art/models as a mesh, for `merge_parts`. `dyes` colors
## the materials it names, and light parts of the model take the color best.
static func soft(id: String, only: String, dyes: Dictionary[String, String] = {}) -> ArrayMesh:
	var whole := (load("res://art/models/%s/%s.gltf" % [id, id]) as PackedScene).instantiate()
	var mesh := (whole.get_node(only) as MeshInstance3D).mesh
	var made := ArrayMesh.new()
	for surface: int in mesh.get_surface_count():
		var material := mesh.surface_get_material(surface) as BaseMaterial3D
		var arrays := mesh.surface_get_arrays(surface)
		var dye: String = dyes.get(material.resource_name, dyes.get("", ""))
		if not dye.is_empty():
			material = material.duplicate() as BaseMaterial3D
			material.albedo_color = Color(dye.get_slice(" ", 0))
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		made.surface_set_material(surface, material)
	whole.free()
	return made


## Draws all the meshes below a node as one, which is much quicker. Shapes with
## and without an index can be mixed.
static func merge_parts(root: Node3D) -> void:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var one := node as MeshInstance3D
		var placed := one.transform
		var above := one.get_parent() as Node3D
		while above != root:
			placed = above.transform * placed
			above = above.get_parent() as Node3D
		for surface: int in one.mesh.get_surface_count():
			var material := one.mesh.surface_get_material(surface)
			if not tools.has(material):
				tools[material] = SurfaceTool.new()
				tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[material].set_material(material)
			var loose := SurfaceTool.new()
			loose.create_from(one.mesh, surface)
			loose.deindex()
			var arrays := loose.commit_to_arrays()
			for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				arrays[extra] = null
			var plain := ArrayMesh.new()
			plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			tools[material].append_from(Shapes.loose(plain), 0, placed)
		one.get_parent().remove_child(one)
		one.free()
	var merged := ArrayMesh.new()
	for material: Material in tools:
		tools[material].index()
		tools[material].commit(merged)
	var whole := MeshInstance3D.new()
	whole.mesh = merged
	whole.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(whole)


## A flat oval of water with its middle at the node's origin, 2 across.
static func water() -> MeshInstance3D:
	var made := MeshInstance3D.new()
	var wet := ShaderMaterial.new()
	wet.shader = load("res://game/props/white_room/bath_water.gdshader") as Shader
	made.mesh = Shapes.lathe(PackedVector2Array([Vector2(1, 0), Vector2(0.5, 0), Vector2(0, 0)]), wet, 40)
	made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return made


## Words whose letters are nearly letters. Some are backwards, some upside down
## and one has a stroke too many.
func nearly(text: String, height: float, at: Vector3, color: Color, parent: Node3D = self) -> void:
	var line := pivot(at, parent)
	var step := height * 0.72
	for i: int in text.length():
		if text[i] == " ":
			continue
		var letter := words(text[i], height, Vector3((i - (text.length() - 1) / 2.0) * step, 0, 0), color, "serif", line)
		match (i * 5 + text.length()) % 4:
			0:
				letter.rotation.y = PI
			1:
				letter.rotation.z = PI
			2:
				box(Vector3(height * 0.42, height * 0.045, 0.0004), letter.position + Vector3(0, -height * 0.08, 0.0004), "#%s r0.8" % color.to_html(false), line).rotation.z = 0.35


## The oval between a rectangle's edge and a smaller oval: the rim of a bath.
static func rim(outer: Vector2, inner: Vector2, material: Material) -> ArrayMesh:
	const STEPS := 72
	var angles: Array[float] = []
	for i: int in STEPS:
		angles.append(TAU * i / STEPS)
	for corner: float in [atan2(outer.y, outer.x), PI - atan2(outer.y, outer.x), PI + atan2(outer.y, outer.x), TAU - atan2(outer.y, outer.x)]:
		angles.append(corner)
	angles.sort()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	tool.set_normal(Vector3.UP)
	for i: int in angles.size():
		var ends: Array[Vector3] = []
		for angle: float in [angles[i], angles[(i + 1) % angles.size()]]:
			var way := Vector2.from_angle(angle)
			var edge := way * minf(outer.x / maxf(absf(way.x), 0.0001), outer.y / maxf(absf(way.y), 0.0001))
			# Where the same ray crosses the oval.
			var bowl := way / sqrt(pow(way.x / inner.x, 2.0) + pow(way.y / inner.y, 2.0))
			ends.append(Vector3(bowl.x, 0, bowl.y))
			ends.append(Vector3(edge.x, 0, edge.y))
		for corner: int in [0, 1, 3, 0, 3, 2]:
			tool.add_vertex(ends[corner])
	return tool.commit()
