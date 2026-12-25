class_name LullAlleyRain
extends Prop
## Rain on a tin awning, from a pipe with holes in it. A tank fills and empties, so it starts and
## stops by itself for as long as the valve is open.

const GROUP := &"jazz_alley_rain"
const VALVE := Vector3(-1.55, 1.2, 0.15)
const WORDS: Array[String] = ["shut", "open a little", "open"]

## 0 is shut, 1 a drizzle and 2 a downpour.
var valve := 2
## True while water is falling.
var falling := false

var _drops: Array[ShaderMaterial] = []
var _nodes: Array[MultiMeshInstance3D] = []
var _noise: AudioStreamPlayer3D
var _wheel: Node3D
var _needle: Node3D
var _turn: Interactable
var _left := 8.0
var _tank := true
var _amount := 0.0


static func of(node: Node) -> LullAlleyRain:
	return node.get_tree().get_first_node_in_group(GROUP) as LullAlleyRain if node.is_inside_tree() else null


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	for edge: int in 2:
		var paint := ShaderMaterial.new()
		paint.shader = load("res://game/props/jazz_club/alley/rain.gdshader")
		paint.set_shader_parameter(&"edge", float(edge))
		var streak := QuadMesh.new()
		streak.size = Vector2.ONE
		streak.center_offset = Vector3(0, 0.5, 0)
		streak.material = paint
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = streak
		many.instance_count = 130 if edge == 0 else 110
		for i: int in many.instance_count:
			many.set_instance_transform(i, Transform3D.IDENTITY)
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.custom_aabb = AABB(Vector3(-1.5, 0, 0.1), Vector3(3.0, 5.1, 1.9))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_drops.append(paint)
		_nodes.append(node)
	_noise = loop("loop_jazz_alley_rain", Vector3(0, 2.7, 0.9), -40.0, 18.0)
	_wheel = pivot(VALVE)
	_wheel.rotation.x = PI / 2.0
	var rim := PackedVector3Array()
	for i: int in 19:
		rim.append(Vector3(cos(TAU * i / 18.0), 0, sin(TAU * i / 18.0)) * 0.06)
	part(Shapes.tube(rim, 0.009, Blocks.material("#8e2f24 r0.45"), 6), Vector3.ZERO, _wheel)
	for i: int in 3:
		var way := Vector3(cos(TAU * i / 3.0), 0, sin(TAU * i / 3.0)) * 0.06
		tube([Vector3.ZERO, way], 0.006, "#8e2f24 r0.45", _wheel)
	cylinder(0.01, 0.08, Vector3(0, -0.04, 0), "#b8924e r0.32 m0.9", _wheel)
	var dial := pivot(Vector3(-1.55, 1.545, 0.112))
	cylinder(0.044, 0.002, Vector3.ZERO, "#efe6cc r0.5", dial).rotation.x = PI / 2.0
	_needle = pivot(Vector3(0, 0, 0.003), dial)
	box(Vector3(0.004, 0.034, 0.001), Vector3(0, 0.014, 0), "#a02a20 r0.5", _needle)
	_turn = handle("", Vector3(0.3, 0.6, 0.24), VALVE + Vector3(0, 0.12, 0), func(_by: Player) -> void: turn())
	_show()


func turn() -> void:
	valve = (valve + 1) % 3
	sound("greenhouse_valve", VALVE, -8.0)
	create_tween().tween_property(_wheel, ^"rotation:z", _wheel.rotation.z - (TAU * 0.7 if valve > 0 else -TAU * 1.4), 0.7).set_trans(Tween.TRANS_SINE)
	_tank = true
	_left = randf_range(50.0, 90.0)
	_show()


## Keeps it dry for some seconds.
func hold_off(seconds: float) -> void:
	_tank = false
	_left = maxf(seconds, 1.0)
	_show()


func _show() -> void:
	falling = _tank and valve > 0
	_turn.prompt = ["Make it rain", "Make it pour", "Shut off the rain"][valve]
	create_tween().tween_property(_needle, ^"rotation:z", lerpf(1.9, -1.9, valve / 2.0 * (1.0 if _tank else 0.15)), 0.6)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_tank = not _tank
		_left = randf_range(70.0, 130.0) if _tank else randf_range(25.0, 50.0)
		_show()
	var wanted := [0.0, 0.35, 1.0][valve] as float if falling else 0.0
	if _amount == wanted:
		return
	_amount = move_toward(_amount, wanted, delta * 0.45)
	_nodes[0].visible = _amount > 0.01
	_nodes[1].visible = _amount > 0.01
	_drops[0].set_shader_parameter(&"rain", _amount)
	_drops[1].set_shader_parameter(&"rain", _amount * 0.9)
	LullAlleyPuddle.tell(self, &"rain", _amount)
	_noise.volume_db = lerpf(-30.0, -5.0, sqrt(_amount))
	if _amount > 0.01 and not _noise.playing:
		_noise.play()
	elif _amount <= 0.01:
		_noise.stop()


func capture() -> Variant:
	return valve


func restore(state: Variant) -> void:
	valve = clampi(int(state), 0, 2)
	_show()
