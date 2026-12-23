class_name MuseumRelief
extends MeshInstance3D
## A block of rock with a fossil in it, cleared a little at a time.
##
## The fossil comes from pictures of a real scan. What is left to clear is a
## small grid of bytes: rock, dust, scratches and loose chips.

enum Tool { PICK, BRUSH, AIR }

const GRID := Vector2i(256, 192)
const SIZE := Vector2(0.36, 0.27)
const DEPTH := 0.035
const FOLDER := "res://art/textures/museum_blocks/"
const SCALE := 1.12 # How far full rock stands above the highest bone.
## How far each tool reaches, in grid cells.
const REACH: Dictionary[Tool, int] = { Tool.PICK: 8, Tool.BRUSH: 20, Tool.AIR: 30 }
const GOAL := 0.92

static var _shape: ArrayMesh

var id := ""
var scratched := 0.0

var _left := PackedByteArray()
var _bone := PackedByteArray()
var _wanted := PackedInt32Array()
var _picture: ImageTexture


func _init(new_id: String, rock: Color) -> void:
	id = new_id
	if _shape == null:
		_shape = _make_shape()
	mesh = _shape
	gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	custom_aabb = AABB(Vector3(-0.2, -0.05, -0.16), Vector3(0.4, 0.1, 0.32))
	var small := (load(FOLDER + id + "_relief.png") as Texture2D).get_image()
	small.convert(Image.FORMAT_RGB8)
	small.resize(GRID.x, GRID.y, Image.INTERPOLATE_BILINEAR)
	var bytes := small.get_data()
	_bone.resize(GRID.x * GRID.y)
	for i: int in _bone.size():
		_bone[i] = bytes[i * 3]
	for y: int in range(0, GRID.y, 2):
		for x: int in range(0, GRID.x, 2):
			var i := y * GRID.x + x
			if bytes[i * 3 + 1] > 127:
				_wanted.append(i)
	_left.resize(GRID.x * GRID.y * 4)
	for i: int in GRID.x * GRID.y:
		_left[i * 4] = 255
	_picture = ImageTexture.create_from_image(_image())
	var material := ShaderMaterial.new()
	material.shader = load("res://game/props/museum/lab/relief.gdshader") as Shader
	for part: String in ["color", "normal"]:
		material.set_shader_parameter("fossil_" + part, load(FOLDER + id + "_" + part + ".jpg"))
	material.set_shader_parameter("relief", load(FOLDER + id + "_relief.png"))
	material.set_shader_parameter("work", _picture)
	material.set_shader_parameter("rock", rock)
	material.set_shader_parameter("shift", float(id.hash() % 97) * 0.13)
	material.set_shader_parameter("size", SIZE)
	material.set_shader_parameter("depth", DEPTH)
	material_override = material


## Works one spot for a moment. `at` runs from 0 to 1 across the block. Returns
## how much rock came away, and "touched" if the pick met bare fossil.
func work(tool_used: Tool, at: Vector2, seconds: float) -> Dictionary:
	var middle := Vector2i((at * Vector2(GRID)).floor())
	var reach: int = REACH[tool_used]
	var rock := 0
	var touched := false
	for y: int in range(maxi(middle.y - reach, 0), mini(middle.y + reach + 1, GRID.y)):
		for x: int in range(maxi(middle.x - reach, 0), mini(middle.x + reach + 1, GRID.x)):
			var away := float((x - middle.x) * (x - middle.x) + (y - middle.y) * (y - middle.y)) / (reach * reach)
			if away >= 1.0:
				continue
			var strength := (1.0 - away) * seconds
			var i := y * GRID.x + x
			var bone := _bone[i]
			var bare := _is_bare(i)
			match tool_used:
				Tool.PICK:
					if bare:
						if away < 0.06 and _left[i * 4 + 1] < 200:
							touched = true
							_left[i * 4 + 2] = mini(255, _left[i * 4 + 2] + int(strength * 280.0))
						continue
					# Rock breaks unevenly, and chips lying on it soften each blow.
					var grain := 0.45 + 1.1 * float((x * 73 + y * 151 + (x * y) % 17 * 29) % 64) / 64.0
					var blow := strength * 1150.0 * grain * (1.0 - _left[i * 4 + 3] / 380.0)
					var before := _left[i * 4]
					_left[i * 4] = maxi(maxi(int(bone / SCALE) - 7, 0), before - int(blow))
					var gone := before - _left[i * 4]
					rock += gone
					_left[i * 4 + 3] = mini(255, _left[i * 4 + 3] + int(gone * 0.4))
					_left[i * 4 + 1] = mini(255, _left[i * 4 + 1] + int(gone * 0.9))
				Tool.BRUSH:
					_left[i * 4 + 1] = maxi(0, _left[i * 4 + 1] - int(strength * 900.0))
					if _left[i * 4 + 3] > 90: # Dragging grit over it leaves marks.
						_left[i * 4 + 3] = maxi(0, _left[i * 4 + 3] - int(strength * 160.0))
						if bare and (x * 7 + y * 3) % 11 == 0:
							_left[i * 4 + 2] = mini(255, _left[i * 4 + 2] + int(strength * 120.0))
					if not bare and _left[i * 4] * SCALE - bone < 30.0:
						_left[i * 4] = maxi(maxi(int(bone / SCALE) - 7, 0), _left[i * 4] - maxi(1, int(strength * 160.0)))
				Tool.AIR:
					_left[i * 4 + 3] = maxi(0, _left[i * 4 + 3] - int(strength * 1500.0) - 1)
					_left[i * 4 + 1] = maxi(0, _left[i * 4 + 1] - int(strength * 220.0))
	if touched:
		scratched += seconds
	_picture.update(_image())
	return {"rock": rock, "touched": touched, "chips": _left[_index(middle) * 4 + 3]}


## How much of the fossil is bare and clean, from 0 to 1.
func progress() -> float:
	var clean := 0
	for i: int in _wanted:
		if _is_bare(i) and _left[i * 4 + 1] < 110 and _left[i * 4 + 3] < 130:
			clean += 1
	return float(clean) / _wanted.size()


## Clears away everything that is left. `part` runs from 0 to 1.
func clear(part: float) -> void:
	for i: int in GRID.x * GRID.y:
		_left[i * 4] = mini(_left[i * 4], int(maxf(_bone[i] / SCALE - 7.0, 0.0) + (1.0 - part) * 255.0))
		_left[i * 4 + 1] = mini(_left[i * 4 + 1], int((1.0 - part) * 255.0))
		_left[i * 4 + 3] = mini(_left[i * 4 + 3], int((1.0 - part) * 255.0))
	_picture.update(_image())


func capture() -> String:
	var rough := _left.duplicate()
	for i: int in rough.size():
		rough[i] = rough[i] & 0xf0 # Close enough, and much smaller.
	return Marshalls.raw_to_base64(rough.compress(FileAccess.COMPRESSION_ZSTD))


func restore(saved: String) -> void:
	var bytes := Marshalls.base64_to_raw(saved).decompress(GRID.x * GRID.y * 4, FileAccess.COMPRESSION_ZSTD)
	if bytes.size() == _left.size():
		_left = bytes
		_picture.update(_image())


func _is_bare(i: int) -> bool:
	return _left[i * 4] * SCALE <= maxf(_bone[i], 3.0)


func _index(cell: Vector2i) -> int:
	return clampi(cell.y, 0, GRID.y - 1) * GRID.x + clampi(cell.x, 0, GRID.x - 1)


func _image() -> Image:
	return Image.create_from_data(GRID.x, GRID.y, false, Image.FORMAT_RGBA8, _left)


## A grid the shader raises into rock, with a skirt around it for the sides.
static func _make_shape() -> ArrayMesh:
	const CELLS := Vector2i(132, 99)
	var points := PackedVector3Array()
	var places := PackedVector2Array()
	var colors := PackedColorArray()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for y: int in range(-1, CELLS.y + 2):
		for x: int in range(-1, CELLS.x + 2):
			var skirt := x < 0 or y < 0 or x > CELLS.x or y > CELLS.y
			var place := Vector2(clampi(x, 0, CELLS.x), clampi(y, 0, CELLS.y)) / Vector2(CELLS)
			var from_middle := place - Vector2(0.5, 0.5)
			var corner := maxf(0.0, absf(from_middle.x) + absf(from_middle.y) - 0.8) # Knocks the corners off.
			var edge := maxf(absf(from_middle.x), absf(from_middle.y)) * 2.0
			var wobble := 1.0 + (sin(from_middle.angle() * 7.0) * 0.02 + sin(from_middle.angle() * 13.0 + 1.0) * 0.012) * edge
			var at := from_middle * (1.0 - corner * 0.8) * wobble * SIZE
			points.append(Vector3(at.x * (0.94 if skirt else 1.0), -0.03 if skirt else 0.0, at.y * (0.94 if skirt else 1.0)))
			places.append(place)
			colors.append(Color.RED if skirt else Color.BLACK)
			normals.append(Vector3.UP)
	var wide := CELLS.x + 3
	for y: int in CELLS.y + 2:
		for x: int in wide - 1:
			var a := y * wide + x
			indices.append_array(PackedInt32Array([a, a + 1, a + wide, a + 1, a + wide + 1, a + wide]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = places
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made
