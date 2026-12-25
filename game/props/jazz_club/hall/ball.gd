class_name LullHallBall
extends Prop
## The mirror ball over the dance floor. The switch on the north wall turns it, with or
## without the color wheel, and the follow spot lights it when pointed at it.

enum Mode { OFF, BALL, COLOR }

const GROUP := &"jazz_hall_ball"
const HANG := -0.52
const SPOTS := 120
const WHEEL: Array[Color] = [Color("ffb070"), Color("ff7a9a"), Color("8aa4ff"), Color("ffe6b8")]

var mode := Mode.OFF
## How strongly the follow spot is on it, 0 to 1.
var struck := 0.0: set = strike

var _ball: MeshInstance3D
var _spots: MultiMeshInstance3D
var _paint: ShaderMaterial
var _turn := 0.0
var _clock := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	tube([Vector3.ZERO, Vector3(0, HANG + 0.2, 0)] as Array[Vector3], 0.007, "#c9c8c4 r0.25 m1")
	_ball = part(BarMesh.shared("jazz_hall_mirror_ball", _facets), Vector3(0, HANG, 0))
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://game/props/jazz_club/hall/ball_spots.gdshader") as Shader
	# The room's edges, from the ball. See the plan in docs/jazz_club.md.
	var from := position + _ball.position
	_paint.set_shader_parameter(&"low", Vector3(-19.72, 0.02, 5.8) - from)
	_paint.set_shader_parameter(&"high", Vector3(7.85, 5.18, 14.7) - from)
	_paint.set_shader_parameter(&"stage", Vector4(3.0 - from.x, 0.62 - from.y, 4.3 - from.y, 2.72 - from.x))
	_paint.set_shader_parameter(&"tier", Vector4(12.7 - from.z, 0.32 - from.y, -11.5 - from.x, 1.6 - from.x))
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = _paint
	_spots = MultiMeshInstance3D.new()
	_spots.multimesh = MultiMesh.new()
	_spots.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_spots.multimesh.use_colors = true
	_spots.multimesh.use_custom_data = true
	_spots.multimesh.mesh = quad
	_spots.multimesh.instance_count = SPOTS
	_spots.position = _ball.position
	_spots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spots.custom_aabb = AABB(Vector3(-20, -5, -5), Vector3(29, 6, 10))
	var dice := RandomNumberGenerator.new()
	dice.seed = 44
	for i: int in SPOTS:
		var row := i % 8
		var tilt := deg_to_rad(9.0 - row * 9.5 + dice.randf_range(-3, 3))
		var angle := TAU * (i * 8.0 / SPOTS) + row * 0.4 + dice.randf_range(-0.12, 0.12)
		_spots.multimesh.set_instance_transform(i, Transform3D.IDENTITY)
		_spots.multimesh.set_instance_color(i, [Color("ffe8c8"), Color("ffd2a8"), Color("dfe6ff")][i % 3])
		_spots.multimesh.set_instance_custom_data(i, Color(cos(angle) * cos(tilt), sin(tilt), sin(angle) * cos(tilt)))
	add_child(_spots)
	set_mode(Mode.OFF)


func capture() -> Variant:
	return mode


func restore(state: Variant) -> void:
	set_mode(clampi(int(state), 0, 2) as Mode)
	for node: Node in get_tree().get_nodes_in_group(LullHallBallSwitch.GROUP):
		(node as LullHallBallSwitch).point()


func set_mode(to: Mode) -> void:
	mode = to
	_update()


func strike(amount: float) -> void:
	struck = amount
	_update()


func _update() -> void:
	var level := maxf(0.55 if mode != Mode.OFF else 0.0, struck * 1.3)
	_spots.visible = level > 0.01
	set_process(level > 0.01)
	_paint.set_shader_parameter(&"level", level)
	if mode != Mode.COLOR:
		_paint.set_shader_parameter(&"tint", Color.WHITE)


func _process(delta: float) -> void:
	_turn = fmod(_turn + delta * 0.2, TAU)
	_ball.rotation.y = _turn
	_paint.set_shader_parameter(&"turn", _turn)
	if mode == Mode.COLOR:
		_clock += delta * 0.22
		var i := floori(_clock)
		_paint.set_shader_parameter(&"tint", WHEEL[i % 4].lerp(WHEEL[(i + 1) % 4], smoothstep(0.35, 0.65, _clock - i)))


func _facets() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("#e4e2ea r0.1 m1"))
	for row: int in 14: # Flat tiles, a hair apart from a round ball.
		var low := -PI / 2.0 + PI * row / 14.0
		var high := low + PI / 14.0
		var count := maxi(roundi(cos((low + high) / 2.0) * 30.0), 5)
		for i: int in count:
			var corners: Array[Vector3] = []
			for pair: Array in [[low, i], [low, i + 1], [high, i + 1], [high, i]]:
				var angle: float = TAU * float(pair[1]) / count
				corners.append(Vector3(sin(angle) * cos(pair[0]), sin(pair[0]), cos(angle) * cos(pair[0])) * 0.2)
			var normal := (corners[0] + corners[1] + corners[2] + corners[3]).normalized()
			for k: int in [0, 2, 1, 0, 3, 2]:
				tool.set_normal(normal)
				tool.add_vertex(corners[k])
	return tool.commit()
