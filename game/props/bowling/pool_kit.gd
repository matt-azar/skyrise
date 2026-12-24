class_name PoolKit
## The loose things around a pool table: balls, cues, chalk and the triangle.
## Everything that looks alike shares one mesh.

const SHADER := "res://game/props/bowling/pool_ball.gdshader"
const CUE_LENGTH := 1.47
const COLORS: Array[String] = ["f1e6cd", "d9a21c", "1f3f8f", "b3261e", "4b2a6b", "d4622a", "1c6b45", "6e1f26", "1b1a19"]

static var _ball: SphereMesh
static var _cue: ArrayMesh
static var _paint: ShaderMaterial


static func ball(id: int) -> MeshInstance3D:
	if _ball == null:
		_paint = ShaderMaterial.new()
		_paint.shader = load(SHADER)
		_paint.set_shader_parameter(&"numbers", load("res://game/props/bowling/pool_numbers.png"))
		_ball = SphereMesh.new()
		_ball.radius = TableSim.BALL_RADIUS
		_ball.height = TableSim.BALL_RADIUS * 2.0
		_ball.radial_segments = 32
		_ball.rings = 16
		_ball.material = _paint
	var made := MeshInstance3D.new()
	made.name = "Ball%d" % id
	made.mesh = _ball
	made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	made.set_instance_shader_parameter(&"paint", Color(COLORS[id if id < 9 else id - 8]))
	made.set_instance_shader_parameter(&"number", id)
	return made


## A cue with its tip at the origin, lying back along +Z.
static func cue() -> MeshInstance3D:
	if _cue == null:
		_cue = ArrayMesh.new()
		# Radius and distance from the tip.
		_turn([Vector2(0, 0), Vector2(0.0045, 0.0006), Vector2(0.0061, 0.003), Vector2(0.0062, 0.0085)], "#3f7d9a r0.95")
		_turn([Vector2(0.0063, 0.0085), Vector2(0.0064, 0.032)], "#efe6d0 r0.35")
		_turn([Vector2(0.0064, 0.032), Vector2(0.0068, 0.3), Vector2(0.0104, 0.76)], "#d8ad72 r0.3")
		_turn([Vector2(0.0106, 0.76), Vector2(0.0108, 0.775)], "#b08a3c r0.28 m1")
		_turn([Vector2(0.0106, 0.775), Vector2(0.0121, 1.0)], "#4a2415 r0.25")
		_turn([Vector2(0.0124, 1.0), Vector2(0.0139, 1.3)], "#5c1a1c r0.6")
		_turn([Vector2(0.0136, 1.3), Vector2(0.0145, 1.44)], "#4a2415 r0.25")
		_turn([Vector2(0.0147, 1.44), Vector2(0.0147, 1.452)], "#b08a3c r0.28 m1")
		_turn([Vector2(0.0143, 1.452), Vector2(0.0135, 1.468), Vector2(0, CUE_LENGTH)], "#23211f r0.8")
	var made := MeshInstance3D.new()
	made.mesh = _cue
	made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return made


static func triangle() -> Node3D:
	var made := Node3D.new()
	var side := 0.353
	for i: int in 3:
		var turn := Basis(Vector3.UP, TAU * i / 3.0)
		var bar := MeshInstance3D.new()
		bar.mesh = Blocks.rounded_mesh(Vector3(0.014, 0.04, side), 0.005, "bowling_walnut")
		bar.transform = Transform3D(turn, turn * Vector3(side * 0.2887, 0.02, 0))
		made.add_child(bar)
	Blocks.light_from_probes(made)
	return made


static func chalk(parent: Node3D, at: Vector3) -> MeshInstance3D:
	var cube := Blocks.add_mesh(parent, "Chalk", Blocks.rounded_mesh(Vector3(0.022, 0.018, 0.022), 0.002, "#1d6b6e r0.8"), at)
	Blocks.add_mesh(cube, "Top", Blocks.cylinder_mesh(Vector3(0.017, 0.002, 0.017), "#5fa3b8 r1"), Vector3(0, 0.0088, 0))
	Blocks.light_from_probes(cube)
	cube.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return cube


static func _turn(outline: Array[Vector2], material: String) -> void:
	var piece := Shapes.lathe(PackedVector2Array(outline), Blocks.material(material), 14)
	var tool := SurfaceTool.new()
	tool.append_from(Shapes.loose(piece), 0, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO))
	tool.set_material(Blocks.material(material))
	tool.commit(_cue)
