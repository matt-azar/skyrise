class_name InfernoWind
extends Prop
## The wind of B11: curtains at the open doors, sheets tied to the rails, and the linen, letters and
## petals that go round in the shaft. The origin is the elevator's, on the level's floor.
##
## All of it goes one way round: south on the west side, east on the south side. Each kind is one
## MultiMesh, and shaders do the moving.

const LEVEL := -11
const NEAR := 3 ## Seen this many levels away, through the shaft.
const MIDDLE := Vector3(0, 0, 15)
const CURTAIN := "res://game/props/inferno/b11_curtain.gdshader"
const WHIRL := "res://game/props/inferno/b11_whirl.gdshader"
const DRIFT := "res://game/props/inferno/b11_drift.gdshader"
const LINEN := 21
const LETTERS := 90
const PETALS := 420
## Doorways with curtains: x, z and which way they face, in degrees.
const DOORS: Array[Vector3] = [
	Vector3(-13.3, 3.7, 90), Vector3(-13.3, 13.3, 90), Vector3(-13.3, 18.1, 90), Vector3(13.3, 3.7, -90), Vector3(13.3, 8.5, -90), Vector3(13.3, 18.1, -90),
	Vector3(-10.72, 25.5, 180), Vector3(0, 25.5, 180), Vector3(10.72, 25.5, 180), Vector3(-10.7, 1.4, 0), Vector3(10.7, 1.4, 0)]
## Sheets that are tied to the rail or hang from the edge of the ceiling over it: x, height, z, which way
## they face, length, width, and how far the wind lifts them (0 hangs, 1.57 is level).
const SHEETS: Array[Array] = [
	[-4.6, 1.0, 8.0, 0, 2.5, 1.3, 1.25], [2.6, 1.0, 8.0, 0, 2.2, 1.5, 1.32], [-7.0, 1.0, 15.2, 90, 1.9, 1.3, 1.1], [-1.4, 1.0, 22.0, 180, 2.6, 1.4, 1.28], [7.0, 1.0, 10.6, -90, 2.4, 1.3, 1.3],
	[-0.6, 4.26, 7.95, 0, 3.7, 1.5, 0.8], [5.3, 4.26, 7.95, 0, 3.9, 1.2, 0.7], [2.9, 4.26, 22.05, 180, 3.8, 1.5, 0.78], [-4.6, 4.26, 22.05, 180, 3.6, 1.2, 0.7], [7.05, 4.26, 13.4, -90, 3.4, 1.4, 0.9], [7.05, 4.26, 17.6, -90, 3.2, 1.2, 0.95]]

var _speakers: Array[AudioStreamPlayer3D] = []
var _dice := RandomNumberGenerator.new()


func _ready() -> void:
	_dice.seed = 11
	var hung: Array[Transform3D] = []
	var ways: Array[Color] = []
	for door: Vector3 in DOORS:
		var turn := Basis(Vector3.UP, deg_to_rad(door.z))
		for side: float in [-1.0, 1.0]:
			hung.append(Transform3D(turn, Vector3(door.x, 2.68, door.y) + turn * Vector3(side * 0.46, 0, 0.05)))
			ways.append(Color(_dice.randf_range(2.6, 3.3), 0.62, _dice.randf_range(0.72, 1.0), _dice.randf()))
	for sheet: Array in SHEETS:
		hung.append(Transform3D(Basis(Vector3.UP, deg_to_rad(sheet[3])), Vector3(sheet[0], sheet[1], sheet[2])))
		ways.append(Color(sheet[4], sheet[5], sheet[6], _dice.randf()))
	_crowd("Curtains", _grid(34, 34), CURTAIN, hung, ways, AABB(Vector3(-14, -1, 0), Vector3(28, 6, 27)))
	var middle: Array[Transform3D] = []
	middle.resize(LINEN)
	middle.fill(Transform3D(Basis.IDENTITY, MIDDLE))
	ways.clear()
	for i: int in LINEN:
		ways.append(Color(sqrt(_dice.randf_range(0.3, 1.0)), _height(i, LINEN), (i * 0.618034) + _dice.randf() * 0.05, _dice.randf()))
	var round_ := AABB(MIDDLE - Vector3(6, 6, 8), Vector3(12, 14, 16))
	_crowd("Linen", _grid(22, 40), WHIRL, middle, ways, round_)
	for petals: bool in [false, true]:
		var count := PETALS if petals else LETTERS
		middle.resize(count)
		middle.fill(Transform3D(Basis.IDENTITY, MIDDLE))
		ways.clear()
		for i: int in count:
			ways.append(Color(sqrt(_dice.randf_range(0.06, 1.0)), _height(i, count), _dice.randf(), _dice.randf()))
		var paint := _crowd("Petals" if petals else "Letters", _scrap(0.055 if petals else 0.15, 0.06 if petals else 0.21), DRIFT, middle, ways, round_)
		paint.set_shader_parameter(&"petals", petals)
	for at: Vector3 in [Vector3(0, 1.5, 15), Vector3(-11, 2, 14), Vector3(11, 2, 14)]:
		_speakers.append(loop("loop_inferno_b11_wind", at, -13.0 if at.x == 0.0 else -18.0, 17.0))
	for at: Vector3 in [Vector3(-12.6, 1.8, 15), Vector3(12.6, 1.8, 6), Vector3(0, 1.8, 24.8)]:
		_speakers.append(loop("loop_inferno_b11_cloth", at, -17.0, 9.0))


## Most fly at the height of the gallery, some above and below it.
func _height(i: int, count: int) -> float:
	var share := (i + 0.5) / count * 2.0 - 1.0
	return 1.3 + signf(share) * pow(absf(share), 1.5) * (3.9 if share > 0.0 else 3.4)


func _crowd(id: String, mesh: Mesh, shader: String, places: Array[Transform3D], ways: Array[Color], reach: AABB) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = load(shader) as Shader
	mesh.surface_set_material(0, paint)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
		many.set_instance_custom_data(i, ways[i])
	var node := MultiMeshInstance3D.new()
	node.name = id
	node.multimesh = many
	node.custom_aabb = reach
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(node)
	return paint


## A sheet of small squares. Only its texture coordinates count.
static func _grid(across: int, down: int) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var corners := PackedInt32Array()
	for y: int in down + 1:
		for x: int in across + 1:
			uvs.append(Vector2(float(x) / across, float(y) / down))
			points.append(Vector3(uvs[-1].x - 0.5, -uvs[-1].y, 0))
			normals.append(Vector3.BACK)
			if x < across and y < down:
				var a := y * (across + 1) + x
				corners.append_array([a, a + 1, a + across + 1, a + 1, a + across + 2, a + across + 1])
	return _made(points, normals, uvs, corners)


static func _scrap(wide: float, long: float) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var corners := PackedInt32Array()
	for y: int in 3:
		for x: int in 3:
			uvs.append(Vector2(x / 2.0, y / 2.0))
			points.append(Vector3((x / 2.0 - 0.5) * wide, 0, (y / 2.0 - 0.5) * long))
			normals.append(Vector3.UP)
			if x < 2 and y < 2:
				var a := y * 3 + x
				corners.append_array([a, a + 1, a + 3, a + 1, a + 4, a + 3])
	return _made(points, normals, uvs, corners)


static func _made(points: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array, corners: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Nothing here moves for a player who is far down the shaft.
func _process(_delta: float) -> void:
	var here := absi(FloorManager.containing(self).level - LEVEL)
	visible = here <= NEAR
	for speaker: AudioStreamPlayer3D in _speakers:
		if speaker.playing != (here <= 1):
			speaker.playing = here <= 1
			if speaker.playing:
				speaker.seek(speaker.position.x + 12.0)
