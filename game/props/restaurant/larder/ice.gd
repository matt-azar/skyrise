class_name RestLarderIce
extends MeshInstance3D
## A piece of carved ice. Its shape is a list of how far it reaches from the middle, for
## each direction and height, so any cut is a few numbers and saves as a few letters.
## Direction 0 is +Z and it goes round toward +X.

const COLUMNS := 72
const ROWS := 44
const TALL := 0.3
const REACH := 0.16 ## Nothing is wider than this.
const SHADER := preload("res://game/props/restaurant/larder/ice.gdshader")

var columns := COLUMNS
var rows := ROWS
var look: ShaderMaterial

var _picture: Image
var _texture: ImageTexture


func _init(across := COLUMNS, up := ROWS, tall := TALL) -> void:
	columns = across
	rows = up
	mesh = _sheet(columns, rows)
	custom_aabb = AABB(Vector3(-REACH, 0, -REACH), Vector3(REACH * 2.0, maxf(tall, 0.05), REACH * 2.0))
	gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	look = ShaderMaterial.new()
	look.shader = SHADER
	look.set_shader_parameter(&"tall", tall)
	material_override = look


func show_shape(field: PackedFloat32Array) -> void:
	_picture = Image.create_from_data(columns, rows, false, Image.FORMAT_RF, field.to_byte_array())
	if _texture == null:
		_texture = ImageTexture.create_from_image(_picture)
		look.set_shader_parameter(&"shape", _texture)
	else:
		_texture.update(_picture)


func set_hollow(amount: float) -> void:
	look.set_shader_parameter(&"hollow", amount)


func set_melted(amount: float) -> void:
	look.set_shader_parameter(&"melted", amount)


## Three sheets in one: the cup inside, the top edge, and the outside. The shader puts
## every point in its place, so this only says which is which.
static func _sheet(across: int, up: int) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var where := PackedVector2Array()
	var which := PackedVector2Array()
	var order := PackedInt32Array()
	for sheet: int in [1, 2, 0]:
		var high := 2 if sheet == 2 else up
		var from := points.size()
		for j: int in high:
			for i: int in across + 1:
				points.append(Vector3(i, j, 0) * 0.001)
				normals.append(Vector3.UP)
				where.append(Vector2(float(i) / across, 1.0 if sheet == 2 else float(j) / (up - 1)))
				which.append(Vector2(sheet, j))
		for j: int in high - 1:
			for i: int in across:
				var a := from + j * (across + 1) + i
				var b := a + across + 1
				if sheet == 0:
					order.append_array(PackedInt32Array([a, b, a + 1, a + 1, b, b + 1]))
				else:
					order.append_array(PackedInt32Array([a, a + 1, b, a + 1, b + 1, b]))
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	surface[Mesh.ARRAY_NORMAL] = normals
	surface[Mesh.ARRAY_TEX_UV] = where
	surface[Mesh.ARRAY_TEX_UV2] = which
	surface[Mesh.ARRAY_INDEX] = order
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	return result


# --- Shapes


## A square block, a little rough.
static func block() -> PackedFloat32Array:
	var field := PackedFloat32Array()
	for j: int in ROWS:
		for i: int in COLUMNS:
			var a := TAU * i / COLUMNS
			field.append(minf(0.108 / maxf(absf(sin(a)), absf(cos(a))), 0.149) + 0.0012 * sin(j * 1.3 + i * 2.1))
	return field


## What the faint lines in the block show: "lily", "shell" or "swan".
static func pattern(id: String) -> PackedFloat32Array:
	var field := PackedFloat32Array()
	var whole := block()
	for j: int in ROWS:
		var y := float(j) / (ROWS - 1)
		for i: int in COLUMNS:
			var a := TAU * i / COLUMNS
			field.append(clampf(_lily(a, y) if id == "lily" else _shell(a, y) if id == "shell" else _swan(a, y), 0.012, whole[j * COLUMNS + i] - 0.0005))
	return field


static func _foot(y: float, wide: float, waist: float) -> float:
	return lerpf(wide, waist, smoothstep(0.03, 0.2, y))


static func _lily(a: float, y: float) -> float:
	var petal := absf(cos(a * 3.0))
	if y > 0.7 + 0.32 * pow(petal, 0.8): # Six points with gaps between.
		return 0.0
	if y < 0.24:
		return _foot(y, 0.078 + 0.006 * petal, 0.027)
	var open := smoothstep(0.2, 0.66, y) * 0.056 + smoothstep(0.62, 1.0, y) * 0.046
	return (0.027 + open) * (1.0 - 0.13 * (1.0 - petal) * smoothstep(0.28, 0.6, y))


static func _shell(a: float, y: float) -> float:
	var back := 0.5 - 0.5 * cos(a) # 0 in front, 1 behind.
	if y > 0.62 + 0.4 * pow(back, 1.3):
		return 0.0
	if y < 0.2:
		return _foot(y, 0.074, 0.04)
	var ribs := 1.0 + 0.075 * cos(a * 14.0)
	var open := smoothstep(0.16, 0.7, y)
	return (0.04 + 0.066 * open + 0.03 * back * smoothstep(0.6, 1.0, y)) * lerpf(1.0, ribs, open)


## It swims toward a corner of the block, where there is room for its beak.
static func _swan(a: float, y: float) -> float:
	var off := absf(angle_difference(a, PI / 4.0))
	var long := cos(off)
	if y < 0.64 + 0.1 * smoothstep(0.75, 1.0, -long): # The body, with its tail up.
		var round_it := sqrt(maxf(1.0 - pow((y - 0.42) / 0.46, 2.0), 0.0)) if y < 0.42 else 1.0
		var body := 0.086 / sqrt(pow(long * 0.7, 2.0) + pow(sin(off), 2.0))
		var wing := 1.0 + 0.05 * cos(off * 16.0) * smoothstep(0.3, 0.45, y) * smoothstep(0.5, 0.9, sin(off))
		return minf(body * wing, 0.128 + 0.02 * smoothstep(0.5, 0.7, y) * smoothstep(0.8, 1.0, -long)) * lerpf(0.72, 1.0, round_it)
	var neck := 0.27 if y < 0.84 else 0.33
	if off > neck:
		return 0.0
	var curve := 0.112 - 0.016 * sin((y - 0.6) * 9.0)
	if y > 0.85 and y < 0.95: # The beak.
		curve = lerpf(curve, 0.147, 1.0 - smoothstep(0.02, 0.14, off))
	return curve


## How wide the cup is at this height once it is all melted out. The same as the shader's.
static func cup_at(y: float) -> float:
	return 0.062 * sqrt(clampf((y - 0.52) / 0.2, 0.0, 1.0))


# --- Saving


static func pack(field: PackedFloat32Array) -> String:
	var bytes := PackedByteArray()
	for r: float in field:
		bytes.append(roundi(clampf(r / REACH, 0.0, 1.0) * 255.0))
	return Marshalls.raw_to_base64(bytes.compress(FileAccess.COMPRESSION_DEFLATE))


static func unpack(text: String, size := COLUMNS * ROWS) -> PackedFloat32Array:
	var bytes := Marshalls.base64_to_raw(text).decompress(size, FileAccess.COMPRESSION_DEFLATE)
	var field := PackedFloat32Array()
	if bytes.size() != size: # Not a carving. A plain block will do.
		return block() if size == COLUMNS * ROWS else field
	for one: int in bytes:
		field.append(one / 255.0 * REACH)
	return field


## The same carving with half the columns and rows, for a plate.
static func smaller(field: PackedFloat32Array) -> PackedFloat32Array:
	var made := PackedFloat32Array()
	for j: int in ROWS / 2:
		for i: int in COLUMNS / 2:
			made.append(field[roundi(j * float(ROWS - 1) / (ROWS / 2 - 1)) * COLUMNS + i * 2])
	return made
