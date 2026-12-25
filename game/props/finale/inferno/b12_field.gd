class_name B12Field
## How high the mud of B12 is, and where snow lies on it. tools/finale/land/b12.py writes it.

const FILE := "res://data/finale/b12_ground.json"
const WATER := -0.09 ## Where the puddles stand. The same as in the land.

static var _made: B12Field

var west := 0.0
var north := 0.0
var step := 1.0
var wide := 0
var deep := 0
var texture: ImageTexture

var _heights: PackedByteArray
var _snow: PackedByteArray


static func of() -> B12Field:
	if _made == null:
		_made = B12Field.new()
	return _made


func _init() -> void:
	var data := Building.read_json(FILE)
	west = data.west
	north = data.north
	step = data.step
	wide = int(data.wide)
	deep = int(data.deep)
	_heights = Marshalls.base64_to_raw(String(data.heights))
	_snow = Marshalls.base64_to_raw(String(data.snow))
	var floats := PackedFloat32Array()
	floats.resize(wide * deep)
	for i: int in wide * deep:
		floats[i] = _heights.decode_u16(i * 2) / 1000.0 - 1.0
	texture = ImageTexture.create_from_image(Image.create_from_data(wide, deep, false, Image.FORMAT_RF, floats.to_byte_array()))


func height(x: float, z: float) -> float:
	var u := clampf((x - west) / step, 0.0, wide - 1.001)
	var v := clampf((z - north) / step, 0.0, deep - 1.001)
	var i := int(u) + int(v) * wide
	var a := lerpf(_at(i), _at(i + 1), fposmod(u, 1.0))
	var b := lerpf(_at(i + wide), _at(i + wide + 1), fposmod(u, 1.0))
	return lerpf(a, b, fposmod(v, 1.0))


## From 0 to 1.
func snow(x: float, z: float) -> float:
	var u := clampi(roundi((x - west) / step), 0, wide - 1)
	var v := clampi(roundi((z - north) / step), 0, deep - 1)
	return _snow[u + v * wide] / 255.0


## Tells a shader where the heights are.
func give(material: ShaderMaterial, base: float) -> void:
	material.set_shader_parameter(&"heights", texture)
	material.set_shader_parameter(&"field", Vector4(west, north, wide * step, deep * step))
	material.set_shader_parameter(&"base", base)


func _at(i: int) -> float:
	return _heights.decode_u16(i * 2) / 1000.0 - 1.0
