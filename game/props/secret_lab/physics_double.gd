extends Prop
## A pendulum on the end of a pendulum. Two pushes are never alike, and nobody can say
## where it will be in ten seconds. The sum is the real one.

const LONG: Array[float] = [0.24, 0.2]
const TIRES := 0.055 # Friction at each joint.

## Both angles from straight down, then both speeds.
var state := Vector4.ZERO

var _upper: Node3D
var _lower: Node3D
var _trail := ImmediateMesh.new()
var _points: Array[Vector2] = []


func _ready() -> void:
	_upper = pivot(Vector3(0, 0, 0.035))
	_lower = pivot(Vector3(0, -LONG[0], 0.016), _upper)
	for i: int in 2:
		var bar := _upper if i == 0 else _lower
		rounded(Vector3(0.026, LONG[i] + 0.03, 0.01), 0.004, Vector3(0, -LONG[i] / 2.0, 0), "#b9bcbd r0.25 m0.9" if i == 0 else "#a8332a r0.4", bar)
		var bolt := cylinder(0.02, 0.022, Vector3.ZERO, "#b08a45 r0.28 m0.95", bar)
		bolt.rotation.x = PI / 2.0
	cylinder(0.026, 0.022, Vector3(0, -LONG[1], 0), "#b08a45 r0.28 m0.95", _lower).rotation.x = PI / 2.0
	var chalk := StandardMaterial3D.new()
	chalk.vertex_color_use_as_albedo = true
	chalk.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	chalk.cull_mode = BaseMaterial3D.CULL_DISABLED
	part(_trail, Vector3(0, 0, 0.0135)).material_override = chalk
	handle("Give the pendulum a push", Vector3(0.7, 0.75, 0.12), Vector3(0, -0.12, 0.06), func(_by: Player) -> void:
		state.z += randf_range(9.0, 13.0) * (1.0 if randf() < 0.5 else -1.0)
		state.w += randf_range(-6.0, 6.0)
		_points.clear()
		sound("lab_physics_tap", Vector3(0, -LONG[0], 0.05), -10.0)
		set_process(true))
	set_process(false)


func _process(delta: float) -> void:
	var steps := clampi(ceili(delta / 0.004), 1, 25)
	for i: int in steps:
		_step(minf(delta, 0.1) / steps)
	_upper.rotation.z = state.x
	_lower.rotation.z = state.y - state.x
	_points.append(Vector2(sin(state.x) * LONG[0] + sin(state.y) * LONG[1], -cos(state.x) * LONG[0] - cos(state.y) * LONG[1]))
	if _points.size() > 70:
		_points.pop_front()
	_draw_trail()
	var still := absf(state.z) + absf(state.w) < 0.08 and absf(sin(state.x)) + absf(sin(state.y)) < 0.02
	if still or not LabPhysicsKit.is_near(self, 9.0):
		state = Vector4.ZERO
		_upper.rotation.z = 0.0
		_lower.rotation.z = 0.0
		_trail.clear_surfaces()
		set_process(false)


func _step(h: float) -> void:
	var a := _change(state)
	var b := _change(state + a * h / 2.0)
	var c := _change(state + b * h / 2.0)
	var d := _change(state + c * h)
	state += (a + b * 2.0 + c * 2.0 + d) * h / 6.0


## Both weights are alike.
func _change(s: Vector4) -> Vector4:
	const G := 9.81
	var l1 := LONG[0]
	var l2 := LONG[1]
	var apart := s.x - s.y
	var under := 3.0 - cos(2.0 * apart)
	var one := (-3.0 * G * sin(s.x) - G * sin(s.x - 2.0 * s.y) - 2.0 * sin(apart) * (s.w * s.w * l2 + s.z * s.z * l1 * cos(apart))) / (l1 * under)
	var two := 2.0 * sin(apart) * (2.0 * s.z * s.z * l1 + 2.0 * G * cos(s.x) + s.w * s.w * l2 * cos(apart)) / (l2 * under)
	return Vector4(s.z, s.w, one - TIRES * s.z * 4.0, two - TIRES * s.w * 4.0)


func _draw_trail() -> void:
	_trail.clear_surfaces()
	if _points.size() < 3:
		return
	_trail.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in range(1, _points.size()):
		var side := (_points[i] - _points[i - 1]).normalized().orthogonal() * 0.0022
		var tint := Color("26282a").lerp(Color("d8d2c0"), float(i) / _points.size())
		for way: float in [1.0, -1.0]:
			_trail.surface_set_color(tint)
			_trail.surface_add_vertex(Vector3(_points[i].x + side.x * way, _points[i].y + side.y * way, 0))
	_trail.surface_end()
