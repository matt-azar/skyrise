class_name P92Eagle
extends Node3D
## The eagle's feathers, and the six lights of its eye. tools/finale/land/p92_eagle.py makes the poses.

const SHADER := preload("res://game/props/finale/paradiso/p92_eagle.gdshader")
const DATA := "res://art/models/finale_p92/%s.res"
const HEAD := Vector3(-2.2, 80.0, -88.8) # Its eye with both wings spread, and how that moves until the wing lies on the page.
const LEANS := Vector3(-3.0, -8.0, 20.0)
const BROW: Array[Vector2] = [Vector2(-1.75, 0.95), Vector2(-1.1, 1.75), Vector2(0, 2.1), Vector2(1.1, 1.8), Vector2(1.85, 1.05)] ## From the beak outward: Trajan, Hezekiah, Constantine, William, Ripheus.

var lights: FinaleSouls
var _paint := ShaderMaterial.new()
var _flare: Array[float] = [0, 0, 0, 0, 0, 0]
var _feathers := MeshInstance3D.new()
var _shown := 0.0
var _pose := 0.0


func _ready() -> void:
	_paint.shader = SHADER
	_paint.set_shader_parameter(&"poses", P92Flock.picture("poses"))
	_paint.set_shader_parameter(&"deep", (load(DATA % "poses") as Image).get_height() / 18)
	_feathers.mesh = _mesh()
	_feathers.material_override = _paint
	_feathers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_feathers.custom_aabb = AABB(Vector3(-110, -10, -125), Vector3(220, 140, 140))
	_feathers.sorting_offset = -50.0 # Behind its own lights.
	add_child(_feathers)
	var places: Array[Vector3] = [Vector3.ZERO]
	for at: Vector2 in BROW:
		places.append(Vector3(at.x, at.y, 0.3))
	lights = FinaleSouls.crowd(places, Color("#ffe9c4"), 2.6)
	lights.value(&"drift", 0.0)
	lights.value(&"energy", 2.2)
	add_child(lights)
	lights.roam(Vector3.ZERO, 30.0)
	for i: int in 6:
		lights.put(i, places[i], 3.4 if i == 0 else 1.9)
	show_at(0.0, 0.0)


static func _mesh() -> ArrayMesh:
	var each := (load(DATA % "each") as Image).duplicate() as Image
	each.convert(Image.FORMAT_RGBAF)
	var numbers := each.get_data().to_float32_array()
	var corners := (load(DATA % "tris") as Image).get_data().to_float32_array()
	var points := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var colors := PackedColorArray()
	var most := 0
	var index := PackedInt32Array()
	for corner: float in corners:
		index.append(int(corner))
		most = maxi(most, int(corner))
	while index.size() > 3 and index[-1] == 0 and index[-2] == 0: # The end of the picture is empty.
		index.resize(index.size() - 1)
	index.resize(index.size() - index.size() % 3)
	for i: int in most + 1:
		var at := i * 8
		points.append(Vector3.ZERO)
		uv.append(Vector2(numbers[at], numbers[at + 1]))
		uv2.append(Vector2(numbers[at + 2], numbers[at + 3]))
		colors.append(Color(numbers[at + 4], numbers[at + 5], numbers[at + 6] * 0.5 + 0.5, minf(numbers[at + 7] / 40.0, 1.0)))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func show_at(pose: float, shown: float) -> void:
	_pose = pose
	_shown = shown
	_feathers.visible = shown > 0.0
	_paint.set_shader_parameter(&"pose", pose)
	_paint.set_shader_parameter(&"reveal", shown)
	lights.visible = shown > 0.3
	lights.value(&"shown", smoothstep(0.35, 0.7, shown))
	lights.position = eye()


## Where its eye is.
func eye() -> Vector3:
	var k := clampf((_pose - 9.0) / 8.0, 0.0, 1.0)
	var down := smoothstep(0.12, 1.0, k)
	return HEAD + LEANS * down + Vector3(0, 2.0 * sin(PI * clampf(k / 0.35, 0.0, 1.0)), 0)


func set_dusk(amount: float) -> void:
	_paint.set_shader_parameter(&"dusk", amount)


## One of the lights burns higher for a while: 0 is the pupil, 1 to 5 the brow.
func flare(which: int) -> void:
	_flare[which] = 1.0


func _process(delta: float) -> void:
	if _shown <= 0.3:
		return
	for i: int in 6:
		if _flare[i] > 0.0:
			_flare[i] = maxf(_flare[i] - delta * 0.16, 0.0)
			var up := smoothstep(0.0, 0.6, _flare[i]) * (1.0 + 0.25 * sin(_flare[i] * 60.0))
			lights.put(i, lights.places[i], (3.4 if i == 0 else 1.9) * (1.0 + 1.9 * up))
