class_name PierBumpersTea
extends Prop
## The Tea Party: six cups on saucers that turn against a turning table, around a giant
## teapot that keeps offering. Whoever sits in a cup spins it by the wheel in the middle.
## The still parts are pier_bumpers_tea in tools/floors/pier_bumpers.py. The origin is on
## the ground under the middle of the table.

signal moved(pace: float) ## The table changed speed: 0 is still and 1 is full speed.

const GROUP := &"pier_tea_party"
const RIDE := 78.0
const FAIR_RIDE := 25.0
const PACE := 0.72 # Radians a second.
const RUN_UP := 5.0 # Seconds until the table has its speed, and to stop again.
const DECK := 0.3
const ORBIT := 2.56
const CUPS := 6
const COUNTER := -1.55 # How fast a saucer turns for each turn of the table.
const MOST_SPIN := 3.4
const PULL := 2.3 # What arms can add, in radians a second each second.
const DRAG := 0.42
const EYE := Vector3(0, 1.15, 0.44)
const FIRST := deg_to_rad(20) # The way out of the first cup.

var seat: PierSeat
var speed := 0.0 # Of the table, from 0 to 1.
var time_left := 0.0
## The cup the player sits in, or -1.
var mine := -1
var spins: Array[float] = []

var _table: Node3D
var _saucers: Array[Node3D] = []
var _cups: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var _pot: Node3D
var _lid: Node3D
var _turned := 0.0
var _own: Array[float] = []
var _wanted: Array[float] = []
var _ridden := 0.0
var _notch := 0.0
var _clock := 0.0
var _hum: AudioStreamPlayer3D
var _dishes: AudioStreamPlayer3D
var _bulbs: PierBulbs
var _canvas: ShaderMaterial
var _lever: Node3D
var _switch: Interactable


func _ready() -> void:
	add_to_group(GROUP)
	process_priority = -2
	_build_table()
	for i: int in CUPS:
		_build_cup(i)
	_build_pot()
	_hang_canvas()
	var gate := Vector3(sin(PI / 4.0), 0, cos(PI / 4.0))
	seat = PierSeat.add(self, "Sit in a teacup", "", Vector3(1.0, 1.3, 0.4), gate * 4.14 + Vector3.UP * 0.65, _cups[0], EYE, 45.0)
	seat.turn_limit = Vector2(150, 65)
	seat.began.connect(_get_in)
	seat.finished.connect(_get_out)
	seat.pressed.connect(_on_pressed)
	_build_lever(gate)
	_hum = loop("loop_pier_bumpers_table", Vector3(0, 0.4, 0), -6.0, 20.0)
	_dishes = loop("loop_pier_bumpers_dishes", Vector3(0, 1.0, 0), -10.0, 18.0)
	_place()
	set_process(false)


func is_running() -> bool:
	return time_left > 0.0


func start() -> void:
	if not is_running():
		sound("pier_bell", Vector3(0, 2.2, 0), -4.0)
		if speed == 0.0:
			sound("pier_rusty_start", Vector3(0, 0.3, 0), -4.0)
	time_left = RIDE
	for speaker: AudioStreamPlayer3D in [_hum, _dishes]:
		if not speaker.playing:
			speaker.volume_db = -40.0
			speaker.play()
	_bulbs.chase(1.6)
	_pull_lever(true)
	set_process(true)


func stop() -> void:
	if not is_running():
		return
	time_left = 0.0
	sound("pier_bell", Vector3(0, 2.2, 0), -4.0)
	_bulbs.chase(0.0)
	_pull_lever(false)
	if mine >= 0:
		_finish_ride()
		seat.say_hint("[Space]  Go round again      [Esc]  Get out")


func _finish_ride() -> void:
	if _ridden > 0.0:
		_ridden = -INF
		Pier.punch(self, "teacups")


# Riding

func _get_in() -> void:
	var gate := seat.global_position
	mine = 0
	for i: int in CUPS:
		if _cups[i].global_position.distance_to(gate) < _cups[mine].global_position.distance_to(gate):
			mine = i
	_ridden = 0.0
	_take_cup()
	seat._turn(Vector2(0, -0.36)) # Down at the wheel
	start()
	seat.say_hint("Hold [A] or [D]  Turn the wheel      Mouse  Look      [Q]  Another cup      [Esc]  Get out")


func _take_cup() -> void:
	seat.view.reparent(_cups[mine], false)
	seat.view.position = EYE


func _get_out() -> void:
	if _ridden > FAIR_RIDE:
		_finish_ride()
	mine = -1


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra"):
		mine = (mine + 1) % CUPS
		_take_cup()
		sound("pier_bumpers_clink", _cups[mine].global_position - global_position, -8.0, 0.6)
	elif event.is_action_pressed(&"fire") and not is_running() and seat.is_held():
		_ridden = 0.0
		start()
		seat.say_hint("Hold [A] or [D]  Turn the wheel      [Esc]  Get out")


func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	if is_running():
		if time_left <= delta:
			stop()
		else:
			time_left -= delta
			_ridden += delta if mine >= 0 else 0.0
	var before := speed
	speed = move_toward(speed, 1.0 if is_running() else 0.0, delta / RUN_UP)
	var pace := smoothstep(0.0, 1.0, speed)
	if speed != before:
		moved.emit(pace)
		_canvas.set_shader_parameter(&"stir", pace)
	_clock += delta * pace
	_turned = wrapf(_turned + PACE * pace * delta, 0.0, TAU * 200.0)
	for i: int in CUPS:
		if i == mine:
			var pull := seat.stick().x
			spins[i] -= pull * PULL * delta
			spins[i] *= exp(-DRAG * delta)
			spins[i] = clampf(spins[i], -MOST_SPIN, MOST_SPIN)
		else: # The others amuse themselves.
			_wanted[i] = sin(_clock * (0.21 + 0.05 * i) + i * 2.0) * (0.5 + 0.22 * i) * pace
			spins[i] = lerpf(spins[i], _wanted[i], 1.0 - exp(-0.8 * delta))
		_own[i] = wrapf(_own[i] + spins[i] * delta, -PI, PI)
	if mine >= 0:
		_notch += absf(spins[mine]) * delta
		if _notch > 1.05:
			_notch = 0.0
			if seat.stick().x != 0.0:
				sound("pier_bumpers_wheel", to_local(_cups[mine].global_position) + Vector3.UP * 0.7, -17.0, randf_range(0.9, 1.15))
	_place()
	_hum.volume_db = lerpf(-40.0, -7.0, sqrt(pace))
	_hum.pitch_scale = lerpf(0.55, 1.0, pace)
	_dishes.volume_db = lerpf(-40.0, -11.0, sqrt(pace))
	if not is_running() and speed == 0.0 and spins.all(func(spin: float) -> bool: return absf(spin) < 0.02):
		_hum.stop()
		_dishes.stop()
		spins.fill(0.0)
		if mine < 0:
			set_process(false)


func _place() -> void:
	var pace := smoothstep(0.0, 1.0, speed)
	_table.basis = Basis.from_euler(Vector3(sin(_turned * 2.0) * 0.008 * pace, 0, cos(_turned * 2.0) * 0.008 * pace)) * Basis(Vector3.UP, _turned)
	for i: int in CUPS:
		_saucers[i].rotation.y = _turned * COUNTER + i * 0.9
		_cups[i].rotation = Vector3(sin(_clock * 5.0 + i) * 0.006 * pace, _own[i], cos(_clock * 4.3 + i) * 0.006 * pace)
	# The pot leans toward each cup in turn, with its spout first.
	_pot.basis = Basis(Vector3.UP, -_turned * 0.45 + 0.6) * Basis(Vector3.BACK, -0.1 - (0.1 + 0.07 * sin(_clock * 1.1)) * pace)
	_lid.position.y = 1.375 + absf(sin(_clock * 23.0) * sin(_clock * 1.7)) * 0.014 * pace
	_lid.rotation = Vector3(sin(_clock * 19.0) * 0.012, _clock * 0.3, sin(_clock * 27.0) * 0.012) * Vector3(pace, 1, pace)


# Making it

func _build_table() -> void:
	_table = pivot(Vector3(0, DECK, 0))
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://art/textures/pier_bumpers/turntable.jpg")
	paint.roughness = 0.7
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paint)
	tool.set_normal(Vector3.UP)
	for i: int in 72:
		for turn: float in [-1.0, TAU * i / 72.0, TAU * (i + 1) / 72.0]:
			var at := Vector2.ZERO if turn < 0.0 else Vector2(cos(turn), sin(turn))
			tool.set_uv(at * 0.5 + Vector2.ONE * 0.5)
			tool.add_vertex(Vector3(at.x, 0, at.y) * 3.75)
	part(tool.commit(), Vector3.ZERO, _table)
	var m := PierBumpersMesh.new()
	m.turned([Vector2(3.68, -0.23), Vector2(3.72, -0.22), Vector2(3.72, -0.05), Vector2(3.77, -0.045), Vector2(3.79, -0.02), Vector2(3.77, 0.004), Vector2(3.72, 0.006)], Vector3.ZERO, "coral", Vector3.UP, 72)
	for i: int in 24: # A wavy skirt under the edge
		var turn := TAU * i / 24.0
		m.block(Vector3(0.05, 0.19, 0.03), Vector3(cos(turn) * 3.735, -0.14, sin(turn) * 3.735), "cream", 0.008, Vector3(0, PI / 2.0 - turn, 0))
	# The drum that the pot stands on, like a stack of sugar.
	m.turned([Vector2(1.02, 0.0), Vector2(1.02, 0.05), Vector2(0.96, 0.08), Vector2(0.92, 0.1), Vector2(0.92, 0.34), Vector2(0.98, 0.37), Vector2(0.98, 0.42), Vector2(0.9, 0.44), Vector2(0.72, 0.46), Vector2(0.7, 0.6), Vector2(0.0, 0.6)], Vector3.ZERO, "teal", Vector3.UP, 48)
	m.ring(0.985, 0.022, Transform3D(Basis.IDENTITY, Vector3(0, 0.395, 0)), "gold", 48, 8)
	m.ring(0.71, 0.03, Transform3D(Basis.IDENTITY, Vector3(0, 0.6, 0)), "gold", 40, 8)
	for i: int in 12:
		var turn := TAU * i / 12.0
		m.block(Vector3(0.2, 0.17, 0.02), Vector3(cos(turn) * 0.905, 0.22, sin(turn) * 0.905), "cream", 0.008, Vector3(0, PI / 2.0 - turn, 0))
	part(m.commit(), Vector3.ZERO, _table)
	var places := PackedVector3Array()
	for i: int in 96:
		var turn := TAU * i / 96.0
		places.append(Vector3(cos(turn) * 3.8, -0.022, sin(turn) * 3.8))
	_bulbs = PierBulbs.at(_table, places, Color("ffb860"), 0.0, 0.022)


func _build_cup(i: int) -> void:
	var turn := TAU * i / CUPS
	var saucer := pivot(Vector3(cos(turn) * ORBIT, 0.0, sin(turn) * ORBIT), _table)
	_saucers.append(saucer)
	var pattern := i as PierBumpersChina.Pattern
	PierBumpersChina.show(PierBumpersChina.saucer(1.0), pattern, i * 0.29 + 0.1, saucer)
	var cup := pivot(Vector3(0, 0.035, 0), saucer)
	cup.name = "Cup%d" % (i + 1)
	_cups.append(cup)
	PierBumpersChina.show(PierBumpersChina.big_cup(), pattern, i * 0.173, cup)
	var bench := part(_bench(), Vector3.ZERO, cup)
	bench.set_instance_shader_parameter(&"trim", Color(["6d2f28", "2f4a55", "7a5a35", "2b2d3a", "5d2a2a", "3c5648"][i]))
	bench.set_instance_shader_parameter(&"luck", i * 0.8)
	var wheel := pivot(Vector3(0, 0.77, 0), saucer)
	_wheels.append(wheel)
	part(_wheel(), Vector3.ZERO, wheel)
	spins.append(0.0)
	_wanted.append(0.0)
	_own.append(FIRST + i * 1.7)


## The seat that runs round inside a cup, and its floor.
func _bench() -> ArrayMesh:
	return BarMesh.shared("pier_tea_bench", func() -> Mesh:
		var m := PierBumpersMesh.new()
		m.turned([Vector2(0.0, 0.1), Vector2(0.6, 0.1)] as Array[Vector2], Vector3.ZERO, "wood", Vector3.UP, 32)
		var cushion: Array[PackedVector3Array] = []
		var front: Array[PackedVector3Array] = []
		var gap := PierBumpersChina.DOOR + 0.12
		for point: Vector2 in [Vector2(0.4, 0.33), Vector2(0.375, 0.355), Vector2(0.375, 0.39), Vector2(0.4, 0.415), Vector2(0.5, 0.425), Vector2(0.66, 0.42), Vector2(0.69, 0.42)] as Array[Vector2]:
			cushion.append(_arc(point, gap))
		for point: Vector2 in [Vector2(0.42, 0.1), Vector2(0.42, 0.34)] as Array[Vector2]:
			front.append(_arc(point, gap))
		m.sheet(cushion, "vinyl", true)
		m.sheet(front, "cream", true)
		for side: float in [-1.0, 1.0]: # Ends beside the doorway
			var turn := -PI / 2.0 + side * gap
			var out := Vector3(cos(turn), 0, sin(turn))
			m.block(Vector3(0.27, 0.325, 0.02), out * 0.53 + Vector3.UP * 0.262, "cream", 0.006, Vector3(0, -turn, 0))
		for i: int in 11: # Buttons
			var turn := -PI / 2.0 + gap + (TAU - 2.0 * gap) * (i + 0.5) / 11.0
			m.ball(Vector3(0.022, 0.012, 0.022), Vector3(cos(turn) * 0.53, 0.427, sin(turn) * 0.53), "gold", 8)
		for i: int in 11: # The back rest is a padded band.
			var turn := -PI / 2.0 + gap + (TAU - 2.0 * gap) * (i + 0.5) / 11.0
			var out := Vector3(cos(turn), 0, sin(turn))
			m.block(Vector3(0.34, 0.2, 0.045), out * 0.672 + Vector3.UP * 0.61, "vinyl", 0.02, Vector3(0, PI / 2.0 - turn, 0))
		m.rod([Vector3(0, 0.1, 0), Vector3(0, 0.74, 0)] as Array[Vector3], 0.032, "iron", 12)
		m.turned([Vector2(0.11, 0.1), Vector2(0.1, 0.125), Vector2(0.05, 0.14), Vector2(0.04, 0.2)] as Array[Vector2], Vector3.ZERO, "iron", Vector3.UP, 16)
		return m.commit()) as ArrayMesh


## The iron wheel. It stays with the saucer, and riders pull their cup round it.
func _wheel() -> ArrayMesh:
	return BarMesh.shared("pier_tea_wheel", func() -> Mesh:
		var m := PierBumpersMesh.new()
		m.ring(0.225, 0.016, Transform3D.IDENTITY, "chrome", 40, 10)
		for i: int in 4:
			var turn := TAU * i / 4.0
			var out := Vector3(cos(turn), 0, sin(turn))
			m.limb([out * 0.03 + Vector3.DOWN * 0.012, out * 0.12 + Vector3.DOWN * 0.012, out * 0.222] as Array[Vector3], [0.014, 0.01, 0.01] as Array[float], "iron", 8)
		m.turned([Vector2(0.05, -0.04), Vector2(0.055, -0.01), Vector2(0.045, 0.01), Vector2(0.02, 0.02), Vector2(0, 0.022)] as Array[Vector2], Vector3.ZERO, "coral", Vector3.UP, 20)
		for i: int in 8: # Somebody wound tape round one side
			var turn := 0.9 + i * 0.06
			m.ring(0.0185, 0.004, Transform3D(Basis(Vector3.UP, -turn) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(cos(turn), 0, sin(turn)) * 0.225), "tape", 10, 4)
		return m.commit()) as ArrayMesh


func _arc(point: Vector2, gap: float) -> PackedVector3Array:
	var row := PackedVector3Array()
	for i: int in 41:
		var turn := -PI / 2.0 + gap + (TAU - 2.0 * gap) * i / 40.0
		row.append(Vector3(cos(turn) * point.x, point.y, sin(turn) * point.x))
	return row


func _build_pot() -> void:
	_pot = pivot(Vector3(0, DECK + 0.62, 0))
	PierBumpersChina.show(PierBumpersChina.pot(1.0), PierBumpersChina.Pattern.POT, 0.42, _pot)
	_lid = pivot(Vector3(0, 1.375, 0), _pot)
	PierBumpersChina.show(PierBumpersChina.lid(1.0), PierBumpersChina.Pattern.POT, 0.1, _lid, 0.0)


func _hang_canvas() -> void:
	_canvas = ShaderMaterial.new()
	_canvas.shader = preload("res://game/props/pier/bumpers_canvas.gdshader")
	_canvas.set_shader_parameter(&"picture", load("res://art/textures/pier_bumpers/canopy.png"))
	const AROUND := 128
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_canvas)
	for i: int in 15:
		for j: int in AROUND + 1:
			var share := float(j) / AROUND
			var turn := share * TAU
			var part_out := minf(i / 11.0, 1.0)
			var rib := absf(sin(turn * 8.0)) # 16 ropes hold it, and it sags between them.
			var out := lerpf(0.3, 4.0, part_out)
			var up := lerpf(4.98, 3.92, pow(part_out, 0.8)) - 0.16 * rib * sin(part_out * PI * 0.5) * part_out
			if i > 11: # The scalloped edge hangs down.
				var flap := absf(fmod(share * 32.0, 1.0) - 0.5) * 2.0
				up -= (i - 11) / 3.0 * 0.32 * sqrt(maxf(1.0 - pow(flap, 2) * 0.75, 0.0))
				out += 0.012
			tool.set_uv(Vector2(share, minf(i / 14.0, 0.995)))
			tool.add_vertex(Vector3(cos(turn) * out, up, sin(turn) * out))
	for i: int in 14:
		for j: int in AROUND:
			var a := i * (AROUND + 1) + j
			for one: int in [a, a + 1, a + AROUND + 1, a + 1, a + AROUND + 2, a + AROUND + 1]:
				tool.add_index(one)
	tool.generate_normals()
	part(tool.commit(), Vector3.ZERO).extra_cull_margin = 0.1


## The operator's lever, on a post beside the gate.
func _build_lever(gate: Vector3) -> void:
	var aside := Vector3(gate.z, 0, -gate.x)
	var post := pivot(gate * 4.12 + aside * 0.92)
	post.rotation.y = PI / 4.0
	_lever = pivot(Vector3(0, 0.98, 0.09), post)
	cylinder(0.014, 0.34, Vector3(0, 0.17, 0), "#6f6a62 r0.45 m0.8", _lever)
	ball(0.034, Vector3(0, 0.35, 0), "#7d2b22 r0.4", _lever)
	_switch = handle("Run the ride", Vector3(0.24, 0.55, 0.26), Vector3(0, 1.12, 0.1), func(_player: Player) -> void:
		if is_running():
			stop()
		else:
			start(), post)
	_pull_lever(false)


func _pull_lever(is_on: bool) -> void:
	_switch.prompt = "Stop the ride" if is_on else "Run the ride"
	var goal := 0.75 if is_on else -0.35
	if is_inside_tree() and is_node_ready():
		sound("pier_creak_2", _lever.global_position - global_position, -16.0, 1.5)
		create_tween().tween_property(_lever, "rotation:x", goal, 0.25)
	else:
		_lever.rotation.x = goal
