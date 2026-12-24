extends Prop
## The mirror maze. The shader does the mirrors: see fun_house_maze.gdshaderinc.
## The data holds the panes people bump into, from the same plan as `upright` and `slanted`.

const ACROSS := 1.4
const PANE := ACROSS * 2.0 / 1.7320508
const TOP := 2.6
const BEAM := 2.3
const KICK := 0.09
const THICK := 0.05

## One digit for each pane: 0 open, 1 mirror, 2 clear glass, 3 a way out.
@export var upright := ""
@export var slanted := ""

var _tools: Array[SurfaceTool] = []


func _ready() -> void:
	for i: int in 2: # What is solid, and the clear panes.
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools.append(tool)
	var wide := 4.0 * ACROSS
	var long := 6.0 * PANE
	_quad(0, [Vector3(0, 0.004, 0), Vector3(wide, 0.004, 0), Vector3(wide, 0.004, long), Vector3(0, 0.004, long)], Vector2.ZERO, 0)
	_quad(0, [Vector3(0, TOP, 0), Vector3(wide, TOP, 0), Vector3(wide, TOP, long), Vector3(0, TOP, long)], Vector2.ZERO, 4)
	for line: int in 5:
		for u: int in range(1, 12):
			if (u + line) % 2 == 0:
				var j := u / 2
				var x := line * ACROSS
				_pane(int(upright[line * 7 + j]), Vector2(x, (u - 1) * PANE / 2.0), Vector2(x, (u + 1) * PANE / 2.0), Vector2(0, line))
	for c: int in 4:
		for u: int in 12:
			var down := (u + c) % 2 == 1
			var from := Vector2(c * ACROSS, (u if down else u + 1) * PANE / 2.0)
			var to := Vector2((c + 1) * ACROSS, (u + 1 if down else u) * PANE / 2.0)
			var line := (u + 1 - c) / 2 if down else (u + 2 + c) / 2
			_pane(int(slanted[c * 12 + u]), from, to, Vector2(1 if down else 2, line))
	for line: int in 5:
		for u: int in 13:
			if (u + line) % 2 == 1:
				_post(Vector2(line * ACROSS, u * PANE / 2.0))
	var plan := PackedInt32Array()
	for digit: String in upright:
		plan.append(int(digit))
	var rest := PackedInt32Array()
	for digit: String in slanted:
		rest.append(int(digit))
	for i: int in 2:
		var paint := ShaderMaterial.new()
		paint.shader = load("res://game/props/pier/fun_house_%s.gdshader" % ["maze", "glass"][i]) as Shader
		paint.set_shader_parameter(&"boards", load("res://art/textures/pier_boards/color.jpg"))
		paint.set_shader_parameter(&"upright", plan)
		paint.set_shader_parameter(&"slanted", rest)
		_tools[i].set_material(paint)
		var node := part(_tools[i].commit(), Vector3.ZERO)
		node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tools.clear()


## A pane between two posts, with its beam above and its board below. `way` is which way
## its line runs and the line's number.
func _pane(kind: int, from: Vector2, to: Vector2, way: Vector2) -> void:
	var along := (to - from).normalized()
	var out := Vector2(-along.y, along.x) * THICK / 2.0
	_board(from, to, out, BEAM, TOP)
	if kind == 1 or kind == 2:
		_board(from, to, out, 0.0, KICK)
		_quad(1 if kind == 2 else 0, [_at(from, KICK), _at(to, KICK), _at(to, BEAM), _at(from, BEAM)], way, 3)


func _board(from: Vector2, to: Vector2, out: Vector2, low: float, high: float) -> void:
	for side: float in [-1.0, 1.0]:
		_quad(0, [_at(from + out * side, low), _at(to + out * side, low), _at(to + out * side, high), _at(from + out * side, high)], Vector2.ZERO, 1)
	var edge := low if low > 0.0 else high
	_quad(0, [_at(from - out, edge), _at(to - out, edge), _at(to + out, edge), _at(from + out, edge)], Vector2.ZERO, 1)


## A turned pole with a lamp under its cap.
func _post(at: Vector2) -> void:
	const SHAPE: Array[Vector2] = [Vector2(0.066, 0.0), Vector2(0.066, 0.12), Vector2(0.05, 0.14), Vector2(0.05, 2.07), Vector2(0.066, 2.08), Vector2(0.066, 2.1), Vector2(0.058, 2.11), Vector2(0.058, 2.23), Vector2(0.07, 2.24), Vector2(0.07, 2.27), Vector2(0.05, 2.3)]
	const SIDES := 12
	for i: int in SHAPE.size() - 1:
		for side: int in SIDES:
			var a := Vector2.from_angle(TAU * side / SIDES)
			var b := Vector2.from_angle(TAU * (side + 1) / SIDES)
			_quad(0, [_at(at + a * SHAPE[i].x, SHAPE[i].y), _at(at + b * SHAPE[i].x, SHAPE[i].y),
					_at(at + b * SHAPE[i + 1].x, SHAPE[i + 1].y), _at(at + a * SHAPE[i + 1].x, SHAPE[i + 1].y)], at, 2)


func _at(spot: Vector2, height: float) -> Vector3:
	return Vector3(spot.x, height, spot.y)


func _quad(which: int, corners: Array[Vector3], about: Vector2, kind: int) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		_tools[which].set_uv(about)
		_tools[which].set_uv2(Vector2(kind, 0))
		_tools[which].add_vertex(corners[i])
