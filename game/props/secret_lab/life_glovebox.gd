class_name LabLifeGloveBox
extends LabLife
## A sealed box with two heavy gloves, and in it a small object nobody can explain.
## Held the right way up, and still, it opens, and points at something. The origin
## is on the floor and the window faces +Z.

const FLOOR := 0.99
const REST := Vector3(0.0, FLOOR + 0.034, -0.04)
const PORTS: Array[Vector3] = [Vector3(-0.27, 1.19, 0.33), Vector3(0.27, 1.19, 0.33)]
const SIDES := 7
const LILAC := "#b9a2ff"
## What it points at in turn: a name, and what to say.
const TARGETS: Array[Array] = [
	["craft", "It opens, and turns to point northwest, through four walls. The hangar is that way."],
	["nine", "It points south. In the next room, something looks up."],
	["player", "It opens again, and points at you. It keeps pointing at you."],
]

## How often it has opened.
var times := 0
var is_holding := false
var open := 0.0

var _station: PropStation
var _object: Node3D
var _petals: Array[Node3D] = []
var _heart: Node3D
var _hands: Array[Node3D] = []
var _sleeves: Array[MeshInstance3D] = []
var _hand := Vector3(0, FLOOR + 0.17, 0.06)
var _turn := Basis.IDENTITY
var _right := Basis.IDENTITY
var _still := 0.0
var _open_for := 0.0
var _hum: AudioStreamPlayer3D
var _core: ShaderMaterial
var _spin := Vector2.ZERO


func _ready() -> void:
	remember()
	_object = pivot(REST)
	var petal := _petal_mesh()
	for i: int in SIDES:
		var hinge := pivot(Vector3.ZERO, _object)
		hinge.rotation.y = TAU * i / SIDES
		var leaf := pivot(Vector3(0, -0.012, 0.03), hinge)
		part(petal, Vector3.ZERO, leaf)
		_petals.append(leaf)
	part(Shapes.lathe(PackedVector2Array([Vector2(0, -0.026), Vector2(0.022, -0.024), Vector2(0.034, -0.014), Vector2(0.034, -0.01), Vector2(0, -0.008)]), Blocks.material("#6b6675 r0.25 m0.7"), SIDES), Vector3.ZERO, _object)
	_heart = pivot(Vector3(0, 0.002, 0), _object)
	for i: int in 9:
		var out := 0.006 + i * 0.0026
		ball(0.0042 - i * 0.0002, Vector3(sin(i * 0.9) * out * 0.5, i * 0.0016, out), LILAC + " g3", _heart)
	for i: int in 2:
		_hands.append(_glove(i))
		var sleeve := part(_sleeve_mesh(), Vector3.ZERO)
		_sleeves.append(sleeve)
	_hum = loop("loop_lab_life_object", REST, -40.0, 9.0)
	_station = station("Put your hands in the gloves", "[Mouse]  Move      [Space]  Take hold, let go      [A] [D] [W] [S]  Turn it      [Esc]  Step back",
			Vector3(1.1, 0.75, 0.3), Vector3(0, 1.3, 0.36), Vector3(0, 1.8, 0.5), Vector3(0, FLOOR + 0.12, 0.0))
	_station.field_of_view = 42.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		noise("lab_life_rubber", PORTS[0], -8.0)
		set_process(true))
	_station.finished.connect(_let_go)
	_new_turn()
	_place_hands(1.0)
	set_process(false)


func capture() -> Variant:
	return times


func restore(state: Variant) -> void:
	times = int(state)
	_new_turn()


static func _petal_mesh() -> ArrayMesh:
	const KEY := "lab life petal"
	if Ironwork.has(KEY):
		return Ironwork.kept(KEY)
	# One seventh of a smooth pebble, from its rim to its crown.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("#8f8a9c r0.22 m0.75"))
	const UP := 7
	const ACROSS := 5
	for up: int in UP + 1:
		var angle := PI / 2.0 * up / UP
		for side: int in ACROSS + 1:
			var way := (float(side) / ACROSS - 0.5) * TAU / SIDES * 0.985
			var at := Vector3(sin(way) * cos(angle) * 0.037, sin(angle) * 0.026, cos(way) * cos(angle) * 0.037)
			tool.set_normal(Vector3(at.x / 0.037, at.y / 0.026 * 1.4, at.z / 0.037).normalized())
			tool.add_vertex(at + Vector3(0, 0.002, -0.03))
	for up: int in UP:
		for side: int in ACROSS:
			var a := up * (ACROSS + 1) + side
			for index: int in [a, a + ACROSS + 1, a + 1, a + 1, a + ACROSS + 1, a + ACROSS + 2, a, a + 1, a + ACROSS + 1, a + 1, a + ACROSS + 2, a + ACROSS + 1]:
				tool.add_index(index)
	return Ironwork.join([[tool.commit(), Vector3.ZERO]], KEY)


func _glove(i: int) -> Node3D:
	var side := -1.0 if i == 0 else 1.0
	var hand := pivot(Vector3.ZERO)
	var rubber := "#3a3b35 r0.75"
	var pieces: Array[Array] = [[Shapes.sphere(Vector3(0.1, 0.05, 0.115), Blocks.material(rubber), 18), Vector3(0, 0, -0.02)],
			[Shapes.lathe(PackedVector2Array([Vector2(0.036, 0), Vector2(0.046, 0.05), Vector2(0.056, 0.09), Vector2(0.06, 0.092), Vector2(0.06, 0.1)]), Blocks.material(rubber), 18), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, 0.02))]]
	for finger: int in 4:
		var x := (finger - 1.5) * 0.024
		var long := [0.062, 0.076, 0.072, 0.056][finger if side > 0 else 3 - finger] as float
		pieces.append([Shapes.tube(PackedVector3Array([Vector3(x, 0.004, -0.055), Vector3(x * 1.08, 0.008, -0.06 - long * 0.45), Vector3(x * 1.02 - side * 0.004, -0.008, -0.06 - long * 0.82), Vector3(x - side * 0.007, -0.024, -0.06 - long)]), 0.0125, Blocks.material(rubber), 9), Vector3.ZERO])
		pieces.append([Shapes.sphere(Vector3.ONE * 0.025, Blocks.material(rubber), 9), Vector3(x - side * 0.007, -0.024, -0.06 - long)])
	pieces.append([Shapes.tube(PackedVector3Array([Vector3(-side * 0.036, -0.005, -0.01), Vector3(-side * 0.062, -0.012, -0.045), Vector3(-side * 0.06, -0.02, -0.08)]), 0.0145, Blocks.material(rubber), 9), Vector3.ZERO])
	pieces.append([Shapes.sphere(Vector3.ONE * 0.029, Blocks.material(rubber), 9), Vector3(-side * 0.06, -0.02, -0.08)])
	part(Ironwork.join(pieces, "lab life glove %d" % i), Vector3.ZERO, hand)
	return hand


## A pleated sleeve one meter long, from the port toward -Z. It is scaled to fit.
static func _sleeve_mesh() -> ArrayMesh:
	const KEY := "lab life sleeve"
	if Ironwork.has(KEY):
		return Ironwork.kept(KEY)
	var outline: Array[Vector2] = []
	for i: int in 25:
		outline.append(Vector2(lerpf(0.082, 0.052, i / 24.0) + (0.006 if i % 2 == 0 else 0.0), i / 24.0))
	return Ironwork.join([[Ironwork.spun(outline, "#3a3b35 r0.8", 18), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO)]], KEY)


## Where it wants to be turned next, always somewhere that takes some finding.
func _new_turn() -> void:
	_right = Basis.from_euler([Vector3(1.1, 0.7, 0), Vector3(-0.9, -1.3, 0), Vector3(1.9, 2.0, 0)][times % 3] as Vector3)
	_turn = Basis.IDENTITY


## From 0 to 1, how nearly it is held the way it likes.
func rightness() -> float:
	return clampf(1.0 - (_turn.inverse() * _right).get_rotation_quaternion().get_angle() / 2.2, 0.0, 1.0)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var by := (event as InputEventMouseMotion).screen_relative * 0.0007
		_hand += Vector3(by.x, 0, by.y) if not is_holding else Vector3(by.x, -by.y, 0)
		_hand = _hand.clamp(Vector3(-0.3, FLOOR + 0.08, -0.16), Vector3(0.3, FLOOR + 0.34, 0.12))
	elif event.is_action_pressed(&"fire") and _station.is_held():
		if is_holding:
			_let_go()
		else:
			take_hold()


func take_hold() -> void:
	if Vector2(_hand.x - _object.position.x, _hand.z - _object.position.z).length() > 0.14 and _object.position.y < FLOOR + 0.06:
		say("The gloves close on nothing.")
		return
	is_holding = true
	_hand = _object.position + Vector3(0, 0.12, 0)
	_hand.y = clampf(_hand.y, FLOOR + 0.16, FLOOR + 0.3)
	noise("lab_life_rubber", _hand, -7.0)
	_hum.play()


func _let_go() -> void:
	if is_holding:
		sound("lab_life_rubber", _hand, -12.0, 1.2)
	is_holding = false
	_still = 0.0


## Turns it in the hands. `by` is across and up, in radians.
func turn(by: Vector2) -> void:
	_turn = (Basis(Vector3.UP, by.x) * Basis(Vector3.RIGHT, by.y) * _turn).orthonormalized()


func _process(delta: float) -> void:
	var stick := _station.stick() if is_holding else Vector2.ZERO
	_spin = _spin.lerp(stick, minf(delta * 7.0, 1.0))
	if is_holding:
		turn(_spin * delta * 1.5)
		_object.position = _object.position.lerp(_hand + Vector3(0, -0.03, -0.02), minf(delta * 9.0, 1.0))
	else:
		# It comes down slowly, as if thinking about it.
		_object.position = _object.position.move_toward(Vector3(clampf(_object.position.x, -0.25, 0.25), REST.y, clampf(_object.position.z, -0.15, 0.06)), delta * 0.13)
	var right := rightness()
	if is_holding and right > 0.6: # It helps, a little.
		_turn = _turn.slerp(_right, minf(delta * (right - 0.55) * 1.6, 1.0)).orthonormalized()
	_object.basis = _turn if is_holding else _object.basis.slerp(Basis.IDENTITY, minf(delta * 1.5, 1.0)).orthonormalized()
	_hum.volume_db = lerpf(-34.0, -5.0, right * right) if is_holding else move_toward(_hum.volume_db, -40.0, delta * 20.0)
	_hum.pitch_scale = lerpf(0.75, 1.25, right)
	_still = _still + delta if is_holding and right > 0.9 and stick.length() < 0.1 else 0.0
	if _still > 1.0 and open == 0.0 and _open_for <= 0.0:
		_open_up()
	_open_for = maxf(_open_for - delta, 0.0)
	var wanted := 1.0 if _open_for > 0.0 else 0.0
	if wanted != open:
		open = move_toward(open, wanted, delta * 0.8)
		if open == 0.0:
			sound("lab_life_object_shut", _object.position, -8.0)
			_new_turn()
	var bloom := smoothstep(0.0, 1.0, open)
	for i: int in _petals.size():
		_petals[i].rotation.x = bloom * (1.55 + 0.08 * sin(Time.get_ticks_msec() * 0.002 + i))
	_heart.scale = Vector3.ONE * maxf(bloom, 0.05)
	_heart.visible = open > 0.02
	if open > 0.0:
		_point(delta)
	_place_hands(minf(delta * 12.0, 1.0))
	if not _station.in_use() and open == 0.0 and _object.position.y <= REST.y + 0.001 and _hum.volume_db <= -39.0:
		_hum.stop()
		set_process(false)


func _open_up() -> void:
	_open_for = 9.0
	noise("lab_life_object_open", _object.position, -2.0, 1.0, 1.0)
	say(TARGETS[times % TARGETS.size()][1], 7.0)
	times += 1
	fact("lab_life_object")


## The row of small lights inside turns toward what it has in mind.
func _point(delta: float) -> void:
	var goal := global_position
	match TARGETS[(times - 1) % TARGETS.size()][0]:
		"craft":
			goal = global_position + Vector3(-28.0, 1.0, -11.0)
		"nine":
			goal = nine().body.global_position if nine() != null else global_position + Vector3(0, 0, 9)
		"player":
			goal = visitor().camera.global_position if visitor() != null else goal
	var way := (goal - _heart.global_position).normalized()
	var wanted := Basis.looking_at(-way, Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT)
	_heart.global_basis = Basis(_heart.global_basis.get_rotation_quaternion().slerp(wanted.get_rotation_quaternion(), minf(delta * 2.5, 1.0))).scaled(Vector3.ONE * maxf(open, 0.05))


func _place_hands(part_: float) -> void:
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var goal := _hand + Vector3(side * (0.066 if is_holding else 0.12), 0.0, 0.05)
		if not _station.in_use():
			goal = PORTS[i] + Vector3(-side * 0.04, -0.14, -0.2) # Hanging, with nobody in them.
		var hand := _hands[i]
		hand.position = hand.position.lerp(goal, part_)
		var from := PORTS[i]
		var way := (hand.position - from).normalized()
		var tilt := Basis.looking_at(way, Vector3.UP)
		hand.basis = tilt * Basis(Vector3.BACK, side * (0.9 if is_holding else 0.25)) * Basis(Vector3.UP, side * (0.35 if is_holding else 0.1))
		var wrist := hand.position + hand.basis * Vector3(0, 0, 0.1)
		var long := maxf(from.distance_to(wrist), 0.03)
		_sleeves[i].transform = Transform3D(Basis.looking_at((wrist - from).normalized(), Vector3.UP).scaled_local(Vector3(1, 1, long)), from)
