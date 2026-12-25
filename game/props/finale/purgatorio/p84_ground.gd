class_name P84Ground
## How high the dust of 84 lies, who lies in it and what grows there. tools/finale/land/p84.py writes it.

const FILE := "res://data/finale/p84_ground.json"

static var _made: P84Ground

var people: Array = []
var cypresses: Array = []
var growing: Dictionary = {}
var picture: Image ## The heights, for a shader.
var corner := Vector4.ZERO ## Where the picture lies: its corner, and how wide and deep it is.

var _west := 0.0
var _north := 0.0
var _step := 1.0
var _wide := 0
var _deep := 0
var _heights: PackedByteArray


static func of() -> P84Ground:
	if _made == null:
		_made = P84Ground.new()
	return _made


func _init() -> void:
	var data := Building.read_json(FILE)
	_west = data.west
	_north = data.north
	_step = data.step
	_wide = int(data.wide)
	_deep = int(data.deep)
	_heights = Marshalls.base64_to_raw(String(data.heights))
	people = data.people
	cypresses = data.cypresses
	growing = data.growing
	var high := PackedFloat32Array()
	high.resize(_wide * _deep)
	for i: int in high.size():
		high[i] = _at(i)
	picture = Image.create_from_data(_wide, _deep, false, Image.FORMAT_RF, high.to_byte_array())
	corner = Vector4(_west - _step / 2.0, _north - _step / 2.0, _wide * _step, _deep * _step)


func height(x: float, z: float) -> float:
	var u := clampf((x - _west) / _step, 0.0, _wide - 1.001)
	var v := clampf((z - _north) / _step, 0.0, _deep - 1.001)
	var i := int(u) + int(v) * _wide
	return lerpf(lerpf(_at(i), _at(i + 1), fposmod(u, 1.0)), lerpf(_at(i + _wide), _at(i + _wide + 1), fposmod(u, 1.0)), fposmod(v, 1.0))


func on(x: float, z: float, above := 0.0) -> Vector3:
	return Vector3(x, height(x, z) + above, z)


func _at(i: int) -> float:
	return _heights.decode_u16(i * 2) / 1000.0 - 1.0
