class_name P92Book
extends Prop
## What is still on 92: the sky, the leaves that stand in the gutter and the curled ones under the page.
## `dusk()` turns the silver sky to lapis, and with it everything that mirrors it.

const FOLDER := "res://game/props/finale/paradiso/"
const HEAVEN := preload("res://game/props/finale/paradiso/p92_heaven.gdshader")
const LEAF := preload("res://game/props/finale/paradiso/p92_leaf.gdshader")
const GOLD := preload("res://game/props/finale/paradiso/p92_gold.gdshader")
const MAPS := "res://art/textures/finale_p92/%s.png"
const MARBLE := "res://art/textures/hotel_marble_white/%s.jpg"
const DAY := {"key_a": [Color("#fff1d8"), 1.65], "key_b": [Color("#ffe6b8"), 0.35], "above": [Color("#a9bcf2"), 0.60], "below": [Color("#2f469c"), 0.40]}
const NIGHT := {"key_a": [Color("#c9d4ff"), 0.55], "key_b": [Color("#ffd592"), 1.5], "above": [Color("#7f93d6"), 0.42], "below": [Color("#24367c"), 0.36]}

var page: ShaderMaterial

var _dark := 0.0
var _mirrors: Array[ShaderMaterial] = [] ## Everything that shows the sky.


static func of(node: Node) -> P92Book:
	return node.get_tree().get_first_node_in_group(&"p92_book") as P92Book


func _ready() -> void:
	add_to_group(&"p92_book")
	var ground := FinaleGround.of(self)
	page = ground.material_of("p92_page")
	page.set_shader_parameter(&"page_map", load(MAPS % "page"))
	for model: String in ["p92_page", "p92_gold", "p92_silver"]:
		_mirrors.append(ground.material_of(model))
	_sky()
	_leaves()
	add_child(FinaleMotes.new())


func _sky() -> void:
	var ball := SphereMesh.new()
	ball.radius = 1500.0
	ball.height = 3000.0
	ball.radial_segments = 48
	ball.rings = 24
	var sky := part(ball, Vector3.ZERO)
	var paint := ShaderMaterial.new()
	paint.shader = HEAVEN
	paint.set_shader_parameter(&"clouds", load(MARBLE % "color"))
	paint.render_priority = -100
	sky.material_override = paint
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sky.extra_cull_margin = 16000.0
	_mirrors.append(paint)


func _leaves() -> void:
	var made := (load(FinaleGround.LAND % "p92_leaves") as PackedScene).instantiate()
	for piece: Node in made.get_children():
		var leaf := part((piece as MeshInstance3D).mesh, Vector3.ZERO)
		var paint := ShaderMaterial.new()
		paint.shader = LEAF
		var which := String(piece.name)
		paint.set_shader_parameter(&"painting", load(MAPS % ("spheres" if which == "leaf_0" else "verses")))
		paint.set_shader_parameter(&"clouds", load(MARBLE % "color"))
		if which != "leaf_0":
			paint.set_shader_parameter(&"scale", Vector2(-1.0, 1.0)) # Their front is the side whose U runs backward.
			paint.set_shader_parameter(&"move", Vector2(0.0, which.right(1).to_int() * 0.031))
		leaf.material_override = paint
		leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mirrors.append(paint)
	made.free()
	# Deep in the gutter it is only lapis.
	var deep := BoxMesh.new()
	deep.size = Vector3(26, 0.2, 170)
	var shade := StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.albedo_color = Color("#101b3f")
	deep.material = shade
	part(deep, Vector3(-58, -11, 0))


## Gold or silver for something of this level's own.
func metal(tint: Color, seen := Vector2.ONE, second := Color(0.012, 0.03, 0.15)) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = GOLD
	paint.set_shader_parameter(&"rock_color", load(MARBLE % "color"))
	paint.set_shader_parameter(&"rock_normal", load(MARBLE % "normal"))
	paint.set_shader_parameter(&"tint", tint)
	paint.set_shader_parameter(&"second_tint", second)
	paint.set_shader_parameter(&"seen", seen)
	mirror(paint)
	return paint


## Has a material follow the sky.
func mirror(paint: ShaderMaterial) -> void:
	paint.set_shader_parameter(&"dusk", _dark)
	_mirrors.append(paint)


## From 0, silver day, to 1, lapis.
func dusk(amount: float) -> void:
	_dark = amount
	for paint: ShaderMaterial in _mirrors:
		paint.set_shader_parameter(&"dusk", amount)
	var ground := FinaleGround.of(self)
	for which: String in DAY:
		var day: Array = DAY[which]
		var night: Array = NIGHT[which]
		ground.shine(which, (day[0] as Color).lerp(night[0], amount), lerpf(day[1], night[1], amount))
	ground.air.fog_light_color = Color("#c4d0ea").lerp(Color("#22306a"), amount)
	ground.air.fog_light_energy = lerpf(0.8, 0.5, amount)
