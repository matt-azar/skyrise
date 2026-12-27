class_name D91Thing
extends Prop
## Something to find on Mars. `what` says which: "horn", "sword", "bread" or "florence".

@export var what := "horn"

const FLORENCE_BELL := Vector3(0.4, 1.46, -0.12) # The tower that struck the hours.
const PANES := 4 # To each house, and they go right through it.
const LOAF := Vector3(0, 3.96, 0)

var quarters: Array[Node3D] = [] ## What is left of the bread.
var lit := 0.0 ## How much of old Florence has its lamps lit, from 0 to 1.
var ringing := 0.0

var _sword: Node3D
var _steel: ShaderMaterial
var _windows: MultiMeshInstance3D
var _rows: Array = []
var _lighting := false
var _salt: FinaleSouls
var _salt_time := -1.0
var _time := 0.0


func _ready() -> void:
	match what:
		"horn":
			_add_horn()
		"sword":
			_add_sword()
		"bread":
			_add_bread()
		"florence":
			_add_florence()


func _process(delta: float) -> void:
	_time += delta
	if ringing > 0.0:
		ringing = maxf(ringing - delta / 6.0, 0.0)
		var much := ringing * ringing
		_sword.rotation.z = sin(_time * 47.0) * 0.022 * much
		_steel.set_shader_parameter(&"glow", Color(0.9, 0.88, 1.0) * much * 1.4)
	if _lighting and lit < 1.0:
		lit = minf(lit + delta / 5.0, 1.0)
		_show_windows()
	if _salt_time >= 0.0:
		_salt_time += delta
		for i: int in _salt.places.size():
			var t := maxf(_salt_time - i * 0.02, 0.0)
			var a := i * 2.4
			_salt.put(i, LOAF + Vector3(cos(a) * (0.05 + 0.24 * t), maxf(0.16 + 0.5 * t - 2.2 * t * t, 0.03), sin(a) * (0.05 + 0.24 * t)))
			_salt.tint(i, Color(1.0, 0.96, 0.92), 1.0 - smoothstep(0.7, 1.6, t))
		if _salt_time > 2.5:
			_salt_time = -1.0


func _put(model: String, values: Dictionary, solid := true, under: Node3D = self) -> MeshInstance3D:
	var made := part(D91Company.carved(model), Vector3.ZERO, under)
	made.material_override = D91Mars.of(self).stone(values)
	made.visibility_range_end = 0.0
	if solid:
		_stop(D91Company.carved(model, true).create_trimesh_shape())
	return made


func _stop(shape: Shape3D, at := Vector3.ZERO) -> void:
	var made := CollisionShape3D.new()
	made.shape = shape
	made.position = at
	add_child(made)


## Orlando's horn, on the stone where he put it down.
func _add_horn() -> void:
	_put("d91_block", {"shine": 0.3, "meters": 1.4, "depth": 0.5})
	_put("d91_horn", {"tint": Color("#d8c3a0"), "second_tint": Color("#a88a66"), "shine": 0.35, "meters": 0.8, "depth": 0.12, "bright": 1.2}, false)
	handle("Sound the horn", Vector3(1.5, 0.5, 0.8), Vector3(0, 1.1, -0.05), func(_player: Player) -> void:
		if D91Mars.of(self).joining < 0.0:
			sound("d91_horn", Vector3(0, 1.2, 0), 2.0)
			D91Mars.of(self).answer())


## A sword that somebody left standing in the rock.
func _add_sword() -> void:
	_put("d91_block", {"shine": 0.3, "meters": 1.4, "depth": 0.5})
	_sword = pivot(Vector3(0, 0.75, 0))
	_steel = FinaleFigures.stone(Color("#c3c8dc"), 0.25, 0.7, 0.0)
	_steel.set_shader_parameter(&"shine", 1.1)
	_steel.set_shader_parameter(&"rim", 0.5)
	var blade := part(D91Company.carved("d91_sword"), Vector3(0, 0.95, 0), _sword)
	blade.material_override = _steel
	blade.scale = Vector3.ONE * 1.25
	blade.rotation.z = 0.05
	handle("Touch the sword", Vector3(0.5, 1.4, 0.4), Vector3(0, 1.6, 0), func(_player: Player) -> void:
		ringing = 1.0
		sound("d91_sword", Vector3(0, 1.6, 0), 0.0)
		D91Mars.of(self).answer())


## "How savoureth of salt the bread of others, and how hard a road the going down and up another's stairs."
func _add_bread() -> void:
	_put("d91_others", {"tint": Color("#e0917c"), "second_tint": Color("#b0605c"), "meters": 1.8, "depth": 0.45, "bright": 1.9, "shine": 0.2}, false)
	_stop((D91Company.carved("d91_others_way", true)).create_trimesh_shape())
	var pillar := CylinderShape3D.new()
	pillar.radius = 0.45
	pillar.height = 3.9
	_stop(pillar, Vector3(0, 1.95, 0))
	var plate := _put("d91_plate", {"tint": Color("#cfc6c0"), "second_tint": Color("#9d9290"), "meters": 0.5, "depth": 0.1}, false)
	plate.position = LOAF
	for i: int in 4:
		var turn := pivot(LOAF + Vector3(0, 0.012, 0))
		turn.rotation.y = TAU * i / 4.0
		_put("d91_bread", {"tint": Color("#c9a877"), "second_tint": Color("#b08c5c"), "gold": Color("#7a3f16"), "meters": 0.25, "depth": 0.5}, false, turn) # The crust is what is painted gold.
		quarters.append(turn)
	var grains: Array[Vector3] = []
	for i: int in 26:
		grains.append(LOAF)
	_salt = FinaleSouls.crowd(grains, Color.WHITE, 0.035)
	_salt.value(&"drift", 0.0)
	_salt.value(&"least", 0.001)
	add_child(_salt)
	for i: int in grains.size():
		_salt.tint(i, Color.WHITE, 0.0)
	var made := handle("Eat the bread", Vector3(0.6, 0.35, 0.6), LOAF + Vector3(0, 0.12, 0), func(_player: Player) -> void: pass)
	made.used.connect(func(_player: Player) -> void:
		if quarters.is_empty():
			return
		(quarters.pop_back() as Node3D).queue_free()
		sound("bite", LOAF, -4.0)
		_salt_time = 0.0
		if quarters.is_empty():
			made.enabled = false
			made.collision_layer = 0)


## Florence "within the ancient boundary, from which she taketh still her tierce and nones".
func _add_florence() -> void:
	_put("d91_florence", {"tint": Color("#c8705a"), "second_tint": Color("#96463f"), "meters": 0.6, "depth": 0.25, "bright": 1.9, "shine": 0.25})
	_rows = Building.read_json(D91Company.PLACES).windows
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	var pane := BoxMesh.new()
	pane.size = Vector3.ONE
	many.mesh = pane
	many.instance_count = _rows.size() * PANES
	_windows = MultiMeshInstance3D.new()
	_windows.multimesh = many
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(4.2, 2.1, 0.6)
	glow.vertex_color_use_as_albedo = true
	_windows.material_override = glow
	_windows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_windows)
	_show_windows()
	handle("Ring the bell", Vector3(0.24, 0.34, 0.24), FLORENCE_BELL, func(_player: Player) -> void:
		sound("d91_bell", FLORENCE_BELL, 0.0)
		_lighting = true)


## The lamps are lit house by house, from the bell outward.
func _show_windows() -> void:
	for i: int in _rows.size():
		var row: Array = _rows[i]
		var at := Vector3(row[0], row[1], row[2])
		var far := Vector2(at.x - FLORENCE_BELL.x, at.z - FLORENCE_BELL.z).length()
		var before := 1.0 if (i * 7) % 10 < 4 else 0.0 # Some lamps are lit already.
		var on := maxf(before * 0.8, smoothstep(far * 0.55, far * 0.55 + 0.1, lit))
		for k: int in PANES:
			var through := Vector2(float(row[3]), float(row[4])) # Half as wide as the house, both ways.
			var aside := (0.45 if k < 2 else -0.45)
			var size := Vector3(through.x * 2.0 + 0.022, 0.024, 0.015) if k % 2 == 0 else Vector3(0.015, 0.024, through.y * 2.0 + 0.022)
			var off := Vector3(0, 0, aside * through.y) if k % 2 == 0 else Vector3(aside * through.x, 0, 0)
			_windows.multimesh.set_instance_transform(i * PANES + k, Transform3D(Basis.from_scale(size * maxf(on, 0.001)), at + off))
			_windows.multimesh.set_instance_color(i * PANES + k, Color(on, on, on))
