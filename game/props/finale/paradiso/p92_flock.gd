class_name P92Flock
extends MultiMeshInstance3D
## A flock of birds of light. They are in the air, in a word, on the page or on the eagle, or on their way
## from one to the other. All of it happens in p92_flock.gdshader; this only says where to.

enum { AIR, WORD_A, WORD_B, EAGLE, PAGE, LETTER }

const SHADER := preload("res://game/props/finale/paradiso/p92_flock.gdshader")
const DATA := "res://art/models/finale_p92/%s.res"
const ACROSS := 512

var deep := 24
var paint := ShaderMaterial.new()
var words := {}

static var _pictures: Dictionary[String, ImageTexture] = {}


static func picture(id: String) -> ImageTexture:
	if not _pictures.has(id):
		_pictures[id] = ImageTexture.create_from_image(load(DATA % id) as Image)
	return _pictures[id]


static func of(rows := 24) -> P92Flock:
	var made := P92Flock.new()
	made.deep = rows
	return made


func _ready() -> void:
	paint.shader = SHADER
	paint.set_shader_parameter(&"deep", 24) # Of one pose of the eagle.
	for id: Array in [[&"eagle", "birds"], [&"letter", "letter"], [&"rest", "rest"]]:
		paint.set_shader_parameter(id[0], picture(id[1]))
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _bird()
	multimesh.instance_count = ACROSS * deep
	for i: int in multimesh.instance_count:
		multimesh.set_instance_transform(i, Transform3D.IDENTITY)
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-110, -10, -120), Vector3(220, 130, 200))


## Two wings that meet in the middle.
static func _bird() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var points := PackedVector3Array()
	var places := PackedVector2Array()
	for x: float in [-1.0, 0.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			points.append(Vector3(x, 0, -z))
			places.append(Vector2(x * 0.5 + 0.5, 0.5 - z * 0.5))
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = places
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 1, 3, 2, 2, 3, 4, 3, 5, 4])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Puts a text in the sky, in one of the two places for words.
func spell(slot: int, text: String, font: Font, field: Vector2, middle: Vector3, free := 0.0) -> P92Letters:
	var letters := P92Letters.of(text, font, field, int(ACROSS * deep * (1.0 - free)))
	var texture := ImageTexture.create_from_image(letters.picture(ACROSS, deep, middle, text.hash(), free))
	words[slot] = texture
	paint.set_shader_parameter(&"word_a" if slot == WORD_A else &"word_b", texture)
	return letters


## How far they are on their way. `rate` is how much of it they do in a second.
func fly(from: int, to: int, progress: float, rate := 0.0, in_order := 0.0, through := 1.0, last := 2.0) -> void:
	paint.set_shader_parameter(&"from_kind", from)
	paint.set_shader_parameter(&"to_kind", to)
	paint.set_shader_parameter(&"progress", clampf(progress, 0.0, 1.0))
	paint.set_shader_parameter(&"rate", rate if progress > 0.0 and progress < 1.0 else 0.0)
	paint.set_shader_parameter(&"in_order", in_order)
	paint.set_shader_parameter(&"through", through)
	paint.set_shader_parameter(&"last_from", last)


func value(id: StringName, to: Variant) -> void:
	paint.set_shader_parameter(id, to)
