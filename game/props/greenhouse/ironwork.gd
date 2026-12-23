class_name Ironwork
## Joins small meshes into one, so lanterns, signs and drawer fronts made in
## code draw in as few calls as they have materials.

const IRON := "#3f6b5c r0.45 m0.35"
const DARK_IRON := "#22382f r0.5 m0.4"
const BRASS := "#b8924a r0.3 m0.9"
const COPPER := "#b0693c r0.35 m0.9"
const ENAMEL := "#ece6d2 r0.35"
const LABEL := "#1f3d30 r0.5"
const CREAM := Color("ece6d2")
const GREEN := Color("1f3d30")

static var _kept: Dictionary[String, ArrayMesh] = {}


## `pieces` are [mesh, Transform3D or Vector3] pairs. Copies that give the same
## `key` share the result.
static func join(pieces: Array[Array], key := "") -> ArrayMesh:
	if not key.is_empty() and _kept.has(key):
		return _kept[key]
	var tools: Dictionary[Material, SurfaceTool] = {}
	for piece: Array in pieces:
		var mesh := piece[0] as Mesh
		var place: Transform3D = piece[1] if piece[1] is Transform3D else Transform3D(Basis.IDENTITY, piece[1])
		var material := mesh.surface_get_material(0)
		if not tools.has(material):
			tools[material] = SurfaceTool.new()
			tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[material].set_material(material)
		var arrays := mesh.surface_get_arrays(0)
		for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			arrays[extra] = null # Shapes differ in what they store.
		if arrays[Mesh.ARRAY_INDEX] == null: # Or it would be lost beside pieces that have them.
			arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		tools[material].append_from(plain, 0, place)
	var joined := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(joined)
	if not key.is_empty():
		_kept[key] = joined
	return joined


## True if a shared mesh is already made, so its pieces need not be.
static func has(key: String) -> bool:
	return _kept.has(key)


static func kept(key: String) -> ArrayMesh:
	return _kept[key]


static func box(size: Vector3, radius: float, material: String) -> Mesh:
	return Blocks.rounded_mesh(size, radius, material) if radius > 0.0 else Blocks.box_mesh(size, material)


static func rod(from: Vector3, to: Vector3, radius: float, material: String, sides := 8) -> Mesh:
	return Shapes.tube(PackedVector3Array([from, to]), radius, Blocks.material(material), sides)


static func spun(outline: Array[Vector2], material: String, sides := 20) -> Mesh:
	return Shapes.lathe(PackedVector2Array(outline), Blocks.material(material), sides)


## The data name of a generated prop, such as "greenhouse_trowel".
static func kind_of(prop: Node) -> String:
	return prop.scene_file_path.get_file().get_basename()


## The downloaded model inside a prop, or null.
static func model_in(prop: Node) -> Node3D:
	for child: Node in prop.get_children():
		if child.scene_file_path.begins_with("res://art/models/"):
			return child as Node3D
	return null


## Soft puffs or drops. Call `restart()` for a burst, or set `emitting`.
static func puffs(parent: Node3D, at: Vector3, amount: int, seconds: float, width: float, tint: Color) -> GPUParticles3D:
	var glow := GradientTexture2D.new()
	glow.gradient = Gradient.new()
	glow.gradient.set_color(0, Color.WHITE)
	glow.gradient.set_color(1, Color(1, 1, 1, 0))
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(0.5, 0.0)
	glow.width = 32
	glow.height = 32
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = glow
	paint.albedo_color = tint
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.vertex_color_use_as_albedo = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * width
	quad.material = paint
	var how := ParticleProcessMaterial.new()
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0, Color.WHITE)
	fade.gradient.set_color(1, Color(1, 1, 1, 0))
	how.color_ramp = fade
	how.scale_min = 0.6
	how.scale_max = 1.3
	var made := GPUParticles3D.new()
	made.emitting = false
	made.amount = amount
	made.lifetime = seconds
	made.draw_pass_1 = quad
	made.process_material = how
	made.position = at
	made.visibility_aabb = AABB(Vector3.ONE * -3.0, Vector3.ONE * 6.0)
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(made)
	return made
