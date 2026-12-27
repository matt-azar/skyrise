class_name PopcornMachine
extends Prop
## A popcorn wagon. Start the kettle, wait, and scoop a tub. A full bin fills
## four tubs, and it stops by itself.

enum Stage {OFF, WARMING, POPPING}

const KERNELS := 520
const TUB := 130 # Kernels in one scoop.
const HEAP := 0.21 # Height of a full bin.
const WARM_UP := 6.0
const KETTLE := Vector3(0.0, 1.5, -0.02)
const BIN := Vector3(0.0, 0.925, 0.0)
const BIN_HALF := Vector2(0.36, 0.23)
const BITES := 9

var stage := Stage.OFF
var corn := 0.0 # Kernels in the bin.

var _heap: MultiMesh
var _mound: Node3D
var _kettle: Node3D
var _lid: Node3D
var _switch: Interactable
var _toggle_part: Node3D
var _lit: MeshInstance3D # The switch's lamp, burning.
var _door: Interactable
var _left := 0.0
var _until_pop := 0.0
var _heat: AudioStreamPlayer3D
var _flying: CPUParticles3D
var _light: OmniLight3D


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		var sign := words("POPCORN", 0.13, Vector3(0, 1.955, side * 0.337), Color(1.0, 0.86, 0.55), "round")
		sign.rotation.y = 0.0 if side > 0 else PI
	words("FRESH  -  HOT  -  ALWAYS", 0.05, Vector3(0, 0.5, 0.334), Color(0.95, 0.86, 0.66), "deco")
	_kettle = pivot(KETTLE)
	lathe([Vector2(0, -0.09), Vector2(0.11, -0.09), Vector2(0.15, -0.06), Vector2(0.155, 0.07), Vector2(0.163, 0.075), Vector2(0.163, 0.085)],
			Vector3.ZERO, "chrome", _kettle)
	_lid = pivot(Vector3(0, 0.085, -0.15), _kettle)
	lathe([Vector2(0.16, 0), Vector2(0.13, 0.02), Vector2(0.03, 0.032), Vector2(0, 0.033)], Vector3(0, 0, 0.15), "chrome", _lid)
	ball(0.014, Vector3(0, 0.042, 0.15), "plastic_black", _lid)
	tube([Vector3(0, 0.12, 0), Vector3(0, 0.27, 0)], 0.012, "chrome", _kettle)
	tube([Vector3(0.15, 0, 0), Vector3(0.24, 0.02, 0), Vector3(0.27, 0.02, 0)], 0.009, "chrome", _kettle)
	_make_heap()
	_flying = CPUParticles3D.new()
	_flying.mesh = _heap.mesh
	_flying.amount = 26
	_flying.lifetime = 0.46
	_flying.emitting = false
	_flying.position = KETTLE + Vector3.UP * 0.09
	_flying.direction = Vector3(0, 1, 0.1)
	_flying.spread = 50.0
	_flying.initial_velocity_min = 0.5
	_flying.initial_velocity_max = 0.95
	_flying.gravity = Vector3(0, -6.5, 0)
	_flying.angular_velocity_max = 500.0
	_flying.particle_flag_rotate_y = true
	add_child(_flying)
	_light = lamp(Vector3(0, 1.72, 0.08), Color(1.0, 0.76, 0.42), 0.9, 1.7)
	_heat = loop("loop_warmer", KETTLE, -14.0, 7.0)
	_make_switch()
	_door = handle("", Vector3(0.78, 0.5, 0.06), Vector3(0, 1.16, 0.33), _scoop)
	Blocks.light_from_probes(self)
	_update()


## A plate at the top of the glass. The kettle hangs behind it, and pointing at the kettle
## works it too. The doors below are for the scoop.
func _make_switch() -> void:
	rounded(Vector3(0.5, 0.075, 0.014), 0.005, Vector3(0, 1.735, 0.302), "brass")
	rounded(Vector3(0.48, 0.058, 0.004), 0.002, Vector3(0, 1.735, 0.3095), "#2a0609 r0.4")
	words("KETTLE", 0.046, Vector3(-0.12, 1.735, 0.3125), Color(1.0, 0.86, 0.55), "deco")
	words("ON", 0.02, Vector3(0.1, 1.75, 0.3125), Color(1.0, 0.86, 0.55), "deco")
	words("OFF", 0.02, Vector3(0.1, 1.722, 0.3125), Color(1.0, 0.86, 0.55), "deco")
	var collar := cylinder(0.02, 0.008, Vector3(0.055, 1.735, 0.314), "brass")
	collar.rotation.x = PI / 2.0
	_toggle_part = pivot(Vector3(0.055, 1.735, 0.314))
	tube([Vector3.ZERO, Vector3(0, 0, 0.03)], 0.006, "brass", _toggle_part)
	ball(0.009, Vector3(0, 0, 0.032), "brass", _toggle_part)
	ball(0.014, Vector3(0.18, 1.735, 0.312), "#5a2a12 r0.25")
	_lit = ball(0.015, Vector3(0.18, 1.735, 0.312), "#ffa030 r0.3 g3")
	_switch = handle("Start the kettle", Vector3(0.84, 0.62, 0.06), Vector3(0, 1.73, 0.33), func(_by: Player) -> void: _toggle())


## Kernels over a smooth mound. The whole heap rises as the bin fills.
func _make_heap() -> void:
	var chance := RandomNumberGenerator.new()
	chance.seed = 11
	_heap = MultiMesh.new()
	_heap.transform_format = MultiMesh.TRANSFORM_3D
	_heap.mesh = kernel_mesh()
	_heap.instance_count = KERNELS
	for i: int in KERNELS:
		var turn := Basis.from_euler(Vector3(chance.randf(), chance.randf(), chance.randf()) * TAU).scaled(Vector3.ONE * chance.randf_range(0.85, 1.35))
		var away := pow(chance.randf(), 0.36) # Closer together at the steep edge.
		var way := chance.randf() * TAU
		var at := Vector3(sin(way) * away * BIN_HALF.x, HEAP * sqrt(1.0 - away * away) + chance.randf() * 0.012, cos(way) * away * BIN_HALF.y)
		_heap.set_instance_transform(i, Transform3D(turn, at))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _heap
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mound = pivot(BIN)
	_mound.add_child(node)
	var under := Vector3(BIN_HALF.x, HEAP, BIN_HALF.y) * 2.0 * 0.97
	part(Shapes.sphere(under, Blocks.material("#d3b878 r1")), Vector3.ZERO, _mound)


## One popped kernel: a few soft lumps and a brown speck.
static func kernel_mesh() -> Mesh:
	var white := Blocks.material("#f3dfa6 r0.95")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lump: Vector4 in [Vector4(0, 0, 0, 0.022), Vector4(0.011, 0.005, 0.003, 0.017), Vector4(-0.008, 0.009, -0.006, 0.018), Vector4(0.001, -0.004, 0.012, 0.015)]:
		tool.append_from(Shapes.loose(Shapes.sphere(Vector3.ONE * lump.w, white, 6)), 0, Transform3D(Basis.IDENTITY, Vector3(lump.x, lump.y, lump.z)))
	tool.set_material(white)
	return tool.commit()


func _toggle() -> void:
	if stage != Stage.OFF:
		_set_stage(Stage.OFF)
	elif corn >= KERNELS:
		Captions.say(self, "The bin is full. Have some.")
	else:
		_set_stage(Stage.WARMING)
		_left = WARM_UP


func _set_stage(new_stage: Stage) -> void:
	if (stage == Stage.OFF) != (new_stage == Stage.OFF):
		sound("switch", _toggle_part.position, -8.0)
	stage = new_stage
	if stage == Stage.OFF:
		_heat.stop()
	elif not _heat.playing:
		_heat.play()
	_flying.emitting = stage == Stage.POPPING
	create_tween().tween_property(_lid, "rotation:x", -0.5 if stage == Stage.POPPING else 0.0, 0.3)
	_update()


func _process(delta: float) -> void:
	match stage:
		Stage.WARMING:
			_left -= delta
			if _left <= 0.0:
				_set_stage(Stage.POPPING)
		Stage.POPPING:
			corn = minf(corn + 27.0 * delta, KERNELS)
			_until_pop -= delta
			if _until_pop <= 0.0:
				_until_pop = randf_range(0.04, 0.17)
				sound("pop_%d" % randi_range(0, 2), KETTLE, randf_range(-14.0, -7.0), randf_range(0.85, 1.25))
			_kettle.position.x = sin(Time.get_ticks_msec() * 0.06) * 0.002
			if corn >= KERNELS:
				_set_stage(Stage.OFF)
				fact("popcorn_made")
			_update()


func _update() -> void:
	var full := corn / KERNELS
	var wide := lerpf(0.35, 1.0, pow(full, 0.3))
	_mound.scale = Vector3(wide, lerpf(0.14, 1.0, full), wide)
	_mound.visible = corn >= 1.0
	_lit.visible = stage != Stage.OFF
	_toggle_part.rotation.x = 0.5 if stage == Stage.OFF else -0.5
	_switch.prompt = "Start the kettle" if stage == Stage.OFF else "Stop the kettle"
	_door.prompt = "Scoop a tub of popcorn" if corn >= TUB else ("Warming up" if stage == Stage.WARMING else "Popping" if stage == Stage.POPPING else "Empty popcorn bin")


func _scoop(player: Player) -> void:
	if corn < TUB:
		Captions.say(self, "The kettle is warming up." if stage == Stage.WARMING else "Not enough yet." if stage == Stage.POPPING else "Start the kettle first.")
		return
	corn -= TUB
	sound("crunch", Vector3(0, 1.0, 0.2), -10.0, 0.7)
	Hands.of(player).take(tub())
	_update()


func capture() -> Variant:
	return corn


func restore(state: Variant) -> void:
	corn = float(state)
	_update()


# The tub ------------------------------------------------------------------

static func tub() -> Held:
	var item := Held.new(&"popcorn", "Popcorn", Vector3(0.14, 0.2, 0.14))
	item.verb = "Eat"
	item.mass = 0.12
	item.data = {"left": BITES}
	item.pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(14), deg_to_rad(24), 0)), Vector3(0.21, -0.36, -0.46))
	Blocks.add_mesh(item, "Tub", _tub_mesh(), Vector3.ZERO)
	var heap := MultiMesh.new()
	heap.transform_format = MultiMesh.TRANSFORM_3D
	heap.mesh = kernel_mesh()
	heap.instance_count = 64
	var chance := RandomNumberGenerator.new()
	chance.seed = 5
	for i: int in heap.instance_count:
		var away := sqrt(chance.randf())
		var way := chance.randf() * TAU
		var at := Vector3(sin(way) * away * 0.056, 0.034 * (1.0 - away * away) + chance.randf() * 0.008, cos(way) * away * 0.056)
		heap.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(chance.randf(), chance.randf(), chance.randf()) * TAU), at))
	var corn_node := MultiMeshInstance3D.new()
	corn_node.name = "Corn"
	corn_node.multimesh = heap
	corn_node.position.y = 0.175
	item.add_child(corn_node)
	item.on_use = _eat.bind(item)
	return item


static func _eat(player: Player, item: Held) -> void:
	item.data.left -= 1
	var left: int = item.data.left
	Sounds.play(item, "crunch", Vector3.ZERO, -8.0, randf_range(0.92, 1.1))
	var heap := item.get_node(^"Corn") as MultiMeshInstance3D
	var full := float(left) / BITES
	heap.position.y = lerpf(0.02, 0.175, full)
	heap.scale = Vector3.ONE * lerpf(0.72, 1.0, full) # The tub narrows.
	heap.visible = left > 0
	if left == 0:
		item.id = &"empty:tub"
		item.title = "Empty tub"
		item.verb = ""
		item.on_use = Callable()
	Hands.of(player).describe()


## A tapered square tub with red and cream stripes.
static func _tub_mesh() -> Mesh:
	const STRIPES := 5
	const LOW := 0.047
	const HIGH := 0.067
	const TOP := 0.18
	var mesh := ArrayMesh.new()
	for paint: int in 3: # Red, cream, and the inside.
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(Blocks.material(["#8f1418 r0.7", "#f2e6cc r0.7", "#d8c7a4 r0.9"][paint]))
		for side: int in 4:
			var turn := Basis(Vector3.UP, side * PI / 2.0)
			for i: int in STRIPES:
				if paint < 2 and i % 2 != paint:
					continue
				var a := i * 2.0 / STRIPES - 1.0
				var b := (i + 1) * 2.0 / STRIPES - 1.0
				var lift := 0.007 * sin(PI * (i + 0.5) / STRIPES)
				var corners: Array[Vector3] = [Vector3(a * LOW, 0, LOW), Vector3(b * LOW, 0, LOW), Vector3(b * HIGH, TOP + lift, HIGH), Vector3(a * HIGH, TOP + lift, HIGH)]
				var normal := turn * Vector3(0, -0.11, 1).normalized() * (-1.0 if paint == 2 else 1.0)
				var order := PackedInt32Array([0, 1, 2, 0, 2, 3] if paint == 2 else [0, 2, 1, 0, 3, 2])
				for corner: int in order:
					tool.set_normal(normal)
					tool.add_vertex(turn * (corners[corner] - Vector3(0, 0, 0.001 if paint == 2 else 0.0)))
		tool.commit(mesh)
	return mesh
