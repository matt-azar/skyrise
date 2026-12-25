class_name B12Weather
extends Node3D
## The rain of the third circle, "eternal, maledict, and cold, and heavy", with the hail and snow
## on its west side, the puddles, and the light behind it all. Shaders do all of it.

const FOLDER := "res://game/props/finale/inferno/%s.gdshader"
const LAND := preload("res://game/props/finale/inferno/b12_land.gdshader")
const STONE := preload("res://game/props/finale/inferno/b12_stone.gdshader")
const RAIN := preload("res://game/props/finale/inferno/b12_rain.gdshader")
const SHEET := preload("res://game/props/finale/inferno/b12_sheet.gdshader")
const SPLASH := preload("res://game/props/finale/inferno/b12_splash.gdshader")
const FALL := preload("res://game/props/finale/inferno/b12_fall.gdshader")
const DRIP := preload("res://game/props/finale/inferno/b12_drip.gdshader")
const GLOW := preload("res://game/props/finale/inferno/b12_glow.gdshader")
const WATER := preload("res://game/props/finale/inferno/b12_water.gdshader")
const SHEETS: Array[float] = [17.0, 9.5, 2.0, -5.0, -9.0, -13.5, -26.0, -42.0]
const EVERYWHERE := AABB(Vector3(-30, -3, -60), Vector3(60, 25, 100))
## x, z, how high it falls from and how much water.
const DRIPS: Array[Vector4] = [Vector4(-3.1, 13.4, 4.8, 0.6), Vector4(2.9, 6.0, 6.0, 0.9), Vector4(-5.4, 4.2, 6.4, 0.6), Vector4(-1.7, -2.4, 7.2, 0.7), Vector4(6.4, -4.2, 7.8, 1.0), Vector4(-7.4, -5.6, 8.4, 0.9),
	Vector4(7.6, 8.5, 5.6, 0.8), Vector4(-11.0, 0.0, 6.8, 0.9), Vector4(8.4, -10.6, 11.0, 0.9), Vector4(-9.3, -12.6, 11.6, 1.1), Vector4(1.4, 19.6, 4.3, 0.5), Vector4(3.4, -41.0, 14.0, 1.2)]

var water: ShaderMaterial

var _dice := RandomNumberGenerator.new()
var _glow: ShaderMaterial


func set_up() -> void:
	_dice.seed = 12
	var field := B12Field.of()
	var base := global_position.y
	_wet_the_land(base)
	_many(_quad(), 2600, RAIN, EVERYWHERE)
	field.give(_many(_quad(), 480, SPLASH, EVERYWHERE), base)
	for hail: bool in [false, true]:
		var falls := _many(_quad(), 420 if hail else 1100, FALL, EVERYWHERE)
		field.give(falls, base)
		falls.set_shader_parameter(&"hail", hail)
		falls.set_shader_parameter(&"area", Vector4(-18, -14, 14.5, 32))
	_drip()
	_hang_sheets()
	_shine()
	water = ShaderMaterial.new()
	water.shader = WATER
	field.give(water, base)
	var plane := PlaneMesh.new()
	plane.size = Vector2(38, 44)
	_show(plane, water, Vector3(0, B12Field.WATER, 0))
	_lay_hail()


## How bright the light at the far end is.
func glow(strength: float) -> void:
	_glow.set_shader_parameter(&"strength", strength)


## For people: stone that the rain has pitted, with mud in its hollows.
static func flesh(color: Color, base: float, muddy := 0.9) -> ShaderMaterial:
	var material := stone(color, base, muddy)
	FinaleFigures.carve(material, {&"carved": 1.0, &"mud": Color(0.105, 0.058, 0.03), &"marks": 1.0, &"pits": 1.0, &"wear": 1.0, &"grime": 0.95, &"dust": Color(0.13, 0.09, 0.055, 0.5)})
	return material


static func stone(color: Color, base: float, muddy := 0.9) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = STONE
	material.set_shader_parameter(&"color", color)
	material.set_shader_parameter(&"muddy", muddy)
	material.set_shader_parameter(&"ground", base)
	return material


func _wet_the_land(base: float) -> void:
	var ground := FinaleGround.of(self)
	for model: String in ["b12", "b12_mud"]:
		var material := ground.material_of(model)
		material.shader = LAND
		material.set_shader_parameter(&"water", base + B12Field.WATER)
		material.set_shader_parameter(&"pits", 1.0 if model == "b12_mud" else 0.0)


## Many of one small shape. Each has four numbers from 0 to 1 of its own.
func _many(mesh: Mesh, count: int, shader: Shader, reach: AABB) -> ShaderMaterial:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = count
	for i: int in count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(_dice.randf(), _dice.randf(), _dice.randf(), _dice.randf()))
	many.custom_aabb = reach
	var material := ShaderMaterial.new()
	material.shader = shader
	_show_many(many, material)
	return material


func _show_many(many: MultiMesh, material: Material) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _show(mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _quad() -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	return quad


func _hang_sheets() -> void:
	for i: int in SHEETS.size():
		var quad := QuadMesh.new()
		quad.size = Vector2(48, 19)
		var material := ShaderMaterial.new()
		material.shader = SHEET
		material.set_shader_parameter(&"seed", i + 1.0)
		material.render_priority = i - SHEETS.size() # The farthest first.
		_show(quad, material, Vector3(0, 9.0, SHEETS[i])).sorting_offset = 0.0


func _shine() -> void:
	_glow = ShaderMaterial.new()
	_glow.shader = GLOW
	_glow.render_priority = -20
	var quad := QuadMesh.new()
	quad.size = Vector2(50, 32)
	_show(quad, _glow, Vector3(0, 11.0, -54.5))


func _drip() -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = _quad()
	many.instance_count = DRIPS.size()
	for i: int in DRIPS.size():
		var at := DRIPS[i]
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(at.x, maxf(B12Field.of().height(at.x, at.y), B12Field.WATER), at.y)))
		many.set_instance_custom_data(i, Color(at.z, i / 12.0, at.w, 0))
	many.custom_aabb = EVERYWHERE
	var material := ShaderMaterial.new()
	material.shader = DRIP
	_show_many(many, material)


## Hailstones where the snow is, most of them near the way.
func _lay_hail() -> void:
	var field := B12Field.of()
	var places: Array[Transform3D] = []
	for i: int in 9000:
		var x := _dice.randf_range(-17, 14)
		var z := _dice.randf_range(-16, 26)
		if field.snow(x, z) < 0.35 + 0.4 * _dice.randf() or _dice.randf() < absf(x) * 0.045:
			continue
		var size := 0.018 + 0.05 * pow(_dice.randf(), 4.0)
		places.append(Transform3D(Basis.from_euler(Vector3(_dice.randf() * 6.0, _dice.randf() * 6.0, 0)).scaled(Vector3(1.0, 0.8, 1.1) * size), Vector3(x, field.height(x, z) + size * 0.5, z)))
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 7
	ball.rings = 3
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = ball
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
		many.set_instance_color(i, Color.WHITE)
	var ice := stone(Color("#a89a80"), global_position.y, 0.2)
	ice.set_shader_parameter(&"seen", Vector2(0.6, 0.6))
	_show_many(many, ice)
