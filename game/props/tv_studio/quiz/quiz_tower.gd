extends Prop
## The tower beside the board, with a car for each contestant. Windows light up
## as they climb from the lobby to the top floor.

const LOW := 0.72
const HIGH := 5.72
const WIDTH := 1.02
const SPEED := 9.0 # Floors a second.

const WINDOWS := "shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 reached;
uniform vec3 one : source_color;
uniform vec3 two : source_color;
uniform vec3 three : source_color;
void fragment() {
	float column = floor(UV.x * 3.0);
	float height = (1.0 - UV.y) * 50.0;
	float row = floor(height);
	vec2 cell = vec2(fract(fract(UV.x * 3.0) * 4.0), fract(height));
	float glass = step(0.18, cell.x) * step(cell.x, 0.82) * step(0.22, cell.y) * step(cell.y, 0.82);
	float level = column < 0.5 ? reached.x : column < 1.5 ? reached.y : reached.z;
	vec3 tint = column < 0.5 ? one : column < 1.5 ? two : three;
	float lit = step(row * 2.0 + 1.0, level);
	float flicker = 0.8 + 0.2 * fract(sin(row * 12.9 + floor(cell.x) + column * 78.2) * 43758.5);
	float edge = step(abs(fract(UV.x * 3.0) - 0.5), 0.46);
	ALBEDO = mix(vec3(0.012, 0.018, 0.035), mix(vec3(0.022, 0.028, 0.05), tint * 1.5 * flicker, lit), glass * edge);
}"

var _levels: Array[float] = [0.0, 0.0, 0.0]
var _wanted: Array[int] = [0, 0, 0]
var _cars: Array[Node3D] = []
var _paint: ShaderMaterial
var _light: OmniLight3D
var _last := 0


func _ready() -> void:
	QuizSet.join(self, &"quiz_tower")
	_paint = ShaderMaterial.new()
	_paint.shader = Shader.new()
	_paint.shader.code = WINDOWS
	for i: int in 3:
		_paint.set_shader_parameter([&"one", &"two", &"three"][i], QuizSet.COLORS[i])
	var quad := QuadMesh.new()
	quad.size = Vector2(WIDTH, HIGH - LOW)
	quad.material = _paint
	part(quad, Vector3(0, (LOW + HIGH) / 2.0, 0.352)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for level: int in range(0, 101, 10):
		for side: float in [-1.0, 1.0]:
			words(QuizSet.floor_name(level), 0.15, Vector3(side * 0.64, _height(level), 0.36), QuizSet.CREAM, "bold")
	for i: int in 3:
		var car := pivot(Vector3((i - 1) * WIDTH / 3.0, LOW, 0.4))
		rounded(Vector3(0.27, 0.3, 0.09), 0.02, Vector3.ZERO, "#b08a45 r0.3 m1", car)
		box(Vector3(0.21, 0.22, 0.012), Vector3(0, 0, 0.042), "#" + QuizSet.COLORS[i].to_html(false) + " g1.6", car)
		var letter := words(QuizSet.NAMES[i].left(1), 0.13, Vector3(0, 0, 0.052), QuizSet.NAVY, "bold", car)
		letter.render_priority = 1
		_cars.append(car)
	for side: float in [-1.0, 1.0]:
		var edge: Array[Vector3] = [Vector3(side * 0.79, 0.35, 0.36), Vector3(side * 0.79, 5.85, 0.36), Vector3(side * 0.6, 5.95, 0.3), Vector3(side * 0.6, 6.5, 0.3), Vector3(side * 0.36, 6.55, 0.22), Vector3(side * 0.36, 6.95, 0.22)]
		QuizSet.bulbs(self, QuizSet.along(edge, 0.15), Color("#ffd9a0"), 0.055)
	_light = lamp(Vector3(0, 1.4, 1.4), Color("#ffb878"), 0.9, 5.0)
	Blocks.light_from_probes(self)
	_place()
	set_process(false)


func quiz_levels(levels: Array[int]) -> void:
	_wanted = levels.duplicate()
	_last = int(_levels[1]) / 2
	set_process(true)


func _process(delta: float) -> void:
	var still := true
	for i: int in 3:
		_levels[i] = move_toward(_levels[i], _wanted[i], delta * (SPEED if _wanted[i] > 0 else 60.0))
		still = still and _levels[i] == _wanted[i]
	if int(_levels[1]) / 2 > _last:
		_last = int(_levels[1]) / 2
		sound("tv_quiz_climb", _cars[1].position, -13.0, 0.8 + _levels[1] * 0.006)
	_place()
	if still:
		set_process(false)


func _height(level: float) -> float:
	return lerpf(LOW, HIGH, level / 100.0)


func _place() -> void:
	_paint.set_shader_parameter(&"reached", Vector3(_levels[0], _levels[1], _levels[2]))
	for i: int in 3:
		_cars[i].position.y = _height(_levels[i])
	_light.position.y = clampf(_cars[1].position.y, 1.4, 5.0)
