class_name CathedralTreasuryFlames
## Flames for the crypt's lamps and candles, drawn many at once.

const SHADER := "res://game/props/cathedral/treasury_flame.gdshader"

static var _fire: Mesh
static var _glow: Mesh


## Adds a flame at each point. Hide them with `multimesh.visible_instance_count`.
static func add(parent: Node3D, points: Array[Vector3], size := 1.0) -> MultiMeshInstance3D:
	if _fire == null:
		var material := ShaderMaterial.new()
		material.shader = load(SHADER) as Shader
		_fire = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.0045, 0.006), Vector2(0.005, 0.012), Vector2(0.003, 0.024), Vector2(0, 0.036)]), material, 8)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _fire
	many.instance_count = points.size()
	for i: int in points.size():
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), points[i]))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.visibility_range_end = 45.0
	parent.add_child(node)
	return node


## The soft light around a flame, for the few that matter most.
static func halo(parent: Node3D, at: Vector3, size := 0.3) -> MeshInstance3D:
	if _glow == null:
		var fade := GradientTexture2D.new()
		fade.gradient = Gradient.new()
		fade.gradient.set_color(0, Color(1.0, 0.68, 0.32, 0.42))
		fade.gradient.set_color(1, Color(1.0, 0.45, 0.15, 0.0))
		fade.fill = GradientTexture2D.FILL_RADIAL
		fade.fill_from = Vector2(0.5, 0.5)
		fade.fill_to = Vector2(0.98, 0.5)
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		material.billboard_keep_scale = true
		material.albedo_texture = fade
		var sheet := QuadMesh.new()
		sheet.size = Vector2.ONE
		sheet.material = material
		_glow = sheet
	var node := MeshInstance3D.new()
	node.mesh = _glow
	node.position = at
	node.scale = Vector3.ONE * size
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.visibility_range_end = 30.0
	parent.add_child(node)
	return node
