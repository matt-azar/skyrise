class_name LibChildrenMoons
extends Prop
## Five lamps like moons, each a few days older than the last. A cord with a star on
## its end moves them all on by one.

const PLACES: Array[Vector3] = [Vector3(-3.6, 3.0, 1.9), Vector3(-1.7, 3.35, -2.3), Vector3(0.6, 3.05, 2.6), Vector3(2.4, 3.4, -1.2), Vector3(4.4, 3.1, 1.6)]
const SIZES: Array[float] = [0.21, 0.17, 0.24, 0.19, 0.2]
const PHASES := 8
const NAMES: Array[String] = ["No moon tonight. She is resting.", "A new moon, thin as a page.", "Half a moon.", "Nearly there.", "A full moon. Five of them.", "She is on her way out.", "Half a moon, the other half.", "The last thin one."]
const CORD := Vector3(-3.6, 0, 1.9)

@export var phase := 4

var _paints: Array[ShaderMaterial] = []
var _now := 4.0
var _star: Node3D


func _ready() -> void:
	remember()
	for i: int in PLACES.size():
		var paint := ShaderMaterial.new()
		paint.shader = load("res://game/props/lib/children_moon.gdshader") as Shader
		paint.set_shader_parameter(&"face", load("res://art/textures/museum_moon/color.jpg"))
		_paints.append(paint)
		var at := PLACES[i]
		var ball_mesh := SphereMesh.new()
		ball_mesh.radius = SIZES[i]
		ball_mesh.height = SIZES[i] * 2
		ball_mesh.radial_segments = 40
		ball_mesh.rings = 20
		ball_mesh.material = paint
		var moon := part(ball_mesh, at)
		moon.rotation.y = i * 1.3
		moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		moon.visibility_range_end = 0.0
		tube([at + Vector3(0, SIZES[i] - 0.005, 0), Vector3(at.x, 4.08, at.z)], 0.004, "#c39a4a r0.4 m0.8")
		lathe([Vector2(0.05, 0.03), Vector2(0.03, 0.05), Vector2(0, 0.05)], at + Vector3(0, SIZES[i] - 0.035, 0), "lib_brass_loose")
		lathe([Vector2(0, 0), Vector2(0.03, 0.01), Vector2(0.055, 0.035), Vector2(0.055, 0.04)], Vector3(at.x, 4.06, at.z), "lib_brass_loose")
	_star = pivot(CORD + Vector3(0.3, 0, 0))
	tube([Vector3(0, 4.08, 0), Vector3(0, 1.62, 0)], 0.003, "#d9c9a0 r0.9", _star)
	var points: PackedVector2Array = []
	for i: int in 10:
		points.append(Vector2.from_angle(PI / 2 + TAU * i / 10.0) * (0.05 if i % 2 == 0 else 0.022))
	part(Shapes.prism(points, 0.014, Blocks.material("lib_brass_loose")), Vector3(0, 1.575, 0), _star)
	handle("Pull the star", Vector3(0.22, 0.3, 0.22), Vector3(0, 1.6, 0), func(_p: Player) -> void: pull(), _star)
	_now = phase
	_show()


func pull() -> void:
	phase = (phase + 1) % PHASES
	sound("lib_children_pull", _star.position + Vector3(0, 1.6, 0), -6.0)
	Captions.say(self, NAMES[phase], 2.5)
	var tween := create_tween()
	tween.tween_property(_star, ^"position:y", -0.07, 0.09)
	tween.tween_property(_star, ^"position:y", 0.0, 0.25)


func _process(delta: float) -> void:
	var goal := float(phase)
	if is_equal_approx(_now, goal):
		return
	if goal < _now:
		goal += PHASES # Always onward.
	_now = move_toward(_now, goal, delta * 1.1)
	if is_equal_approx(_now, goal):
		_now = float(phase)
	_show()


func _show() -> void:
	for i: int in _paints.size():
		_paints[i].set_shader_parameter(&"age", fposmod((_now + (i - 2) * 0.55) / PHASES, 1.0))


func capture() -> Variant:
	return phase


func restore(state: Variant) -> void:
	phase = int(state) % PHASES
	_now = phase
	_show()
