extends CasinoVowsProp
## A heart-shaped tub, sunk in a carpeted step. It fills, foams, bubbles and drains, and
## there is room for two.

const RIM := 0.56
const FULL := 0.47
const LOW := 0.1
const WIDE := 2.5
const FILL_SECONDS := 9.0

var level := 0.0 ## From 0 to 1.
var foam := 0.0
var is_running := false
var is_draining := false
var jets := false

var _water: ShaderMaterial
var _sheet: MeshInstance3D
var _foam: MultiMesh
var _places: Array[Transform3D] = []
var _stream: MeshInstance3D
var _froth := 0.0
var _foam_goal := 0.0
var _seats: Array[Seat] = []
var _tap: Interactable
var _plug: Interactable
var _jet: Interactable
var _pour: AudioStreamPlayer3D
var _bubbles: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	join_remote(&"bath")
	_build_shell()
	var outline := heart(WIDE - 0.02, 48)
	_water = PenthouseTerraceProp.shaded("water", {&"clear": 0.45, &"ripple": 0.5, &"froth": 0.0, &"glow": 0.5})
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_water)
	tool.set_normal(Vector3.UP)
	const RINGS := 7
	for ring: int in RINGS:
		for i: int in outline.size():
			var a := outline[i]
			var b := outline[(i + 1) % outline.size()]
			for corner: Vector2 in [a * ring, a * (ring + 1), b * (ring + 1), a * ring, b * (ring + 1), b * ring]:
				tool.add_vertex(Vector3(corner.x, 0, -corner.y) / RINGS)
	_sheet = part(tool.commit(), Vector3.ZERO)
	_foam = MultiMesh.new()
	_foam.transform_format = MultiMesh.TRANSFORM_3D
	_foam.mesh = Shapes.sphere(Vector3.ONE, Blocks.material("#f6fbfa r0.25"), 8)
	var luck := RandomNumberGenerator.new()
	luck.seed = 3
	while _places.size() < 230:
		var spot := Vector2(luck.randf_range(-1.25, 1.25), luck.randf_range(-1.2, 1.2))
		if Geometry2D.is_point_in_polygon(spot * 1.09, outline):
			_places.append(Transform3D(Basis.from_scale(Vector3.ONE * luck.randf_range(0.07, 0.2)), Vector3(spot.x, luck.randf_range(-0.03, 0.03), -spot.y)))
	_foam.instance_count = _places.size()
	var clouds := MultiMeshInstance3D.new()
	clouds.multimesh = _foam
	clouds.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(clouds)
	_build_fittings()
	_pour = loop("loop_hotel_bath", Vector3(-1.1, RIM, -0.6), -4.0, 12.0)
	_bubbles = loop("loop_penthouse_terrace_tub", Vector3(0, FULL, 0), -6.0, 12.0)
	for spot: Array in [[Vector3(-0.55, 0.12, 0.0), 150.0], [Vector3(0.55, 0.12, 0.0), -150.0]]:
		var seat := Seat.new()
		seat.name = "Bather%d" % (_seats.size() + 1)
		seat.position = spot[0]
		seat.rotation.y = deg_to_rad(spot[1])
		seat.size = Vector3(0.95, 0.8, 1.2)
		add_child(seat)
		seat.prompt = "Get in the bath"
		seat.used.connect(func(_player: Player) -> void:
			sound("penthouse_terrace_plop", Vector3(0, FULL, 0), 0.0, 0.5)
			fact("casino_vows_bath"))
		_seats.append(seat)
	_show()


func _build_shell() -> void:
	var outline := heart(WIDE, 48)
	var white := cloth("#f4ede0 r0.18")
	var top := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	top.set_material(cloth("#e9d9c4 r0.25"))
	var bowl := SurfaceTool.new()
	bowl.begin(Mesh.PRIMITIVE_TRIANGLES)
	bowl.set_material(white)
	var half := Vector2(1.63, 1.48)
	for i: int in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var a_far := a * minf(half.x / maxf(absf(a.x), 0.001), half.y / maxf(absf(a.y), 0.001))
		var b_far := b * minf(half.x / maxf(absf(b.x), 0.001), half.y / maxf(absf(b.y), 0.001))
		var corners: Array[Vector2] = [a, b, b_far, a, b_far, a_far]
		if not is_equal_approx(a_far.x, b_far.x) and not is_equal_approx(a_far.y, b_far.y): # Round a corner of the step.
			corners.append_array([a_far, b_far, Vector2(signf(a.x) * half.x, signf(a.y) * half.y)] as Array[Vector2])
		top.set_normal(Vector3.UP)
		for corner: Vector2 in corners:
			top.add_vertex(Vector3(corner.x, RIM, -corner.y))
		var inward := -Vector3((a + b).x, 0, -(a + b).y).normalized()
		var a_low := a * 0.86
		var b_low := b * 0.86
		for corner: Array in [[a, RIM + 0.02], [b, RIM + 0.02], [b_low, 0.16], [a, RIM + 0.02], [b_low, 0.16], [a_low, 0.16]]:
			bowl.set_normal((inward + Vector3(0, 0.25, 0)).normalized())
			bowl.add_vertex(Vector3((corner[0] as Vector2).x, corner[1], -(corner[0] as Vector2).y))
		bowl.set_normal(Vector3.UP)
		for corner: Vector2 in [a_low, b_low, Vector2.ZERO]:
			bowl.add_vertex(Vector3(corner.x, 0.16 if corner != Vector2.ZERO else LOW, -corner.y))
	part(top.commit(), Vector3.ZERO)
	part(bowl.commit(), Vector3.ZERO)
	var lip: Array[Vector3] = []
	for point: Vector2 in outline:
		lip.append(Vector3(point.x, RIM + 0.015, -point.y))
	lip.append(lip[0])
	tube(lip, 0.026, "#c8452f r0.2")
	for side: Array in [[Vector3(3.3, RIM - 0.02, 0.04), Vector3(0, RIM / 2.0, -1.48), 0], [Vector3(3.3, RIM - 0.02, 0.04), Vector3(0, RIM / 2.0, 1.48), 0], [Vector3(0.04, RIM - 0.02, 3.0), Vector3(-1.63, RIM / 2.0, 0), 0], [Vector3(0.04, RIM - 0.02, 3.0), Vector3(1.63, RIM / 2.0, 0), 0]]:
		box(side[0], side[1], "#ece4d2 r1")
	solid(Vector3(3.3, RIM - 0.02, 3.0), Vector3(0, RIM / 2.0 - 0.01, 0))


func _build_fittings() -> void:
	var still := pivot(Vector3.ZERO)
	var tap := Vector3(-1.28, RIM, -0.95)
	tube([tap, tap + Vector3(0, 0.2, 0), tap + Vector3(0.05, 0.27, 0.05), tap + Vector3(0.16, 0.29, 0.12), tap + Vector3(0.3, 0.24, 0.24)], 0.02, BRASS, still)
	for side: float in [-1.0, 1.0]:
		var knob := tap + Vector3(side * 0.13, 0, side * -0.13)
		cylinder(0.014, 0.06, knob + Vector3(0, 0.03, 0), BRASS, still)
		part(Shapes.prism(_star(0.045), 0.018, Blocks.material(BRASS)), knob + Vector3(0, 0.07, 0), still).rotation.x = -PI / 2.0
	# Bubble bath, a duck and the plug's chain.
	lathe([Vector2(0.04, 0), Vector2(0.045, 0.02), Vector2(0.04, 0.12), Vector2(0.015, 0.15), Vector2(0.015, 0.18), Vector2(0, 0.18)], Vector3(-1.42, RIM, 0.0), "#ff8fa3 r0.15", still)
	cylinder(0.02, 0.03, Vector3(-1.42, RIM + 0.195, 0), BRASS, still)
	part(Shapes.sphere(Vector3(0.11, 0.075, 0.09), Blocks.material("#ffc93a r0.3"), 14), Vector3(-1.3, RIM + 0.035, -0.42), still)
	ball(0.032, Vector3(-1.265, RIM + 0.085, -0.42), "#ffc93a r0.3", still)
	for i: int in 4: # It is a comet. The tail gives it away.
		box(Vector3(0.09, 0.008, 0.012), Vector3(-1.385, RIM + 0.05 + (i % 2) * 0.014, -0.45 + i * 0.02), "#ff7a3a r0.4", still).rotation.z = -0.35
	cylinder(0.03, 0.012, Vector3(-0.85, RIM + 0.03, -1.3), BRASS, still)
	merge_parts(still)
	_stream = tube([tap + Vector3(0.3, 0.24, 0.24), tap + Vector3(0.33, 0.1, 0.27), tap + Vector3(0.335, -0.36, 0.275)], 0.014, "#cfeef0 r0.05 a0.55")
	_tap = handle("", Vector3(0.42, 0.34, 0.42), tap + Vector3(0.02, 0.16, 0.02), func(_player: Player) -> void: run(not is_running))
	handle("Pour in the bubble bath", Vector3(0.18, 0.3, 0.2), Vector3(-1.42, RIM + 0.12, 0.0), func(_player: Player) -> void: add_foam())
	handle("Squeeze the rubber comet", Vector3(0.24, 0.16, 0.16), Vector3(-1.32, RIM + 0.06, -0.42), func(_player: Player) -> void:
		sound("mall_toys_squeak", Vector3(-1.3, RIM, -0.42), -8.0, randf_range(1.1, 1.3)))
	_plug = handle("Pull the plug", Vector3(0.22, 0.2, 0.22), Vector3(-0.85, RIM + 0.06, -1.3), func(_player: Player) -> void: drain())
	cylinder(0.028, 0.02, Vector3(-1.45, RIM + 0.01, 0.42), "#ff5f7e g0.7")
	_jet = handle("", Vector3(0.2, 0.18, 0.2), Vector3(-1.45, RIM + 0.05, 0.42), func(_player: Player) -> void: run_jets(not jets))


func _star(radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in 8:
		points.append(Vector2.from_angle(TAU * i / 8.0) * (radius if i % 2 == 0 else radius * 0.45))
	return points


func capture() -> Variant:
	return [level, _foam_goal, jets]


func restore(state: Variant) -> void:
	level = clampf(float(state[0]), 0.0, 1.0)
	_foam_goal = float(state[1])
	foam = _foam_goal * level
	is_running = false
	is_draining = false
	run_jets(bool(state[2]), true)


## The remote: runs the bath, then the jets, then stops them.
func work() -> void:
	if level < 0.95:
		run(not is_running)
	else:
		run_jets(not jets)


func is_working() -> bool:
	return is_running or jets


func run(now: bool) -> void:
	if now and level >= 1.0:
		Captions.say(self, "It's full. Any more would be a swimming pool, and that's next door.", 3.5)
		return
	is_running = now
	is_draining = false
	sound("hotel_tap_squeak", Vector3(-1.28, RIM, -0.95), -12.0)
	_show()


func add_foam() -> void:
	sound("hotel_pour", Vector3(-1.4, RIM, 0), -14.0, 1.3)
	_foam_goal = minf(_foam_goal + 0.5, 1.0)
	if level < 0.1:
		Captions.say(self, "A pink puddle, for now. It wants water.", 3.0)
	elif _foam_goal >= 1.0:
		Captions.say(self, "That was the whole bottle. It was full again when you put it down.", 4.0)
	set_process(true)


func drain() -> void:
	if level <= 0.0:
		Captions.say(self, "The plug is out. There's nothing in there.", 2.5)
		return
	is_running = false
	is_draining = true
	run_jets(false)
	sound("hotel_drain", Vector3(0, LOW, 0), -6.0)
	_show()


func run_jets(now: bool, instant := false) -> void:
	if now and level < 0.9:
		if not instant:
			Captions.say(self, "The jets want a full tub.", 2.5)
		now = false
	jets = now
	if not instant:
		sound("button", Vector3(-1.45, RIM, 0.42), -8.0)
	_show()


func _show() -> void:
	_tap.prompt = "Turn off the water" if is_running else "Run the bath"
	_jet.prompt = "Stop the jets" if jets else "Start the jets"
	if is_running:
		FloorManager.when_complete(_pour.play)
	else:
		_pour.stop()
	if jets:
		FloorManager.when_complete(_bubbles.play)
	else:
		_bubbles.stop()
	_stream.visible = is_running
	_place()
	set_process(true)
	tell_panel()


func _place() -> void:
	var y := lerpf(LOW + 0.02, FULL, level)
	_sheet.position.y = y
	var narrow := lerpf(0.86, 0.985, level)
	_sheet.scale = Vector3(narrow, 1, narrow)
	_sheet.visible = level > 0.01
	for seat: Seat in _seats:
		seat.enabled = level > 0.7
		seat.collision_layer = Seat.SEAT_LAYER if level > 0.7 else 0
		if level < 0.4 and seat.sitter != null:
			seat.sitter.stand()
	for i: int in _places.size():
		var share := clampf(foam * 1.4 - 0.4 * float(i) / _places.size(), 0.0, 1.0)
		var one := _places[i]
		_foam.set_instance_transform(i, Transform3D(one.basis * maxf(share, 0.001), Vector3(one.origin.x * narrow, y + one.origin.y + 0.01 + share * 0.05 * sin(i * 1.7), one.origin.z * narrow)))
	_water.set_shader_parameter(&"froth", _froth)
	_water.set_shader_parameter(&"glow", 0.5 + _froth * 0.4)


## Only while something is still changing.
func _process(delta: float) -> void:
	if is_running:
		level = minf(level + delta / FILL_SECONDS, 1.0)
		if level >= 1.0:
			is_running = false
			Captions.say(self, "Full, and exactly warm enough. It turned itself off.", 3.0)
			_show()
	if is_draining:
		level = maxf(level - delta / 6.0, 0.0)
		if level <= 0.0:
			is_draining = false
			_foam_goal = 0.0
	foam = move_toward(foam, _foam_goal * minf(level * 1.5, 1.0), delta * 0.22)
	_froth = move_toward(_froth, 1.0 if jets else 0.4 if is_running else 0.0, delta)
	_place()
	if not is_running and not is_draining and is_equal_approx(foam, _foam_goal * minf(level * 1.5, 1.0)) and _froth == (1.0 if jets else 0.0):
		set_process(false)
