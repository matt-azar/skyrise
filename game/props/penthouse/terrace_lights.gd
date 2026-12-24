extends PenthouseTerraceProp
## Strings of bulbs over the terrace, from the wall to the posts, and their switch.
## The origin is the middle of the terrace.

const RUNS: Array[Array] = [ # From, to: x, y, z.
	[Vector3(5.8, 3.05, -4.6), Vector3(-5.72, 2.75, -5.0)],
	[Vector3(5.8, 3.05, -4.6), Vector3(-5.72, 2.75, 0.2)],
	[Vector3(5.8, 3.05, 0.4), Vector3(-5.72, 2.75, 0.2)],
	[Vector3(5.8, 3.05, 0.4), Vector3(-5.72, 2.75, 5.05)],
	[Vector3(5.8, 3.05, 4.9), Vector3(-5.72, 2.75, 5.05)],
]
const APART := 0.62
const SAG := 0.42
const SWITCH := Vector3(1.55, 1.2, -5.22)

var is_on := false

var _bulbs: Array[StandardMaterial3D] = []
var _lamps: Array[OmniLight3D] = []
var _switch: Interactable
var _toggle: MeshInstance3D


func _ready() -> void:
	remember()
	var glass := Shapes.sphere(Vector3(0.05, 0.07, 0.05), null, 10)
	for run: Array in RUNS:
		var path: Array[Vector3] = []
		for i: int in 17:
			path.append(_hang(run, i / 16.0))
		tube(path, 0.006, "#14110d r0.8")
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(0.9, 0.8, 0.6)
		paint.roughness = 0.2
		paint.emission = Color(1.0, 0.68, 0.34)
		_bulbs.append(paint)
		var count := floori((run[0] as Vector3).distance_to(run[1]) / APART)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = glass
		many.instance_count = count
		var caps := MultiMesh.new()
		caps.transform_format = MultiMesh.TRANSFORM_3D
		caps.mesh = Blocks.cylinder_mesh(Vector3(0.026, 0.035, 0.026), "pent_brass")
		caps.instance_count = count
		for i: int in count:
			var at := _hang(run, (i + 0.5) / count)
			many.set_instance_transform(i, Transform3D(Basis.IDENTITY, at + Vector3.DOWN * 0.06))
			caps.set_instance_transform(i, Transform3D(Basis.IDENTITY, at + Vector3.DOWN * 0.018))
		_show(many, paint)
		_show(caps, null)
	for at: Vector3 in [Vector3(-2.6, 2.3, -2.2), Vector3(-0.8, 2.3, 2.9)]:
		_lamps.append(lamp(at, Color("ffc07a"), 0.0, 7.5))
	rounded(Vector3(0.09, 0.13, 0.012), 0.005, SWITCH, "pent_brass")
	_toggle = rounded(Vector3(0.014, 0.034, 0.02), 0.005, SWITCH + Vector3(0, 0, 0.014), "#efe6d0 r0.4")
	_switch = handle("", Vector3(0.18, 0.24, 0.08), SWITCH + Vector3(0, 0, 0.03), func(_player: Player) -> void: _turn(not is_on))
	_turn(true, true) # Somebody left them on.


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	_turn(bool(state), true)


func _hang(run: Array, part_way: float) -> Vector3:
	return (run[0] as Vector3).lerp(run[1], part_way) + Vector3.DOWN * SAG * 4.0 * part_way * (1.0 - part_way)


func _show(many: MultiMesh, paint: Material) -> void:
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = paint
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _turn(now: bool, instant := false) -> void:
	is_on = now
	_switch.prompt = "Turn off the string lights" if now else "Turn on the string lights"
	_toggle.rotation.x = 0.4 if now else -0.4
	if instant:
		for i: int in _bulbs.size():
			_light_run(i, now)
		return
	sound("click", SWITCH, -8.0)
	fact("terrace_lights")
	var tween := create_tween() # One string after another.
	for i: int in _bulbs.size():
		tween.tween_callback(func() -> void:
			if is_on == now:
				_light_run(i, now))
		tween.tween_interval(0.14)


func _light_run(run: int, now: bool) -> void:
	_bulbs[run].emission_enabled = now
	_bulbs[run].emission_energy_multiplier = 5.0
	if run % 2 == 1:
		_lamps[run / 2].light_energy = 1.5 if now else 0.0
		_lamps[run / 2].visible = now
