class_name CathedralRoofRelief
extends RefCounted
## A block of stone with a relief cut in it: how high its face still stands, from 1 for the
## rough block down to 0, on a grid. The banker cuts it and the niche on the roof shows it.

const SIZE := 128
const WIDE := 0.42 ## Meters, of the face that can be cut.
const DEEP := 0.085
const EDGE := 4 ## Rows round the rim that no tool reaches, so that the block keeps its corners.
const DEEPEST := 0.3 ## Without a drawing the chisel stops here.
const FREE := "free"

static var _drawings: Array = []

var design := "leaf"
var face := PackedFloat32Array()
var _target := PackedFloat32Array()
var _lines: ImageTexture
var _image: Image
var _texture: ImageTexture


func _init() -> void:
	face.resize(SIZE * SIZE)
	face.fill(1.0)
	_image = Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RF)
	_image.fill(Color.WHITE)
	_texture = ImageTexture.create_from_image(_image)
	choose(design)


static func _unpack(text: String, bytes: int) -> PackedByteArray:
	return Marshalls.base64_to_raw(text).decompress(bytes, FileAccess.COMPRESSION_DEFLATE)


## The drawings by id, and "free" for none.
static func designs() -> Array[String]:
	if _drawings.is_empty():
		_drawings = Building.read_json("res://data/cathedral/roof_designs.json").designs
	var ids: Array[String] = []
	for one: Dictionary in _drawings:
		ids.append(one.id)
	ids.append(FREE)
	return ids


static func title_of(id: String) -> String:
	for one: Dictionary in _drawings:
		if one.id == id:
			return one.title
	return "No drawing, your own"


func choose(id: String) -> void:
	var at := designs().find(id)
	design = id if at >= 0 else FREE
	_target.resize(SIZE * SIZE)
	_target.fill(DEEPEST)
	var ink := PackedByteArray()
	ink.resize(SIZE * SIZE)
	if at >= 0 and design != FREE:
		var wanted := _unpack(String(_drawings[at].height), SIZE * SIZE)
		ink = _unpack(String(_drawings[at].lines), SIZE * SIZE)
		for i: int in SIZE * SIZE:
			_target[i] = wanted[i] / 255.0
	_lines = ImageTexture.create_from_image(Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_R8, ink))


## Takes a bite at a place from (0, 0), top left, to (1, 1). `along` is the way the chisel travels.
## Tool 0 is the point, 1 the flat and 2 the rasp. Returns how much stone came off.
func cut(at: Vector2, along: Vector2, tool: int) -> float:
	var middle := at * SIZE
	var way := along.normalized() if along.length_squared() > 0.0001 else Vector2(0.7, 0.7)
	var long: float = [7.5, 6.0, 8.0][tool]
	var wide: float = [4.2, 9.0, 8.0][tool]
	var deep: float = [0.2, 0.11, 0.0][tool]
	var reach := ceili(maxf(long, wide))
	var here := _height(middle)
	var taken := 0.0
	var old := face.duplicate() if tool == 2 else PackedFloat32Array()
	for y: int in range(maxi(int(middle.y) - reach, EDGE), mini(int(middle.y) + reach + 1, SIZE - EDGE)):
		for x: int in range(maxi(int(middle.x) - reach, EDGE), mini(int(middle.x) + reach + 1, SIZE - EDGE)):
			var off := Vector2(x + 0.5, y + 0.5) - middle
			var far := Vector2(off.dot(way) / long, off.dot(way.orthogonal()) / wide).length_squared()
			if far >= 1.0:
				continue
			var i := y * SIZE + x
			var now := face[i]
			var to := now
			if tool == 2: # The rasp wears down what stands above its neighbors.
				var around := (old[i - 1] + old[i + 1] + old[i - SIZE] + old[i + SIZE]) / 4.0
				to = lerpf(now, minf(around, now), 0.8 * (1.0 - far))
			else:
				to = minf(now, here - deep * (1.0 - far))
			# The drawing guides the hand: it never goes deeper, but the last tool marks stay.
			to = clampf(to, _target[i] + (0.012 * sin(x * 1.7 + y * 0.6) + 0.012 if tool == 0 else 0.0), now) if _target[i] < now else now
			taken += now - to
			face[i] = to
	if taken > 0.0:
		_show(Rect2i(Vector2i(middle) - Vector2i.ONE * reach, Vector2i.ONE * (reach * 2 + 1)))
	return taken


func _height(at: Vector2) -> float:
	return face[clampi(int(at.y), 0, SIZE - 1) * SIZE + clampi(int(at.x), 0, SIZE - 1)]


## How far the face stands out at a place, in meters.
func stands(at: Vector2) -> float:
	return _height(at * SIZE) * DEEP


func _show(where := Rect2i(0, 0, SIZE, SIZE)) -> void:
	where = where.intersection(Rect2i(0, 0, SIZE, SIZE))
	for y: int in range(where.position.y, where.end.y):
		for x: int in range(where.position.x, where.end.x):
			_image.set_pixel(x, y, Color(face[y * SIZE + x], 0, 0))
	_texture.update(_image)


func is_touched() -> bool:
	for here: float in face:
		if here < 0.99:
			return true
	return false


## How much of the drawing is done, from 0 to 1. Without one, about a sixth of the block is plenty.
func progress() -> float:
	var wanted := 0.0
	var done := 0.0
	for i: int in range(0, SIZE * SIZE, 3):
		var need := 1.0 - _target[i]
		if need > 0.03:
			wanted += need
			done += minf(1.0 - face[i], need)
	return clampf(done / maxf(wanted, 1.0) * (1.0 if design != FREE else 4.0), 0.0, 1.0)


func pack() -> Dictionary:
	var raw := PackedByteArray()
	raw.resize(SIZE * SIZE * 2)
	for i: int in SIZE * SIZE:
		raw.encode_u16(i * 2, roundi(clampf(face[i], 0.0, 1.0) * 65535.0))
	return {"design": design, "face": Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_DEFLATE))}


func unpack(state: Dictionary) -> void:
	choose(String(state.get("design", "leaf")))
	var raw := _unpack(String(state.get("face", "")), SIZE * SIZE * 2) if not String(state.get("face", "")).is_empty() else PackedByteArray()
	if raw.size() != SIZE * SIZE * 2:
		face.fill(1.0)
	else:
		for i: int in SIZE * SIZE:
			face[i] = raw.decode_u16(i * 2) / 65535.0
	_show()


## The block, standing on its origin with the relief toward +Z.
func body(fine := false, charcoal := false) -> Node3D:
	var block := Node3D.new()
	block.name = "Stone"
	var back := MeshInstance3D.new()
	back.mesh = Blocks.box_mesh(Vector3(WIDE + 0.004, WIDE + 0.004, 0.13), CathedralRoof.STONE)
	back.position = Vector3(0, WIDE / 2.0, -0.064)
	back.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	block.add_child(back)
	var sheet := PlaneMesh.new()
	sheet.orientation = PlaneMesh.FACE_Z
	sheet.size = Vector2.ONE * WIDE
	sheet.subdivide_width = 107 if fine else 63
	sheet.subdivide_depth = sheet.subdivide_width
	var look := ShaderMaterial.new()
	look.shader = preload("res://game/props/cathedral/roof_relief.gdshader")
	look.set_shader_parameter(&"relief", _texture)
	look.set_shader_parameter(&"lines", _lines)
	look.set_shader_parameter(&"stone", preload("res://art/textures/cathedral_carved/color.jpg"))
	look.set_shader_parameter(&"wide", WIDE)
	look.set_shader_parameter(&"deep", DEEP)
	look.set_shader_parameter(&"charcoal", 1.0 if charcoal else 0.0)
	sheet.material = look
	var front := MeshInstance3D.new()
	front.name = "Face"
	front.mesh = sheet
	front.position = Vector3(0, WIDE / 2.0, 0)
	front.custom_aabb = AABB(Vector3(-WIDE / 2.0, -WIDE / 2.0, 0), Vector3(WIDE, WIDE, DEEP))
	front.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	block.add_child(front)
	return block


## Shows the drawing that is chosen now on a block made with charcoal.
func draw_on(block: Node3D) -> void:
	((block.get_node(^"Face") as MeshInstance3D).mesh as PlaneMesh).material.set(&"shader_parameter/lines", _lines)
