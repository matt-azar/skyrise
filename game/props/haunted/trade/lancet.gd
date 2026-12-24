extends Prop
## A window of leaded glass that the dusk shines through, onto the floor too.

const FOLDER := "res://art/textures/haunted_trade/"
const SIZE := Vector2(0.9, 2.1)

@export var pane := "lily"


func _ready() -> void:
	var outline := PackedVector2Array([Vector2(-0.45, 0), Vector2(0.45, 0)])
	var rise := SIZE.y * 0.24
	for i: int in 25:
		var x := 1.0 - i / 12.0
		var reach := absf(x)
		outline.append(Vector2(x * 0.45, SIZE.y - rise * (1.0 - sqrt(maxf(0.0, 1.0 - pow((reach + 1.0) / 2.0, 2.0))) / sqrt(0.75))))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.BACK)
	var order := Geometry2D.triangulate_polygon(outline)
	for index: int in order:
		tool.set_uv(Vector2(outline[index].x / SIZE.x + 0.5, 1.0 - outline[index].y / SIZE.y))
		tool.add_vertex(Vector3(outline[index].x, outline[index].y, 0))
	var glass := StandardMaterial3D.new()
	var picture := load(FOLDER + pane + ".webp") as Texture2D
	glass.albedo_texture = picture
	glass.albedo_color = Color(0.35, 0.35, 0.35)
	glass.emission_enabled = true
	glass.emission_texture = picture
	glass.emission_energy_multiplier = 0.75
	glass.roughness = 0.25
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(glass)
	part(tool.commit(), Vector3(0, 0, 0.085))
	for y: float in [0.5, 1.02, 1.55]: # Saddle bars.
		box(Vector3(SIZE.x, 0.012, 0.012), Vector3(0, y, 0.094), "haunted_iron")
	var pool := PlaneMesh.new()
	pool.size = Vector2(1.0, 1.9)
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	light.albedo_texture = load(FOLDER + pane + "_light.webp") as Texture2D
	light.albedo_color = Color(0.16, 0.16, 0.16)
	pool.material = light
	var fallen := part(pool, Vector3(0, 0.017 - position.y, 3.05))
	fallen.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	fallen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
