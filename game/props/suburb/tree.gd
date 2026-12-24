class_name SuburbTree
extends Prop
## A tree or a hedge made of cut leaves on wires. Every tree here is the same
## tree, turned to a different side.

@export var tall := 3.9
@export var hedge := Vector3.ZERO ## Its size, instead of a tree.
@export var potted := false

static var _made: Dictionary[String, ArrayMesh] = {}
static var _leaf: StandardMaterial3D


func _ready() -> void:
	var key := "%s %s" % [tall, hedge]
	if not _made.has(key):
		_made[key] = _build_hedge() if hedge != Vector3.ZERO else _build_crown()
	var leaves := part(_made[key], Vector3.ZERO)
	leaves.name = "Leaves"
	if hedge != Vector3.ZERO:
		box(hedge * Vector3(0.86, 0.9, 0.8), Vector3(0, hedge.y * 0.45, 0), "#263a1c r1")
		return
	tube([Vector3(0, 0, 0), Vector3(0.02, tall * 0.3, 0.01), Vector3(-0.02, tall * 0.62, 0)], 0.055, "#6a5341 r0.9")
	for i: int in 5:
		var a := TAU * i / 5.0
		tube([Vector3(0, tall * (0.38 + 0.03 * i), 0), Vector3(cos(a), 0, sin(a)) * tall * 0.17 + Vector3(0, tall * 0.62, 0)], 0.022, "#6a5341 r0.9")
	# It stands on a cross of boards, with the turf laid up to it.
	cylinder(0.2, 0.02, Vector3(0, 0.02, 0), "#3a2c20 r1")


static func _leaf_material() -> StandardMaterial3D:
	if _leaf == null:
		_leaf = StandardMaterial3D.new()
		_leaf.albedo_texture = load("res://art/textures/suburb_leaves/leaves.webp") as Texture2D
		_leaf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_leaf.alpha_scissor_threshold = 0.45
		_leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
		_leaf.vertex_color_use_as_albedo = true
		_leaf.roughness = 0.85
		_leaf.metallic_specular = 0.15
		_leaf.backlight_enabled = true
		_leaf.backlight = Color(0.22, 0.3, 0.1)
	return _leaf


func _build_crown() -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var tool := _start()
	var middle := Vector3(0, tall * 0.68, 0)
	var size := Vector3(0.27, 0.33, 0.27) * tall
	for i: int in 330:
		var y := 1.0 - 2.0 * (i + 0.5) / 330.0
		var a := i * 2.39996
		var way := Vector3(sqrt(1.0 - y * y) * cos(a), y, sqrt(1.0 - y * y) * sin(a))
		var deep := dice.randf_range(0.72, 1.0) if i % 4 != 0 else 0.5
		var lumps := 1.0 + 0.1 * sin(way.x * 7.0 + 1.0) * cos(way.y * 6.0) + 0.06 * sin(way.z * 11.0)
		_card(tool, middle + way * size * deep * lumps, way, dice, 0.36 * tall / 3.9 * dice.randf_range(0.85, 1.25), lerpf(0.42, 1.0, deep) * lerpf(0.72, 1.08, y * 0.5 + 0.5))
	return tool.commit()


func _build_hedge() -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 13
	var tool := _start()
	var half := hedge / 2.0
	var area := hedge.x * hedge.y * 2.0 + hedge.z * hedge.y * 2.0 + hedge.x * hedge.z
	for i: int in int(area * 26.0):
		var pick := dice.randf() * area
		var way := Vector3.UP
		if pick < hedge.x * hedge.y * 2.0:
			way = Vector3(0, 0, 1 if i % 2 == 0 else -1)
		elif pick < area - hedge.x * hedge.z:
			way = Vector3(1 if i % 2 == 0 else -1, 0, 0)
		var at := Vector3(dice.randf_range(-half.x, half.x), dice.randf_range(-half.y, half.y), dice.randf_range(-half.z, half.z))
		var axis := way.abs().max_axis_index()
		at[axis] = way[axis] * half[axis] * 0.94
		_card(tool, at + Vector3(0, half.y, 0), way, dice, dice.randf_range(0.17, 0.25), lerpf(0.55, 1.05, (at.y + half.y) / hedge.y))
	return tool.commit()


func _start() -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_leaf_material())
	return tool


## One picture of leaves, facing mostly outward but lit as part of the whole.
func _card(tool: SurfaceTool, at: Vector3, way: Vector3, dice: RandomNumberGenerator, size: float, shade: float) -> void:
	var facing := (way + Vector3(dice.randf_range(-0.7, 0.7), dice.randf_range(-0.3, 0.8), dice.randf_range(-0.7, 0.7))).normalized()
	var across := facing.cross(Vector3.UP if absf(facing.y) < 0.9 else Vector3.RIGHT).normalized().rotated(facing, dice.randf() * TAU)
	var up := across.cross(facing)
	var corners: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	tool.set_color(Color(shade, shade, shade * 0.95))
	tool.set_normal((way + Vector3.UP * 0.25).normalized())
	for k: int in [0, 1, 2, 0, 2, 3]:
		tool.set_uv(corners[k] * 0.5 + Vector2(0.5, 0.5))
		tool.add_vertex(at + (across * corners[k].x + up * corners[k].y) * size)
