extends Prop
## A glove box with no air in it, some gray dust, and a sprig of ivy. It grows when nobody is looking.

const DUST_AT := 0.9
const REACH := Vector3(0.36, 0.14, 0.17)
const MOST := 26

var leaves := 5
var touched := 0

var _station: PropStation
var _gloves: Array[Node3D] = []
var _at := Vector3(0.12, 0.2, 0.08)
var _plant: Node3D
var _nod := 0.0
var _is_pressing := false
var _away := 0.0


func _ready() -> void:
	box(Vector3(1.04, 0.03, 0.56), Vector3(0, DUST_AT + 0.012, 0), "#6f6c67 r1")
	for heap: Vector3 in [Vector3(-0.3, 0.12, -0.08), Vector3(0.3, 0.16, -0.12), Vector3(0.02, 0.2, -0.06)]:
		part(Shapes.sphere(Vector3(heap.y * 2.0, 0.07, heap.y * 1.6), Blocks.material("#78746e r1")), Vector3(heap.x, DUST_AT + 0.02, heap.z))
	# The sloping window and the two rings that the gloves are sealed to.
	var glass := part(Blocks.box_mesh(Vector3(1.06, 0.5, 0.012), "#d8e8e4 r0.04 a0.12"), Vector3(0, 1.28, 0.235))
	glass.rotation.x = -0.42
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: float in [-1.0, 1.0]:
		var ring := lathe([Vector2(0.09, 0), Vector2(0.115, 0), Vector2(0.115, 0.03), Vector2(0.09, 0.035)], Vector3(side * 0.24, 0.985, 0.34), "#d2571e r0.5")
		ring.rotation.x = PI / 2.0
		var glove := pivot(Vector3.ZERO)
		_make_glove(glove, side)
		_gloves.append(glove)
	words("SAMPLE 7", 0.034, Vector3(-0.38, 1.02, 0.347), Color("2a2d2e"), "sign")
	words("No air. No water. Gray dust only.", 0.0135, Vector3(-0.38, 0.985, 0.347), Color("26241f"), "typed")
	words("Do not water it.", 0.02, Vector3(-0.38, 0.955, 0.347), Color("a8371f"), "hand")
	cylinder(0.045, 0.02, Vector3(0.44, 1.0, 0.35), "#f2f0e4 r0.5").rotation.x = PI / 2.0
	box(Vector3(0.003, 0.034, 0.002), Vector3(0.427, 0.995, 0.362), "#c22a1a r0.5").rotation.z = 2.1
	words("AIR", 0.012, Vector3(0.44, 1.018, 0.362), Color("222222"), "sign")
	_plant = pivot(Vector3(0.02, DUST_AT + 0.05, -0.06))
	_station = station("Put your hands in the gloves", "[W] [A] [S] [D] or [Mouse]  Move your hands     [Space]  Touch     [Esc]  Take them out", Vector3(1.1, 0.75, 0.2), Vector3(0, 1.2, 0.3), Vector3(0, 1.56, 0.58), Vector3(0, 0.99, -0.06))
	_station.field_of_view = 52.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			_move((event as InputEventMouseMotion).screen_relative * 0.0009))
	_station.began.connect(set_process.bind(true))
	remember()
	_grow()
	_reach(0.0)


func _make_glove(glove: Node3D, side: float) -> void:
	var rubber := "#26292a r0.55"
	rounded(Vector3(0.085, 0.045, 0.1), 0.02, Vector3(0, 0, 0), rubber, glove)
	for i: int in 4:
		var x := -0.032 + i * 0.0215
		tube([Vector3(x, 0, -0.04), Vector3(x, 0.004, -0.085), Vector3(x * 0.9, -0.018, -0.118 - (0.008 if i in [1, 2] else 0.0))], 0.0115, rubber, glove)
	tube([Vector3(-side * 0.035, 0, 0.02), Vector3(-side * 0.066, -0.002, -0.02), Vector3(-side * 0.062, -0.014, -0.055)], 0.013, rubber, glove)
	tube([Vector3(0, 0, 0.04), Vector3(0, 0.006, 0.13), Vector3(0, 0.01, 0.22), Vector3(0, 0.0, 0.34)], 0.05, rubber, glove)


## A stem that winds over the dust, with a leaf at every step.
func _grow() -> void:
	for old: Node in _plant.get_children():
		old.free()
	var path: Array[Vector3] = []
	var steps := leaves + 1
	for i: int in steps + 1:
		var turn := i * 0.62
		var out := 0.02 + 0.0145 * i
		path.append(Vector3(sin(turn) * out * 1.5, maxf(0.055 * sin(minf(i * 0.5, PI * 0.8)), 0.006 - 0.03 * smoothstep(3.0, 9.0, i)), cos(turn) * out * 0.8))
	tube(path, 0.0028, "#5a4a30 r0.9", _plant)
	var heart := PackedVector2Array([Vector2(0, 0), Vector2(0.4, -0.18), Vector2(0.62, 0.14), Vector2(0.34, 0.34), Vector2(0.3, 0.62), Vector2(0, 1.0), Vector2(-0.3, 0.62), Vector2(-0.34, 0.34), Vector2(-0.62, 0.14), Vector2(-0.4, -0.18)])
	for i: int in range(1, steps + 1):
		var size := 0.034 + 0.012 * sin(i * 2.3)
		var outline := PackedVector2Array()
		for point: Vector2 in heart:
			outline.append(point * size)
		var leaf := part(Shapes.prism(outline, 0.0012, Blocks.material(["#3f6b35 r0.45", "#4d7c3c r0.45", "#35592f r0.45"][i % 3])), path[i], _plant)
		leaf.rotation = Vector3(-1.05 + 0.25 * sin(i * 1.7), i * 2.4, 0)


func _move(by: Vector2) -> void:
	_at.x = clampf(_at.x + by.x, 0.03, REACH.x)
	_at.z = clampf(_at.z + by.y, -0.1, REACH.z)


func _reach(delta: float) -> void:
	var low := 0.055 if _is_pressing else 0.0
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var goal := Vector3(side * _at.x, DUST_AT + 0.13 - low, _at.z)
		var glove := _gloves[i]
		glove.position = goal if delta == 0.0 else glove.position.lerp(goal, 1.0 - exp(-9.0 * delta))
		var ring := Vector3(side * 0.24, 0.985, 0.34)
		var to := ring - glove.position
		glove.rotation = Vector3(0, clampf(atan2(to.x, to.z), -0.9, 0.9), 0)


## It grows between one visit and the next, never while somebody could see it.
func _physics_process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var here := to_global(Vector3(0, 1.1, 0))
	var is_seen := camera.global_position.distance_to(here) < 11.0 and camera.is_position_in_frustum(here)
	if is_seen:
		if _away > 25.0 and leaves < MOST:
			leaves += 1 + int(_away > 90.0)
			_grow()
		_away = 0.0
	else:
		_away += delta
		if _away > 25.0 and leaves < MOST: # Before anyone turns round.
			leaves += 1
			_away = 0.0
			_grow()


func _process(delta: float) -> void:
	if not _station.in_use():
		_at = Vector3(0.24, 0.2, 0.13)
		_is_pressing = false
		_reach(delta)
		if _nod <= 0.0 and _gloves[0].position.distance_to(Vector3(-0.24, DUST_AT + 0.13, 0.13)) < 0.002:
			set_process(false)
	else:
		_move(_station.stick() * delta * 0.3)
		var was := _is_pressing
		_is_pressing = _station.is_held()
		_reach(delta)
		if _is_pressing and not was:
			_touch()
	_nod = move_toward(_nod, 0.0, delta * 0.5)
	_plant.rotation.z = sin(_nod * 24.0) * 0.12 * _nod
	_plant.rotation.y = lerp_angle(_plant.rotation.y, touched * 0.5, 1.0 - exp(-1.2 * delta))


func _touch() -> void:
	var near := absf(_at.x - 0.05) < 0.12 and _at.z < 0.1
	sound("rustle" if near else "moon_lab_wipe", Vector3(0, 1, 0), -18.0, 1.3)
	if not near:
		Captions.say(self, "Dust. It keeps the print of every finger.")
		return
	touched += 1
	_nod = 1.0
	Captions.say(self, ["It is real. It is cool, and a little damp.", "It leans toward your hand.", "%d leaves. There were fewer." % leaves][mini(touched - 1, 2)])


func capture() -> Variant:
	return {"leaves": leaves, "touched": touched}


func restore(state: Variant) -> void:
	leaves = clampi(int(state.get("leaves", 5)) + 1, 5, MOST) # Somebody was away.
	touched = int(state.get("touched", 0))
	_grow()
