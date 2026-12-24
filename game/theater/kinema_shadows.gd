class_name KinemaShadows
extends Prop
## A shadow theater. Its audience is on the +Z side. The figures are worked from
## behind, between a lamp and the screen, and the show can be seen from either.

const MIDDLE := Vector3(0, 1.36, 0)
const SCREEN := Vector2(0.92, 0.56)
const LAMP := 0.62 # From the screen.
const SIZE := 0.3
const NEAR := 0.03
const FAR := 0.34
const NAMES: Array[String] = ["The cat", "The gentleman", "The bird"]
const START: Array[Vector3] = [Vector3(-0.26, -0.1, 0.04), Vector3(0.2, -0.1, 0.05), Vector3(-0.02, 0.07, 0.07)]
const ALONE := 24.0 # Seconds with the figures kept still.

## Where each figure is: across, up, and how far toward the lamp.
static var _cut: Shader

var figures: Array[Vector3] = START.duplicate()
var tilts: Array[float] = [0.0, 0.0, 0.1]
var held := 0
var from_front := true

var _stand: PropStation
var _screen: ShaderMaterial
var _paper: Array[Node3D] = []
var _still := 0.0
var _visitor := 0.0
var _sway := 0.0


func _ready() -> void:
	remember()
	_screen = KinemaSpinner.paint("kinema_shadows")
	_screen.set_shader_parameter(&"figures", KinemaSpinner.picture("puppets.png"))
	_screen.set_shader_parameter(&"town", KinemaSpinner.picture("town.png"))
	_screen.set_shader_parameter(&"size", SCREEN)
	part(KinemaSpinner.quad(SCREEN, _screen), MIDDLE)
	for i: int in 3:
		_paper.append(_puppet(i))
		await FloorManager.breathe(self)
	var flame := Blocks.paint("#ffe2a8 r0.5 g3.0")
	part(Shapes.sphere(Vector3(0.034, 0.062, 0.034), flame), MIDDLE + Vector3(0, 0, -LAMP))
	lamp(MIDDLE + Vector3(0, 0.02, -LAMP + 0.12), Color(1.0, 0.72, 0.4), 0.55, 1.5)
	_stand = station("Work the shadow theater", "Mouse  Move     [W] [S]  Nearer the lamp     [A] [D]  Tilt     [1] [2] [3]  Figures     [Space]  Other side",
			Vector3(1.0, 0.66, 0.5), MIDDLE + Vector3(0, 0, -0.1), MIDDLE + Vector3(0, 0, 1.0), MIDDLE)
	_stand.field_of_view = 52.0
	_stand.began.connect(_begin)
	_stand.pressed.connect(_feel)
	_show()
	Blocks.light_from_probes(self)


func _puppet(index: int) -> Node3D:
	var hand := pivot(MIDDLE)
	var black := ShaderMaterial.new()
	if _cut == null: # Shared, as each shader takes Godot 0.1 s.
		_cut = Shader.new()
		_cut.code = "shader_type spatial;
render_mode cull_disabled;
uniform sampler2D figures : filter_linear_mipmap;
uniform float which = 0.0;
void fragment() {
	ALBEDO = vec3(0.028, 0.022, 0.02);
	ROUGHNESS = 0.9;
	ALPHA = texture(figures, vec2((clamp(UV.x, 0.004, 0.996) + which) / 3.0, UV.y)).r;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}"
	black.shader = _cut
	black.set_shader_parameter(&"figures", KinemaSpinner.picture("puppets.png"))
	black.set_shader_parameter(&"which", float(index))
	part(KinemaSpinner.quad(Vector2.ONE * SIZE, black), Vector3.ZERO, hand)
	var stick := cylinder(0.003, 0.42, Vector3(0.0, -0.24, -0.006), "#8a6a40 r0.8", hand)
	stick.visibility_range_end = 10.0
	return hand


func _begin() -> void:
	var side := to_local(_stand.player.global_position).z
	_stand_at(side >= 0.0)
	_still = 0.0
	fact("shadow_theater")


func _stand_at(front: bool) -> void:
	from_front = front
	var eye := MIDDLE + (Vector3(0, 0.02, 1.12) if front else Vector3(0.0, 0.42, -1.0))
	_stand.view.transform = Transform3D(Basis.looking_at(MIDDLE - eye, Vector3.UP), eye - _stand.position)


func _feel(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		var side := 1.0 if from_front else -1.0
		move(Vector3(motion.relative.x * side, -motion.relative.y, 0) * 0.0009)
		return
	var picked := Captions.picked(event)
	if picked >= 0 and picked < figures.size():
		held = picked
		Captions.say(self, NAMES[held], 1.5)
	elif event is InputEventKey and event.is_action_pressed(&"fire") and (event as InputEventKey).physical_keycode == KEY_E:
		held = (held + 1) % figures.size()
		Captions.say(self, NAMES[held], 1.5)
	elif event.is_action_pressed(&"fire"):
		_stand_at(not from_front)
		sound("step_soft_%d" % randi_range(0, 7), Vector3(0, 0, 0), -12.0)
		_still = 0.0


func move(by: Vector3) -> void:
	var at := figures[held] + by
	figures[held] = Vector3(clampf(at.x, -0.44, 0.44), clampf(at.y, -0.24, 0.24), clampf(at.z, NEAR, FAR))
	_still = 0.0


func _process(delta: float) -> void:
	if not _stand.in_use() and _visitor == 0.0:
		return
	var stick := _stand.stick()
	if stick.y != 0.0:
		move(Vector3(0, 0, -stick.y * delta * 0.22))
	if stick.x != 0.0:
		tilts[held] = clampf(tilts[held] - stick.x * delta * 1.4 * (1.0 if from_front else -1.0), -0.9, 0.9)
		_still = 0.0
	_sway += delta
	_still += delta
	# Left alone, it gets a fourth shadow. There is no fourth figure.
	var wanted := 1.0 if _still > ALONE and from_front and _stand.in_use() else 0.0
	_visitor = move_toward(_visitor, wanted, delta * (0.16 if wanted > 0.0 else 3.0))
	_show()


func _show() -> void:
	var shadows: Array[Vector4] = []
	var looks: Array[Vector4] = []
	for i: int in figures.size():
		var at := figures[i]
		var breath := sin(_sway * 1.3 + i * 2.0) * 0.012
		_paper[i].position = MIDDLE + Vector3(at.x, at.y, -at.z)
		_paper[i].rotation.z = tilts[i] + breath
		var bigger := LAMP / (LAMP - at.z)
		shadows.append(Vector4(at.x * bigger, at.y * bigger, SIZE * bigger, tilts[i] + breath))
		looks.append(Vector4(i, 0.004 + (at.z - NEAR) * 0.17, 1.0, 1.0))
	shadows.append(Vector4(0.385 - _visitor * 0.03, -0.045, 0.46, 0.0))
	looks.append(Vector4(1, 0.05 - _visitor * 0.02, _visitor * 0.72, 1.0))
	_screen.set_shader_parameter(&"shadows", shadows)
	_screen.set_shader_parameter(&"looks", looks)
	_screen.set_shader_parameter(&"flame", 0.97 + 0.03 * sin(_sway * 9.0) * sin(_sway * 5.3))


func capture() -> Array:
	var kept: Array = []
	for i: int in figures.size():
		kept.append([figures[i].x, figures[i].y, figures[i].z, tilts[i]])
	return kept


func restore(state: Array) -> void:
	for i: int in mini(state.size(), figures.size()):
		figures[i] = Vector3(state[i][0], state[i][1], state[i][2])
		tilts[i] = state[i][3]
	_show()
