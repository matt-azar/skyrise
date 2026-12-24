class_name Office80Keys
extends MultiMeshInstance3D
## The keys of a 1980s machine: any number of keycaps in one draw call. Each has
## words from art/office80/key_legends.png and goes down when pressed.

## In the order tools/office80/key_art.py draws them. Longer names have no picture.
const LEGENDS: PackedStringArray = [
	"1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=", "back", "tab",
	"q", "w", "e", "r", "t", "y", "u", "i", "o", "p", "[", "]", "lock",
	"a", "s", "d", "f", "g", "h", "j", "k", "l", ";", "'", "return", "shift",
	"z", "x", "c", "v", "b", "n", "m", ",", ".", "/", "correct",
	"n0", "n1", "n2", "n3", "n4", "n5", "n6", "n7", "n8", "n9", "n00", "point",
	"plus", "minus", "times", "over", "percent", "equals", "clear", "total", "feed", "start", "lighter", "darker",
]
const SPRING := 26.0

var travel := 0.004
var _ids: PackedStringArray = []
var _homes: Array[Transform3D] = []
var _colors: PackedColorArray = []
var _facts: PackedColorArray = []
var _down: PackedFloat32Array = []
var _held: Dictionary[int, bool] = {}

static var _cap: ArrayMesh
static var _look: ShaderMaterial


## `at` is the middle of the key's foot. `size` is its width, height and depth,
## and `unit` how big the square with the words is.
func add_key(id: String, at: Vector3, size: Vector3, color: Color, unit: float, tilt := 0.0) -> void:
	_ids.append(id)
	_homes.append(Transform3D(Basis(Vector3.RIGHT, tilt) * Basis.from_scale(size), at))
	_colors.append(color.srgb_to_linear())
	_facts.append(Color(LEGENDS.find(id), size.x / unit, size.z / unit, 0))
	_down.append(0.0)


## Call once all keys are added.
func build() -> void:
	if _cap == null:
		_cap = _keycap()
		_look = ShaderMaterial.new()
		_look.shader = load("res://game/props/office80/keys.gdshader") as Shader
		_look.set_shader_parameter(&"legends", load("res://art/office80/key_legends.png"))
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = _cap
	multimesh.instance_count = _ids.size()
	for i: int in _ids.size():
		multimesh.set_instance_transform(i, _homes[i])
		multimesh.set_instance_color(i, _colors[i])
		multimesh.set_instance_custom_data(i, _facts[i])
	material_override = _look
	gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	set_process(false)


## Pushes a key down. It springs back, or stays while `hold` until `let_go`.
func press(id: String, hold := false) -> void:
	for i: int in _ids.size():
		if _ids[i] == id:
			_down[i] = 1.0
			if hold:
				_held[i] = true
	set_process(true)


func let_go(id := "") -> void:
	for i: int in _held.keys():
		if id.is_empty() or _ids[i] == id:
			_held.erase(i)
	set_process(true)


func depth_of(id: String) -> float:
	return _down[_ids.find(id)]


func _process(delta: float) -> void:
	var moving := false
	for i: int in _ids.size():
		if _down[i] <= 0.0:
			continue
		var home := _homes[i]
		multimesh.set_instance_transform(i, Transform3D(home.basis, home.origin - home.basis.y.normalized() * travel * _down[i]))
		if not _held.has(i):
			moving = true
			_down[i] = maxf(0.0, _down[i] - (0.12 + _down[i]) * SPRING * 0.5 * delta)
			if _down[i] == 0.0:
				multimesh.set_instance_transform(i, home)
	if not moving:
		set_process(false)


## One unit across and one tall, narrower and dished at the top.
static func _keycap() -> ArrayMesh:
	const AROUND := 20
	var rings: Array[Vector3] = [ # Half width, corner sharpness, height.
		Vector3(0.49, 5, 0), Vector3(0.47, 5, 0.5), Vector3(0.43, 5, 0.9), Vector3(0.405, 4.5, 0.985),
		Vector3(0.37, 4, 1.0), Vector3(0.2, 2.6, 0.94), Vector3(0.0, 2, 0.92),
	]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring: Vector3 in rings:
		for i: int in AROUND:
			var angle := TAU * (i + 0.5) / AROUND
			var way := Vector2(cos(angle), sin(angle))
			var far := ring.x / pow(pow(absf(way.x), ring.y) + pow(absf(way.y), ring.y), 1.0 / ring.y)
			tool.add_vertex(Vector3(way.x * far, ring.z, way.y * far))
	for r: int in rings.size() - 1:
		for i: int in AROUND:
			var a := r * AROUND + i
			var b := r * AROUND + (i + 1) % AROUND
			for index: int in [a, b, a + AROUND, b, b + AROUND, a + AROUND]:
				tool.add_index(index)
	tool.generate_normals()
	return tool.commit()
