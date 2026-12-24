class_name HauntedWeb
extends HauntedProp
## A cobweb across a corner. The origin is in the corner; it hangs to +X and
## down. `size` is how far it reaches.

@export var size := 0.6
@export var seed_number := 1.0
@export var spider := false

var _spider: Node3D


func _ready() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for spot: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		tool.set_uv(spot)
		tool.set_normal(Vector3(0, 0, 1))
		tool.add_vertex(Vector3(spot.x, -spot.y, 0.06 * spot.x * spot.y) * size)
	var silk := ShaderMaterial.new()
	silk.shader = preload("res://game/props/haunted/lab/web.gdshader")
	silk.set_shader_parameter(&"seed", seed_number)
	silk.set_shader_parameter(&"thick", 0.6 / size)
	var web := part(tool.commit(), Vector3.ZERO)
	web.material_override = silk
	web.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	web.visibility_range_end = 14.0
	if spider:
		_make_spider()


func _make_spider() -> void:
	_spider = pivot(Vector3(size * 0.35, -size * 0.35, 0.03))
	part(HauntedShapes.sphere(Vector3(0.022, 0.03, 0.018), Blocks.material("#1a1410 r0.5")), Vector3.ZERO, _spider)
	ball(0.007, Vector3(0, -0.018, 0.002), "#1a1410 r0.5", _spider)
	for side: float in [-1.0, 1.0]:
		for i: int in 4:
			var y := 0.008 - i * 0.008
			tube([Vector3(side * 0.006, y, 0), Vector3(side * 0.024, y + (1.5 - i) * 0.009 + 0.008, 0.012), Vector3(side * 0.036, y + (1.5 - i) * 0.018, 0)] as Array[Vector3], 0.0012, "#1a1410 r0.5", _spider)
	handle("Greet the spider", Vector3.ONE * 0.16, _spider.position, func(_by: Player) -> void:
		sound("haunted_lab_scurry", _spider.position, -22.0, 1.6)
		var there := Vector3(size * randf_range(0.12, 0.45), -size * randf_range(0.12, 0.45), 0.03)
		create_tween().tween_property(_spider, ^"position", there, 0.4)
		Captions.say(self, ["She waves four of them.", "She was here before the wine.", "She is weaving an M."][randi() % 3]))
