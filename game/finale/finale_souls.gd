class_name FinaleSouls
extends MultiMeshInstance3D
## The blessed of Paradiso, who are lights. Draws any number at once.
##
##   var souls := FinaleSouls.crowd(places, Color("#ffe2a8"), 0.5)
##   add_child(souls)
##   souls.put(3, Vector3(0, 2, 0))    # A script can move, color and dim each.
##   souls.value(&"energy", 2.0)       # Or all of them: the values are in finale_soul.gdshader.
##
## `size` is how far a light's halo reaches, in meters. The core is about a tenth of that.

const LIGHT := preload("res://game/finale/finale_soul.gdshader")

var places: Array[Vector3] = []
var sizes: Array[float] = []

var _paint := ShaderMaterial.new()


static func crowd(at: Array[Vector3], color: Color, size := 0.5, seed_ := 1) -> FinaleSouls:
	var made := FinaleSouls.new()
	made._make(at, color, size, seed_)
	return made


static func one(at: Vector3, color: Color, size := 0.6) -> FinaleSouls:
	return crowd([at] as Array[Vector3], color, size)


func _make(at: Array[Vector3], color: Color, size: float, seed_: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_
	_paint.shader = LIGHT
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = at.size()
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	places = at.duplicate()
	for i: int in at.size():
		sizes.append(size * dice.randf_range(0.8, 1.25) if at.size() > 1 else size)
		put(i, at[i])
		tint(i, color)
		multimesh.set_instance_custom_data(i, Color(dice.randf(), 0, 0))
	_reach()


func put(i: int, at: Vector3, size := -1.0) -> void:
	places[i] = at
	if size >= 0.0:
		sizes[i] = size
	multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(sizes[i], 0.0001)), at))


## `bright` is from 0 to 1.
func tint(i: int, color: Color, bright := 1.0) -> void:
	multimesh.set_instance_color(i, Color(color, bright))


func value(id: StringName, to: Variant) -> void:
	_paint.set_shader_parameter(id, to)


## Say how far they will ever move from the middle, or some vanish at the edge of the view.
func roam(from: Vector3, far: float) -> void:
	custom_aabb = AABB(from - Vector3.ONE * far, Vector3.ONE * far * 2.0)


func _reach() -> void:
	if places.is_empty():
		return
	var box := AABB(places[0], Vector3.ZERO)
	for at: Vector3 in places:
		box = box.expand(at)
	custom_aabb = box.grow(3.0)
