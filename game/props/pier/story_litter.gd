extends Prop
## Old tickets, leaflets and dry leaves that the draft swept into a corner. One draw.

const SIZES: Array[float] = [0.09, 0.1, 0.2, 0.13, 0.12, 0.15, 0.17, 0.11]

@export var wide := 1.0
@export var deep := 1.0
@export var count := 20
@export var scatter := 1

static var _paint: ShaderMaterial


func _ready() -> void:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = load("res://game/props/pier/story_litter.gdshader")
		_paint.set_shader_parameter(&"sheet", load("res://art/textures/pier_story/litter.webp"))
	var dice := RandomNumberGenerator.new()
	dice.seed = scatter * 977 + 5
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	plane.subdivide_width = 3
	plane.subdivide_depth = 3
	plane.material = _paint
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = plane
	many.instance_count = count
	for i: int in count:
		var kind := dice.randi() % 8
		if kind in [2, 6, 7] and dice.randf() < 0.5: # Fewer big ones
			kind = [0, 3, 5][dice.randi() % 3]
		var out := Vector2(dice.randfn(0.0, 0.24), dice.randfn(0.0, 0.24)).clampf(-0.5, 0.5)
		var size := SIZES[kind] * dice.randf_range(0.8, 1.15)
		var turn := Basis(Vector3.UP, dice.randf() * TAU) * Basis(Vector3.RIGHT, dice.randfn(0.0, 0.07)) * Basis(Vector3.BACK, dice.randfn(0.0, 0.07))
		many.set_instance_transform(i, Transform3D(turn.scaled_local(Vector3(size, size, size)), Vector3(out.x * wide, 0.004 + i * 0.0006, out.y * deep)))
		many.set_instance_custom_data(i, Color((kind + 0.5) / 8.0, dice.randf_range(0.0, 0.1) if kind < 3 else dice.randf_range(0.03, 0.22), dice.randf_range(0.65, 1.0), 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.visibility_range_end = 24.0
	add_child(node)
