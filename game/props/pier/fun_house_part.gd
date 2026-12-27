class_name PierFunHousePart
extends Prop
## Something in the Topsy-Turvy House. It sleeps until somebody comes near.

const LOOK_EVERY := 0.25 # Seconds.

static var _palettes: Dictionary[String, StandardMaterial3D] = {}

## How near the eyes must come to wake it, in metres.
var reach := 9.0
var awake := false


func _ready() -> void:
	build()
	set_process(false)
	set_physics_process(false)
	var clock := Timer.new()
	clock.wait_time = LOOK_EVERY
	clock.autostart = true
	clock.timeout.connect(_look_round)
	add_child(clock)


## Override to make the parts.
func build() -> void:
	pass


## Override to start and stop sounds and the like.
func woke() -> void:
	pass


## Draws everything under a node that moves as one piece as one mesh. Plain paints of about
## the same gloss share a surface. Pictures, glass and lights stay apart.
func fuse(piece: Node3D) -> void:
	var tools: Dictionary[Material, SurfaceTool] = {}
	var home := piece.global_transform.affine_inverse()
	for node: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
		if node.mesh is QuadMesh or node.mesh.get_surface_count() != 1:
			continue
		var paint := node.mesh.surface_get_material(0) as StandardMaterial3D
		if paint == null or paint.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		var arrays := node.mesh.surface_get_arrays(0)
		for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			arrays[extra] = null
		var count := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		if arrays[Mesh.ARRAY_INDEX] == null:
			arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range(count))
		if paint.albedo_texture == null and not paint.emission_enabled:
			var colors := PackedColorArray()
			colors.resize(count)
			colors.fill(paint.albedo_color)
			arrays[Mesh.ARRAY_COLOR] = colors
			paint = _palette(snappedf(paint.roughness, 0.2), snappedf(paint.metallic, 0.5))
		if not tools.has(paint):
			tools[paint] = SurfaceTool.new()
			tools[paint].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[paint].set_material(paint)
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		tools[paint].append_from(Shapes.loose(plain), 0, home * node.global_transform)
		node.free()
	var whole := ArrayMesh.new()
	for paint: Material in tools:
		tools[paint].commit(whole)
	if whole.get_surface_count() > 0:
		part(whole, Vector3.ZERO, piece).visibility_range_end = 0.0


func _palette(roughness: float, metal: float) -> StandardMaterial3D:
	var key := "%.1f %.1f" % [roughness, metal]
	if not _palettes.has(key):
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.roughness = roughness
		paint.metallic = metal
		_palettes[key] = paint
	return _palettes[key]


func visitor() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


## Where the visitor's feet are, from this prop's origin. Far away if there is nobody.
func visitor_at() -> Vector3:
	var player := visitor()
	return to_local(player.global_position) if player != null else Vector3.ONE * 1000.0


func guide() -> PierFunHouseGuide:
	return get_tree().get_first_node_in_group(PierFunHouseGuide.GROUP) as PierFunHouseGuide


func _look_round() -> void:
	var camera := get_viewport().get_camera_3d()
	var near := camera != null and camera.global_position.distance_to(global_position) < (reach if not awake else reach + 0.5)
	if near == awake:
		return
	awake = near
	set_process(near)
	set_physics_process(near)
	woke()
