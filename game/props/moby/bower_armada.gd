extends Prop
## The walls around the still pool, where the outer circles of the herd go round.
## Its origin is the pool's middle.

const WEST := -5.84
const EAST := 5.89
const NORTH := -6.84
const SOUTH := 9.19
const TURN := 1.9
const HIGH := 5.55
## Ways in: along x at z SOUTH and along z at x EAST.
const SOUTH_WAY := Vector2(-1.2, 1.2)
const EAST_WAY := Vector2(-1.4, 0.4)

var _skin: ShaderMaterial
var _run := 0.0
var _pace := 1.0
var _rumble: AudioStreamPlayer3D


func _ready() -> void:
	var plan := PackedVector2Array()
	var corners: Array[Vector2] = [Vector2(WEST, NORTH), Vector2(EAST, NORTH), Vector2(EAST, SOUTH), Vector2(WEST, SOUTH)]
	for i: int in 4:
		var a := corners[i]
		var b := corners[(i + 1) % 4]
		var along := (b - a).normalized()
		var into := Vector2(-along.y, along.x)
		var from := a + along * TURN
		var to := b - along * TURN
		plan.append(from)
		if i == 1:
			plan.append(Vector2(EAST, EAST_WAY.x))
			plan.append(Vector2(EAST, EAST_WAY.y))
		elif i == 2:
			plan.append(Vector2(SOUTH_WAY.y, SOUTH))
			plan.append(Vector2(SOUTH_WAY.x, SOUTH))
		plan.append(to)
		for k: int in range(1, 8):
			var q := PI / 2.0 * k / 8.0
			plan.append(to + into * TURN + (-into * cos(q) + along * sin(q)) * TURN)
	plan.append(plan[0])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s := 0.0
	for i: int in plan.size() - 1:
		var a := plan[i]
		var b := plan[i + 1]
		var long := a.distance_to(b)
		var low := 0.0
		if is_equal_approx(a.x, EAST) and is_equal_approx(b.x, EAST) and is_equal_approx(a.y, EAST_WAY.x):
			low = 2.6
		elif is_equal_approx(a.y, SOUTH) and is_equal_approx(b.y, SOUTH) and is_equal_approx(a.x, SOUTH_WAY.y):
			low = 2.8
		for corner: Array in [[a, low, s], [b, HIGH, s + long], [a, HIGH, s], [a, low, s], [b, low, s + long], [b, HIGH, s + long]]:
			tool.set_uv(Vector2(corner[2], corner[1]))
			tool.add_vertex(Vector3((corner[0] as Vector2).x, corner[1], (corner[0] as Vector2).y))
		s += long
	_skin = MobyBower.paint("armada", {"herd": MobyBower.picture("armada.png"), "around": s})
	var wall := part(tool.commit(), Vector3.ZERO)
	wall.material_override = _skin
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rumble = loop("loop_moby_bower_armada", Vector3(0, 2.0, -5.5), -15.0, 16.0)


func _process(delta: float) -> void:
	var near := MobyBower.away(self) < 13.0
	if near != _rumble.playing:
		_rumble.playing = near
	if not near:
		return
	var pool := get_parent().get_node_or_null(^"BowerPool") as MobyBowerPool
	var calm := pool != null and (pool.visitor != null or pool.whales[0].listening > 0.0)
	_pace = move_toward(_pace, 0.25 if calm else 1.0, delta * 0.2)
	_run += delta * 1.5 * _pace
	_skin.set_shader_parameter(&"run", _run)
	_skin.set_shader_parameter(&"hush", 1.0 - _pace)
