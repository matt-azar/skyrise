extends Prop
## Switch it on, let the kettle heat, and wait for the popping to slow. Then
## scoop a bag.

const PILE := 360
const BAGFUL := 70
const HEATING := 7.0
const POPPING := 15.0

var pile := 230
var running := false

var _heat := 0.0
var _kernels: MultiMeshInstance3D
var _hopping: CPUParticles3D
var _lid: Node3D
var _kettle_loop: AudioStreamPlayer3D
var _glow: OmniLight3D
var _switch: Interactable
var _scoop: Interactable
var _switch_mesh: Node3D
var _lit: MeshInstance3D # The switch's lamp, burning.
var _next_pop := 0.0

static var _kernel: Mesh


func _ready() -> void:
	remember()
	if _kernel == null:
		_kernel = BowlingAssembly.model("popcorn", "kernel")
	var signs := BowlingAssembly.new()
	signs.text("Popcorn", 0.13, Vector3(0, 1.62, 0.2275), "#efe2c6 r0.5", "script")
	signs.text("HOT", 0.05, Vector3(-0.19, 0.42, 0.249), "#d4622a r0.5", "bold")
	signs.text("SALTED", 0.05, Vector3(0.17, 0.42, 0.249), "#d4622a r0.5", "bold")
	# The bags, folded flat beside the machine
	for i: int in 12:
		signs.box(Vector3(0.12, 0.004, 0.2), Vector3(0.45, 0.848 + i * 0.0045, 0.02 + 0.004 * sin(i * 3.0)), "#efe8d6 r0.9" if i % 2 else "#e6dcc4 r0.9", Vector3(0, sin(i * 5.0) * 4.0, 0))
	for x: float in [-0.04, 0.0, 0.04]:
		signs.box(Vector3(0.014, 0.0006, 0.2), Vector3(0.45 + x, 0.9002, 0.02), "#1d6b6e r0.9")
	part(signs.build(), Vector3.ZERO)
	var pot := BowlingAssembly.new()
	pot.lathe([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.09, 0.012), Vector2(0.096, 0.09), Vector2(0.1, 0.095), Vector2(0.1, 0.1), Vector2(0.092, 0.1), Vector2(0.088, 0.02), Vector2(0, 0.012)], Vector3(0, 1.2, -0.02), "chrome", Vector3.ZERO, 28)
	pot.tube([Vector3(-0.1, 1.25, -0.02), Vector3(-0.2, 1.255, -0.02), Vector3(-0.3, 1.255, -0.02)], 0.009, "#23211f r0.5")
	pot.tube([Vector3(0.1, 1.27, -0.02), Vector3(0.17, 1.29, 0.02), Vector3(0.17, 1.29, 0.08)], 0.007, "chrome")
	pot.ball(Vector3(0.03, 0.03, 0.03), Vector3(0.17, 1.29, 0.09), "#d4622a r0.35")
	part(pot.build(), Vector3.ZERO)
	_lid = pivot(Vector3(-0.1, 1.302, -0.02))
	lathe([Vector2(0.1, 0), Vector2(0.1, 0.004), Vector2(0.03, 0.018), Vector2(0.018, 0.02), Vector2(0, 0.02)], Vector3(0.1, 0, 0), "chrome", _lid)
	_kernels = MultiMeshInstance3D.new()
	_kernels.multimesh = MultiMesh.new()
	_kernels.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_kernels.multimesh.mesh = _kernel
	_kernels.multimesh.instance_count = PILE
	_kernels.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_kernels.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i: int in PILE:
		_kernels.multimesh.set_instance_transform(i, _rest(i))
	add_child(_kernels)
	_hopping = CPUParticles3D.new()
	_hopping.position = Vector3(0.02, 1.31, -0.02)
	_hopping.mesh = _kernel
	_hopping.emitting = false
	_hopping.amount = 16
	_hopping.lifetime = 0.55
	_hopping.randomness = 0.6
	_hopping.direction = Vector3(0.3, 1, 0.4)
	_hopping.spread = 50.0
	_hopping.initial_velocity_min = 0.45
	_hopping.initial_velocity_max = 0.95
	_hopping.gravity = Vector3(0, -5.5, 0)
	_hopping.angular_velocity_min = -300.0
	_hopping.angular_velocity_max = 300.0
	_hopping.particle_flag_rotate_y = true
	_hopping.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_hopping)
	_kettle_loop = loop("loop_bowling_kettle", Vector3(0, 1.25, 0), -14.0, 9.0)
	_glow = lamp(Vector3(0, 1.43, 0.08), Color("ffc070"), 0.55, 1.3)
	_make_switch()
	_scoop = handle("", Vector3(0.6, 0.35, 0.04), Vector3(0, 1.045, 0.245), _fill_bag)
	handle("Take a bag of popcorn", Vector3(0.18, 0.12, 0.26), Vector3(0.45, 0.88, 0.02), _fill_bag)
	_show()


## A plate over the glass, below the sign. The kettle hangs behind it, and pointing at the
## kettle works it too: only the lower glass, with the heap behind it, is for the scoop.
func _make_switch() -> void:
	var plate := BowlingAssembly.new()
	plate.rounded(Vector3(0.6, 0.09, 0.014), 0.006, Vector3(0, 1.43, 0.241), "chrome")
	plate.rounded(Vector3(0.58, 0.072, 0.004), 0.002, Vector3(0, 1.43, 0.2485), "#1b1a19 r0.5")
	plate.text("KETTLE", 0.05, Vector3(-0.17, 1.43, 0.2512), "#efe2c6 r0.5", "bold")
	plate.text("ON", 0.022, Vector3(0.105, 1.446, 0.2512), "#efe2c6 r0.5", "bold")
	plate.text("OFF", 0.022, Vector3(0.105, 1.416, 0.2512), "#efe2c6 r0.5", "bold")
	plate.rounded(Vector3(0.06, 0.066, 0.008), 0.003, Vector3(0.045, 1.43, 0.252), "chrome")
	plate.lathe([Vector2(0, 0), Vector2(0.021, 0), Vector2(0.021, 0.006), Vector2(0.016, 0.009), Vector2(0, 0.009)], Vector3(0.21, 1.43, 0.25), "chrome", Vector3(90, 0, 0))
	plate.ball(Vector3(0.028, 0.028, 0.02), Vector3(0.21, 1.43, 0.259), "#5a2a12 r0.25")
	part(plate.build(), Vector3.ZERO)
	_switch_mesh = pivot(Vector3(0.045, 1.43, 0.256))
	rounded(Vector3(0.042, 0.052, 0.018), 0.005, Vector3.ZERO, "#c22a20 r0.3", _switch_mesh)
	_switch_mesh.rotation.x = 0.25
	_lit = part(Shapes.sphere(Vector3(0.03, 0.03, 0.022), Blocks.material("#ffa030 r0.3 g3")), Vector3(0.21, 1.43, 0.259))
	_lit.hide()
	_switch = handle("Start the kettle", Vector3(0.62, 0.5, 0.06), Vector3(0, 1.47, 0.255), func(_player: Player) -> void: _run(not running))


func capture() -> Variant:
	return pile


func restore(state: Variant) -> void:
	pile = int(state)
	_show()


## Where a kernel comes to rest in the heap, the first ones lowest.
func _rest(i: int) -> Transform3D:
	var layer := float(i) / PILE
	var around := i * 2.39996
	var out := sqrt(fposmod(i * 0.7548777, 1.0)) * (1.0 - layer * 0.4)
	var at := Vector3(cos(around) * out * 0.26, 0.896 + layer * 0.2 * (1.15 - out * out * 0.8), sin(around) * out * 0.185)
	return Transform3D(Basis.from_euler(Vector3(i * 1.3, i * 2.1, i * 0.7)).scaled(Vector3.ONE * (1.25 + 0.3 * sin(i * 4.0))), at)


func _show() -> void:
	_kernels.multimesh.visible_instance_count = pile
	_scoop.prompt = "Scoop a bag" if pile >= BAGFUL else "Popcorn. Mostly gone"


func _run(now: bool) -> void:
	running = now
	_switch.prompt = "Stop the kettle" if now else "Start the kettle"
	_switch_mesh.rotation.x = -0.25 if now else 0.25
	_lit.visible = now
	sound("bowling_switch", _switch_mesh.position, -8.0)
	if now:
		_heat = 0.0
		_kettle_loop.play()
		fact("bowling_popcorn")
	else:
		_kettle_loop.stop()
		_hopping.emitting = false
		create_tween().tween_property(_lid, "rotation:z", 0.0, 0.3)


func _process(delta: float) -> void:
	if not running:
		return
	_heat += delta
	_kettle_loop.volume_db = lerpf(-24.0, -12.0, clampf(_heat / HEATING, 0, 1))
	if _heat < HEATING:
		return
	var through := (_heat - HEATING) / POPPING
	if through >= 1.0:
		_run(false)
		Captions.say(self, "The popcorn is done.")
		return
	_hopping.emitting = true
	_lid.rotation.z = 0.35 + 0.12 * sin(_heat * 23.0)
	_next_pop -= delta
	if _next_pop <= 0.0: # Slow, then all at once, then slow.
		var rush := sin(through * PI)
		_next_pop = randf_range(0.04, 0.1) + (1.0 - rush) * randf_range(0.05, 0.5)
		sound("bowling_pop", Vector3(0, 1.3, 0), randf_range(-14.0, -7.0), randf_range(0.8, 1.3))
		if pile < PILE:
			pile = mini(pile + randi_range(3, 7), PILE)
			_show()


func _fill_bag(player: Player) -> void:
	if pile < BAGFUL:
		Captions.say(self, "There isn't enough for a bag. You can start the kettle.")
		return
	pile -= BAGFUL
	_show()
	sound("bowling_scoop", Vector3(0, 1.0, 0.2), -8.0)
	var bag := Held.new(&"popcorn", "Popcorn", Vector3(0.12, 0.2, 0.09))
	bag.pose = Transform3D(Basis.from_euler(Vector3(0.25, 0.3, 0)), Vector3(0.17, -0.33, -0.42))
	bag.data = {"handfuls": 8}
	var paper := BowlingAssembly.new()
	paper.lathe([Vector2(0, 0), Vector2(0.056, 0), Vector2(0.076, 0.165), Vector2(0.074, 0.165), Vector2(0.066, 0.1), Vector2(0, 0.1)], Vector3.ZERO, "#f2ead8 r0.9", Vector3(0, 45, 0), 4)
	for side: int in 4:
		for i: int in 3:
			paper.prism(PackedVector2Array([Vector2(-0.006 + (i - 1) * 0.026, 0.0), Vector2(0.006 + (i - 1) * 0.026, 0.0), Vector2(0.008 + (i - 1) * 0.035, 0.164), Vector2(-0.008 + (i - 1) * 0.035, 0.164)]), 0.0006, Basis(Vector3.UP, side * PI / 2.0) * Vector3(0, 0, 0.0402), "#1d6b6e r0.9", Vector3(4.9, side * 90, 0))
	part(paper.build(), Vector3.ZERO, bag)
	var top := MultiMeshInstance3D.new()
	top.name = "Top"
	top.multimesh = MultiMesh.new()
	top.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	top.multimesh.mesh = _kernel
	top.multimesh.instance_count = 40
	for i: int in 40:
		var out := sqrt(fposmod(i * 0.7548777, 1.0)) * 0.045
		top.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(i, i * 2.0, i * 0.5)).scaled(Vector3.ONE * 1.3), Vector3(cos(i * 2.4) * out, 0.146 + (0.045 - out) * 0.75 + 0.006 * sin(i), sin(i * 2.4) * out)))
	bag.add_child(top)
	bag.verb = "Eat a handful"
	bag.on_use = func(by: Player) -> void: _eat(bag, by)
	Hands.of(player).take(bag)


static func _eat(bag: Held, player: Player) -> void:
	bag.data.handfuls -= 1
	Sounds.play(player.camera, "bowling_crunch", Vector3(0, -0.1, -0.3), -8.0, randf_range(0.9, 1.1))
	var top := bag.get_node(^"Top") as MultiMeshInstance3D
	top.position.y = -0.011 * (8 - int(bag.data.handfuls))
	if int(bag.data.handfuls) == 7:
		Captions.say(player, "It is warm and salty.")
	elif int(bag.data.handfuls) <= 0:
		Hands.of(player).discard()
		Captions.say(player, "The bag is empty.")
