class_name PenthouseRoom
extends Prop
## Base for the furniture of the penthouse's bedrooms and bathroom: drawers and
## doors that remember, hanging and lying cloth, puffs of steam and pictures.

const ART := "res://art/textures/penthouse_bedroom/"
const S := "penthouse_bedroom_"

static var _cloths: Dictionary[String, Material] = {}

## Something that opens: a drawer, a door, a lid.
class Moving extends RefCounted:
	var node: Node3D
	var property: NodePath
	var shut_at := 0.0
	var open_at := 0.0
	var title := ""
	var handle: Interactable
	var open_sound := ""
	var shut_sound := ""
	var seconds := 0.45
	var is_open := false
	## Called with (is_open, instant).
	var changed := Callable()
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


func move(one: Moving, now: bool, instant := false) -> void:
	one.is_open = now
	one.handle.prompt = ("Close " if now else "Open ") + one.title
	var goal := one.open_at if now else one.shut_at
	if one.tween != null:
		one.tween.kill()
	if instant:
		one.node.set_indexed(one.property, goal)
	else:
		sound(one.open_sound if now else one.shut_sound, one.node.position, -10.0, randf_range(0.93, 1.07))
		one.tween = create_tween().set_trans(Tween.TRANS_SINE)
		one.tween.tween_property(one.node, one.property, goal, one.seconds)
	if one.changed.is_valid():
		one.changed.call(now, instant)


## A drawer whose closed front has its middle at `at`. Put its contents in the
## node this returns, from y = 0 (its bottom) up; they show while it is open.
func drawer(at: Vector3, size: Vector3, title := "the drawer", line := "", material := "pent_walnut") -> Node3D:
	var node := pivot(at)
	rounded(Vector3(size.x - 0.008, size.y - 0.008, 0.022), 0.005, Vector3(0, 0, 0.011), material, node)
	for side: float in [-1.0, 1.0]: # A brass line set into the wood.
		box(Vector3(size.x - 0.05, 0.003, 0.002), Vector3(0, side * (size.y / 2.0 - 0.022), 0.0225), "pent_brass", node)
	rounded(Vector3(minf(size.x * 0.4, 0.17), 0.016, 0.016), 0.005, Vector3(0, 0, 0.038), "pent_brass", node)
	rounded(Vector3(minf(size.x * 0.26, 0.1), 0.028, 0.012), 0.004, Vector3(0, 0, 0.028), "pent_brass", node)
	var floor_at := -size.y / 2.0 + 0.012
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.01, size.y * 0.7, size.z), Vector3(side * (size.x / 2.0 - 0.016), -size.y * 0.1, -size.z / 2.0), "#5a3d28 r0.7", node)
	box(Vector3(size.x - 0.03, 0.008, size.z), Vector3(0, floor_at, -size.z / 2.0), "#6a4a32 r0.8", node)
	box(Vector3(size.x - 0.03, size.y * 0.7, 0.01), Vector3(0, -size.y * 0.1, -size.z + 0.005), "#5a3d28 r0.7", node)
	merge_parts(node)
	var inside := pivot(Vector3(0, floor_at + 0.005, -size.z / 2.0), node)
	inside.hide()
	var one := Moving.new()
	one.node = node
	one.property = ^"position:z"
	one.shut_at = at.z
	one.open_at = at.z + size.z * 0.85
	one.title = title
	one.open_sound = S + "drawer_open"
	one.shut_sound = S + "drawer_close"
	one.changed = func(now: bool, instant: bool) -> void:
		if now:
			inside.show()
			if not instant and not line.is_empty():
				Captions.say(self, line)
		elif instant:
			inside.hide()
		else:
			one.tween.tween_callback(inside.hide)
	one.handle = handle("", Vector3(size.x, size.y, 0.05), Vector3(0, 0, 0.03), func(_player: Player) -> void: move(one, not one.is_open), node)
	moving.append(one)
	move(one, false, true)
	return inside


## A door hinged at `at`, the middle of its hinge side. `side` is 1 if the door
## reaches toward +X from there, or -1.
func door(at: Vector3, size: Vector3, side: float, title: String, material := "pent_walnut", angle := 108.0) -> Node3D:
	var node := pivot(at)
	rounded(size, 0.006, Vector3(side * size.x / 2.0, 0, 0), material, node)
	var one := Moving.new()
	one.node = node
	one.property = ^"rotation:y"
	one.open_at = -side * deg_to_rad(angle)
	one.title = title
	one.open_sound = "door_open"
	one.shut_sound = "door_close"
	one.seconds = 0.6
	one.handle = handle("", size + Vector3(0, 0, 0.05), Vector3(side * size.x / 2.0, 0, 0), func(_player: Player) -> void: move(one, not one.is_open), node)
	moving.append(one)
	move(one, false, true)
	return node


## Cloth seen from both sides.
static func cloth(id: String) -> Material:
	if not _cloths.has(id):
		var copy := Blocks.material(id).duplicate() as StandardMaterial3D
		copy.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cloths[id] = copy
	return _cloths[id]


## Hanging cloth: an outline of [radius, height] from the hem up, spun round with
## `count` folds that are `depth` deep at the hem and gone at the top.
static func folded(outline: Array[Vector2], stretch: Vector2, count: int, depth: float, material: Material) -> ArrayMesh:
	var around := maxi(20, count * 6)
	var low := outline[0].y
	var high := outline[-1].y
	var points := PackedVector3Array()
	var indices := PackedInt32Array()
	for ring: int in outline.size():
		var limp := 1.0 - (outline[ring].y - low) / (high - low)
		for i: int in around:
			var angle := TAU * i / around
			var reach := outline[ring].x * (1.0 + depth * sqrt(limp) * cos(angle * count + limp))
			points.append(Vector3(sin(angle) * reach * stretch.x, outline[ring].y, cos(angle) * reach * stretch.y))
			if ring > 0:
				var next := (i + 1) % around
				_quad_of(indices, (ring - 1) * around + i, (ring - 1) * around + next, ring * around + next, ring * around + i)
	return smooth(points, indices, material)


## Cloth lying on something `size` wide and long, hanging `drop` down both sides
## and `foot` down the +Z end. Its top is at y = 0.
static func draped(size: Vector2, drop: float, foot: float, rough: float, material: Material, seeds := 0.0, grid := 44) -> ArrayMesh:
	var points := PackedVector3Array()
	var indices := PackedInt32Array()
	for j: int in grid + 1:
		var v := lerpf(-size.y / 2.0, size.y / 2.0 + foot, float(j) / grid)
		for i: int in grid + 1:
			var u := lerpf(-size.x / 2.0 - drop, size.x / 2.0 + drop, float(i) / grid)
			var over_x := maxf(absf(u) - size.x / 2.0, 0.0)
			var over_z := maxf(v - size.y / 2.0, 0.0)
			var wave := sin(u * 7.0 + seeds + v * 3.1) * sin(v * 5.3 - seeds + u) + 0.5 * sin(u * 15.0 + v * 11.0 + seeds)
			var at := Vector3(u, wave * rough, v)
			if over_x > 0.0 or over_z > 0.0:
				var over := maxf(over_x, over_z)
				var bulge := 0.03 * (1.0 - exp(-over * 30.0)) + 0.35 * rough * sin((v if over_x > over_z else u) * 34.0) * over / 0.2
				if over_x > 0.0:
					at.x = signf(u) * (size.x / 2.0 + bulge)
				if over_z > 0.0:
					at.z = size.y / 2.0 + bulge
				at.y = -over
			points.append(at)
			if i > 0 and j > 0:
				var row := grid + 1
				_quad_of(indices, (j - 1) * row + i - 1, (j - 1) * row + i, j * row + i, j * row + i - 1)
	return smooth(points, indices, material)


## A pleated curtain, `width` wide when drawn, hanging down from y = 0.
static func pleated(width: float, height: float, pleats: int, depth: float, material: Material) -> ArrayMesh:
	const ROWS := 5
	var columns := pleats * 6
	var points := PackedVector3Array()
	var indices := PackedInt32Array()
	for row: int in ROWS + 1:
		var down := float(row) / ROWS
		for i: int in columns + 1:
			var along := float(i) / columns
			var swing := sin(along * pleats * TAU + 0.5 * sin(down * 3.0 + along * 17.0)) * depth * lerpf(0.55, 1.0, down)
			points.append(Vector3(along * width, -down * height, swing + 0.3 * depth * sin(along * 9.0) * down))
			if row > 0 and i > 0:
				var wide := columns + 1
				_quad_of(indices, (row - 1) * wide + i - 1, (row - 1) * wide + i, row * wide + i, row * wide + i - 1)
	return smooth(points, indices, material)


static func _quad_of(indices: PackedInt32Array, a: int, b: int, c: int, d: int) -> void:
	indices.append_array(PackedInt32Array([a, c, b, a, d, c]))


static func smooth(points: PackedVector3Array, indices: PackedInt32Array, material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for point: Vector3 in points:
		tool.add_vertex(point)
	for index: int in indices:
		tool.add_index(index)
	tool.generate_normals()
	tool.set_material(material)
	return tool.commit()


## Draws all the meshes below a node as one, which is much quicker.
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
			var arrays := one.mesh.surface_get_arrays(surface)
			for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				arrays[extra] = null
			var plain := ArrayMesh.new()
			plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			tools[material].append_from(plain, 0, placed)
		one.get_parent().remove_child(one)
		one.free()
	var merged := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(merged)
	var whole := MeshInstance3D.new()
	whole.mesh = merged
	whole.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(whole)


## A flat picture facing +Z, or a part of one.
func picture(file: String, size: Vector2, at: Vector3, parent: Node3D = self, region := Rect2(0, 0, 1, 1), glow := 0.0) -> MeshInstance3D:
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = load(ART + file) as Texture2D
	paper.roughness = 0.75
	paper.uv1_scale = Vector3(region.size.x, region.size.y, 1)
	paper.uv1_offset = Vector3(region.position.x, region.position.y, 0)
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if glow > 0.0:
		paper.emission_enabled = true
		paper.emission_texture = paper.albedo_texture
		paper.emission_energy_multiplier = glow
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = paper
	return part(quad, at, parent)


## A round picture facing +Z, such as a clock's face.
func dial(file: String, radius: float, at: Vector3, glow := 0.0) -> MeshInstance3D:
	var made := picture(file, Vector2.ONE, at, self, Rect2(0, 0, 1, 1), glow)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material((made.mesh as QuadMesh).material)
	tool.set_normal(Vector3.BACK)
	for i: int in 32:
		for point: Vector2 in [Vector2.ZERO, Vector2.from_angle(-TAU * i / 32.0), Vector2.from_angle(-TAU * (i + 1) / 32.0)]:
			tool.set_uv(Vector2(0.5 + point.x * 0.49, 0.5 - point.y * 0.49))
			tool.add_vertex(Vector3(point.x, point.y, 0) * radius)
	made.mesh = tool.commit()
	return made


## Soft drifting dots, for steam and scent. They start off.
func mist(at: Vector3, tint: Color, count: int, spread: Vector3, rise: float, seconds: float, large: float, parent: Node3D = self) -> CPUParticles3D:
	var dots := CPUParticles3D.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(ART + "puff.png") as Texture2D
	paint.albedo_color = Color.WHITE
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
	dots.lifetime = seconds
	dots.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dots.emission_box_extents = spread
	dots.direction = Vector3.UP
	dots.spread = 25.0
	dots.gravity = Vector3.ZERO
	dots.initial_velocity_min = rise * 0.6
	dots.initial_velocity_max = rise * 1.3
	dots.scale_amount_min = 0.7
	dots.scale_amount_max = 1.4
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.45))
	grow.add_point(Vector2(1, 1))
	dots.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(tint, 0.0))
	fade.set_color(1, Color(tint, 0.0))
	fade.add_point(0.3, tint)
	dots.color_ramp = fade
	dots.emitting = false
	dots.position = at
	dots.visibility_range_end = 16.0
	dots.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(dots)
	return dots


## True while the player is within `reach` of this prop.
func near(reach: float) -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	return player != null and player.global_position.distance_to(global_position) < reach


## A wait that is safe if the floor unloads: check the answer before going on.
func pause(seconds: float) -> bool:
	if not is_inside_tree():
		return false
	await get_tree().create_timer(seconds, false).timeout
	return is_instance_valid(self) and is_inside_tree()
