class_name HauntedSleep
extends PenthouseRoom
## Base for what stands in the Merrows' bedrooms, sewing room and linen closet.
## It adds pictures, papers, taking turns, and a rest for things nobody is near.

const DRAWN := "res://art/textures/haunted_sleep/"
const A := "haunted_sleep_"
const VOICES := "haunted_sleep/"
const LINEN := "#cfc6b2 r0.95"

static var _seen_through: Dictionary[Color, StandardMaterial3D] = {}


func house() -> HauntedHouse:
	return HauntedHouse.of(self)


## True if sudden things are welcome. Alone in a test, they are.
func is_restless() -> bool:
	var home := house()
	return home == null or home.is_restless()


## Runs _process only while the player is on this storey within `reach`.
func tend(reach := 11.0) -> void:
	set_process(false)
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(func() -> void: set_process(is_close(reach)))
	add_child(timer)


func is_close(reach: float) -> bool:
	var player := visitor()
	if player == null:
		return false
	var away := player.global_position - global_position
	return absf(away.y) < 3.0 and Vector2(away.x, away.z).length() < reach


func visitor() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


## Lets the player point at something, or straight through it.
func allow(thing: Interactable, now: bool) -> void:
	HotelPaper.allow(thing, now)


func read(player: Player, text: String, at: Vector3, parent: Node3D = self) -> Document:
	return HotelPaper.show(player, parent, VOICES + text, Transform3D(Basis.IDENTITY, at))


## The next of some lines, staying on the last.
func say_next(lines: Array[String], count: int, seconds := 0.0) -> void:
	Captions.say(self, lines[mini(count, lines.size() - 1)], seconds)


## A flat picture with its own texture, facing +Z.
func drawn(path: String, size: Vector2, at: Vector3, parent: Node3D = self, see_through := false) -> MeshInstance3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(path) as Texture2D
	paint.roughness = 0.7
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if see_through:
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = paint
	var made := part(quad, at, parent)
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return made


## A round picture facing +Z.
func disc(path: String, radius: float, at: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var made := drawn(path, Vector2.ONE, at, parent)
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


## Draws all the meshes below a node as one, whether or not they have an index.
static func fuse(root: Node3D) -> MeshInstance3D:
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
			if arrays[Mesh.ARRAY_INDEX] == null:
				arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
			var plain := ArrayMesh.new()
			plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			tools[material].append_from(Shapes.loose(plain), 0, placed)
		one.get_parent().remove_child(one)
		one.free()
	var merged := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(merged)
	var whole := MeshInstance3D.new()
	whole.name = "Fused"
	whole.mesh = merged
	whole.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(whole)
	return whole


## Small moths that fly up and away, once each time they are started.
func moths(at: Vector3, count: int, parent: Node3D = self) -> CPUParticles3D:
	var flock := mist(at, Color(0.62, 0.55, 0.44, 0.95), count, Vector3(0.12, 0.02, 0.12), 0.5, 3.4, 0.03, parent)
	(flock.mesh as QuadMesh).material = _wing()
	flock.one_shot = true
	flock.explosiveness = 0.75
	flock.spread = 60.0
	flock.gravity = Vector3(0, 0.12, 0)
	flock.angular_velocity_min = -500.0
	flock.angular_velocity_max = 500.0
	return flock


static func _wing() -> StandardMaterial3D:
	const KEY := Color(1, 1, 1)
	if not _seen_through.has(KEY):
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		paint.billboard_keep_scale = true
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		_seen_through[KEY] = paint
	return _seen_through[KEY]


# --- As in HauntedProp


func ball(radius: float, at: Vector3, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(HauntedShapes.sphere(Vector3.ONE * radius * 2, Blocks.material(material)), at, parent)


func lathe(outline: Array[Vector2], at: Vector3, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(HauntedShapes.lathe(PackedVector2Array(outline), Blocks.material(material)), at, parent)


func tube(path: Array[Vector3], radius: float, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(HauntedShapes.tube(PackedVector3Array(path), radius, Blocks.material(material)), Vector3.ZERO, parent)


func rounded(size: Vector3, radius: float, at: Vector3, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(HauntedShapes.rounded(size, radius, material), at, parent)
