extends LabFilesInside
## A day of weather, still going. The knob inside the lid moves it along.

const KINDS: Array[String] = ["Rain", "Snow", "Fair", "Storm"]

var kind := 0
var _cloud: MeshInstance3D
var _sun: MeshInstance3D
var _rain: MultiMeshInstance3D
var _snow: MultiMeshInstance3D
var _pool: MeshInstance3D
var _drift: MeshInstance3D
var _paint: StandardMaterial3D
var _hiss: AudioStreamPlayer3D
var _knob: Node3D
var _next := 2.0


func fill() -> void:
	var ground := BowlingAssembly.new()
	ground.box(Vector3(space.x - 0.02, 0.05, space.z - 0.04), Vector3(0, 0.025, 0), "#6c7a46 r0.95")
	for i: int in 60:
		ground.box(Vector3(0.004, 0.03 + 0.012 * (i % 3), 0.004), Vector3((fmod(i * 0.618, 1.0) - 0.5) * (space.x - 0.08), 0.06, (fmod(i * 0.414, 1.0) - 0.5) * (space.z - 0.1)), "#7f8f50 r0.95" if i % 2 else "#5c6a3a r0.95", Vector3((i * 31) % 30 - 15, 0, (i * 47) % 30 - 15))
	ground.box(Vector3(0.09, 0.07, 0.07), Vector3(-0.2, 0.085, -0.08), "#d8d0bc r0.8") # A house, for scale
	ground.prism(PackedVector2Array([Vector2(-0.055, 0), Vector2(0.055, 0), Vector2(0, 0.045)]), 0.08, Vector3(-0.2, 0.12, -0.08), "#7a3a2c r0.8")
	ground.tube([Vector3(0.24, 0.05, -0.12), Vector3(0.24, 0.12, -0.12)], 0.006, "#5a4630 r0.9")
	ground.ball(Vector3(0.09, 0.1, 0.09), Vector3(0.24, 0.16, -0.12), "#55683a r0.95")
	crate.part(ground.build(), Vector3.ZERO, self)
	_pool = crate.cylinder(0.075, 0.003, Vector3(0.05, 0.053, 0.08), "#7f939c r0.05 m0.3", self)
	_pool.scale.z = 0.6
	_drift = crate.box(Vector3(space.x - 0.03, 0.012, space.z - 0.05), Vector3(0, 0.057, 0), "#eef0ee r0.9", self)
	var puff := BowlingAssembly.new()
	for i: int in 13:
		var a := i * 2.4
		puff.ball(Vector3(0.2, 0.12, 0.17) * (1.0 - 0.04 * (i % 5)), Vector3(cos(a) * 0.045 * (1 + i % 5), space.y - 0.13 + 0.03 * sin(i * 1.7), sin(a) * 0.028 * (1 + i % 5)), "#ffffff r1", Vector3.ZERO, 10)
	_cloud = crate.part(puff.build(), Vector3.ZERO, self)
	_paint = LabFilesKit.own_paint(_cloud, Color("9aa2a6"), 0.0)
	_sun = crate.ball(0.045, Vector3(0.16, space.y - 0.13, -0.05), "#ffe9b0 g4", self)
	_rain = _fall(Vector3(0.0022, 0.05, 0.0022), 90, 1.9, Color("b8c6cc"), 0.0)
	_snow = _fall(Vector3.ONE * 0.007, 80, 0.32, Color("f4f6f6"), 1.0)
	_knob = crate.pivot(Vector3(space.x / 2 - 0.03, 0.2, space.z / 2 - 0.07), self)
	var dial := BowlingAssembly.new()
	dial.cylinder(0.026, 0.018, Vector3.ZERO, "#17130f r0.35", Vector3(0, 0, 90), 18)
	dial.box(Vector3(0.02, 0.022, 0.004), Vector3(-0.002, 0.014, 0), "#e4dfcd r0.5")
	crate.part(dial.build(), Vector3.ZERO, _knob)
	_hiss = crate.loop("loop_greenhouse_tiny_rain", Vector3(0, 0.3, 0), -9.0, 6.0, self)
	use("Turn the weather", Vector3(0.08, 0.1, 0.1), _knob.position + Vector3(-0.01, 0, 0.0), func(_player: Player) -> void:
		kind = (kind + 1) % KINDS.size()
		hear("lab_files_dial", -8.0)
		tell(KINDS[kind] + ".")
		_show()).name = "Knob"
	use("Put your hand in", Vector3(space.x - 0.2, space.y - 0.15, 0.2), Vector3(-0.05, space.y / 2, 0.1), func(_player: Player) -> void:
		tell(["It rains on your hand. It is warmer than the room.", "One flake lands and will not melt.", "A very small noon. You can feel it on one finger.", "Your hair stands up. You take your hand out."][kind])).name = "Hand"
	_show()


func _fall(size: Vector3, count: int, speed: float, tint: Color, sway: float) -> MultiMeshInstance3D:
	var drop := BoxMesh.new()
	drop.size = size
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/props/secret_lab/files_rain.gdshader") as Shader
	paint.set_shader_parameter("high", space.y - 0.2)
	paint.set_shader_parameter("speed", speed)
	paint.set_shader_parameter("tint", tint)
	drop.material = paint
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = drop
	many.instance_count = count
	for i: int in count:
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3((fmod(i * 0.618, 1.0) - 0.5) * 0.52, 0.07, (fmod(i * 0.757, 1.0) - 0.5) * 0.34)))
		many.set_instance_custom_data(i, Color(fmod(i * 0.31, 1.0), fmod(i * 0.77, 1.0), sway))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.custom_aabb = AABB(Vector3(-0.4, 0, -0.3), Vector3(0.8, 0.8, 0.6))
	add_child(node)
	return node


func _show() -> void:
	_rain.visible = kind in [0, 3]
	_snow.visible = kind == 1
	_drift.visible = kind == 1
	_pool.visible = kind in [0, 3]
	_sun.visible = kind == 2
	_paint.albedo_color = [Color("9aa2a6"), Color("b9bec0"), Color("f0f0ea"), Color("565c64")][kind]
	_knob.rotation.x = kind * 1.2
	if kind in [0, 3] and crate.is_open:
		_hiss.play()
	else:
		_hiss.stop()


func reach(on: bool) -> void:
	super(on)
	if _hiss != null:
		_show()


func _process(delta: float) -> void:
	if not is_seen(6.0):
		_hiss.stop()
		return
	if kind in [0, 3] and not _hiss.playing:
		_hiss.play()
	_cloud.position.x = sin(Time.get_ticks_msec() * 0.0004) * 0.015
	_paint.emission_energy_multiplier = move_toward(_paint.emission_energy_multiplier, 0.0, delta * 9.0)
	_next -= delta
	if kind == 3 and _next <= 0.0:
		_next = randf_range(2.5, 6.0)
		_paint.emission = Color("dfe6ff")
		_paint.emission_energy_multiplier = 2.2
		hear("tv_foley_thunder_small", -10.0, 1.3)


func capture() -> Variant:
	return kind


func restore(state: Variant) -> void:
	kind = int(state)
	_show()
