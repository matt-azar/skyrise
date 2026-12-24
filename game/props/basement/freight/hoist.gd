class_name FreightHoist
extends Prop
## An open freight cage that runs between the hall's floor and the mezzanine.
## The gate faces +Z below and -X or +X above, chosen by `upper_side`.

const SIDE := 2.4
const SPEED := 0.75
const GATE_TALL := 1.9

@export var rise := 3.8
@export var upper_side := 1.0

var is_up := false
var moving := false

var _deck: AnimatableBody3D
var _gates: Array[Node3D] = []
var _walls: Array[StaticBody3D] = []
var _motor: AudioStreamPlayer3D
var _wheel: Node3D
var _gone := 0.0 # Speed now.
var _basement: Basement


func _ready() -> void:
	remember()
	_deck = AnimatableBody3D.new()
	_deck.name = "Deck"
	_deck.sync_to_physics = false
	add_child(_deck)
	Blocks.add_shape(_deck, "Floor", Vector3(SIDE - 0.06, 0.1, SIDE - 0.06), Vector3(0, -0.015, 0))
	var m := FreightMesh.new()
	m.look(0.5, 0.6).box(Vector3(SIDE - 0.06, 0.07, SIDE - 0.06), Vector3(0, -0.035, 0), "#4a4f4a")
	for i: int in 9:
		m.box(Vector3(SIDE - 0.1, 0.004, 0.03), Vector3(0, 0.034, -1.0 + i * 0.25), "#5f6660")
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			m.box(Vector3(0.06, 2.3, 0.06), Vector3(x * 1.13, 0, z * 1.13), "#c2862a")
	for side: float in [-1.0, 1.0]:
		m.box(Vector3(2.3, 0.06, 0.06), Vector3(0, 2.26, side * 1.13), "#c2862a").box(Vector3(0.06, 0.06, 2.3), Vector3(side * 1.13, 2.26, 0), "#c2862a")
	m.box(Vector3(0.12, 0.1, 2.3), Vector3(0, 2.3, 0), "#c2862a")
	for i: int in 16: # Bars on the closed sides.
		m.look(0.4, 0.6).box(Vector3(0.012, 1.1, 0.012), Vector3(-1.1 + i * 0.147, 0.03, -1.13), "#5f6d5c")
		m.box(Vector3(0.012, 1.1, 0.012), Vector3(-upper_side * 1.13, 0.03, -1.1 + i * 0.147), "#5f6d5c")
	m.box(Vector3(2.3, 0.05, 0.03), Vector3(0, 1.12, -1.13), "#5f6d5c").box(Vector3(0.03, 0.05, 2.3), Vector3(-upper_side * 1.13, 1.12, 0), "#5f6d5c")
	m.look(0.2, 0.5).box(Vector3(0.05, 0.36, 0.2), Vector3(-upper_side * 1.08, 1.15, 0.55), "#5f6d5c")
	part(m.mesh(), Vector3.ZERO, _deck)
	for i: int in 2:
		var y := 1.4 - i * 0.14
		ball(0.032, Vector3(-upper_side * 1.05, y, 0.55), "#3d7a46 r0.3" if i == 0 else "#8f2f22 r0.3", _deck)
		handle(["Up", "Down"][i], Vector3(0.14, 0.13, 0.18), Vector3(-upper_side * 1.02, y, 0.55), func(_player: Player) -> void: go(i == 0), _deck)
	_solid_wall(Vector3(2.4, 7.0, 0.06), Vector3(0, 3.5, -1.23))
	_solid_wall(Vector3(0.06, 7.0, 2.4), Vector3(-upper_side * 1.23, 3.5, 0))
	_solid_wall(Vector3(0.06, rise - 0.12, 2.4), Vector3(upper_side * 1.23, (rise - 0.12) / 2.0, 0))
	_solid_wall(Vector3(2.4, 7.0 - 2.4, 0.06), Vector3(0, 2.4 + 2.3, 1.23))
	_gates.append(_gate(Vector3(0, 0, 1.23), 0.0))
	_gates.append(_gate(Vector3(upper_side * 1.23, rise, 0), PI / 2.0))
	for up: int in 2: # Call buttons, beside the gates.
		var at := Vector3(1.42, 1.2, 1.3) if up == 0 else Vector3(upper_side * 1.3, rise + 1.2, 1.42)
		var plate := pivot(at)
		plate.rotation.y = 0.0 if up == 0 else upper_side * PI / 2.0
		rounded(Vector3(0.12, 0.18, 0.05), 0.01, Vector3.ZERO, "#5f6d5c r0.5 m0.2", plate)
		ball(0.028, Vector3(0, 0, 0.03), "#3d7a46 r0.3", plate)
		handle("Call the hoist", Vector3(0.22, 0.28, 0.16), Vector3(0, 0, 0.06), func(_player: Player) -> void: go(up == 1), plate)
	_wheel = pivot(Vector3(0, 6.9, 0))
	cylinder(0.28, 0.08, Vector3.ZERO, "#26282a r0.6 m0.4", _wheel).rotation.z = PI / 2.0
	for i: int in 4:
		box(Vector3(0.09, 0.44, 0.04), Vector3.ZERO, "#5f6660 r0.5 m0.4", _wheel).rotation.x = i * PI / 4.0
	_motor = loop("loop_freight_hoist", Vector3(0, 6.5, 0), -7.0, 28.0)
	_basement = Basement.of(self)
	_basement.power_changed.connect(func(_on: bool) -> void: _check_motor())
	_set_gates(true)


func capture() -> Variant:
	return is_up and not moving


func restore(state: Variant) -> void:
	is_up = bool(state)
	moving = false
	_deck.position.y = rise if is_up else 0.0
	_set_gates(true)


func go(up: bool) -> void:
	if moving:
		return
	if not _basement.power():
		Captions.say(self, "Nothing. The power is off.")
		return
	sound("freight_relay", _deck.position + Vector3(0, 1.2, 0), -8.0)
	if up == is_up:
		return
	is_up = up
	moving = true
	_gone = 0.0
	_set_gates(false)
	_check_motor()


func has_rider(player: Player) -> bool:
	var at := to_local(player.global_position)
	return absf(at.x) < 1.2 and absf(at.z) < 1.2 and at.y > _deck.position.y - 0.3 and at.y < _deck.position.y + 2.0


func _physics_process(delta: float) -> void:
	if not moving:
		return
	if not _basement.power(): # Without a motor it sinks to the bottom, so nobody is left between floors.
		is_up = false
	var to := rise if is_up else 0.0
	var left := absf(to - _deck.position.y)
	_gone = move_toward(_gone, clampf(left * 1.8, 0.08, SPEED), delta * 0.7)
	var step := minf(_gone * delta, left) * signf(to - _deck.position.y)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and has_rider(player):
		player.carry(Vector3(0, step, 0))
		player.rumble = 0.0012
	_deck.position.y += step
	_wheel.rotation.x += step / 0.28
	if left < 0.004:
		_deck.position.y = to
		moving = false
		if player != null:
			player.rumble = 0.0
		sound("freight_hoist_stop", _deck.position, -4.0)
		_check_motor()
		_set_gates(false)


func _check_motor() -> void:
	if moving and _basement.power():
		if not _motor.playing:
			_motor.play()
	else:
		_motor.stop()


func _solid_wall(size: Vector3, at: Vector3) -> void:
	Blocks.add_shape(self, "Wall%d" % get_child_count(), size, at)


## A folding lattice that slides aside.
func _gate(at: Vector3, turn: float) -> Node3D:
	var gate := pivot(at)
	gate.rotation.y = turn
	var lattice := pivot(Vector3(-1.13, 0, 0), gate)
	var m := FreightMesh.new()
	m.look(0.4, 0.6)
	for i: int in 9:
		m.box(Vector3(0.018, GATE_TALL, 0.018), Vector3(i * 0.28, 0.06, 0), "#5f6d5c")
	for i: int in 8:
		for row: int in 3:
			for way: float in [-1.0, 1.0]:
				m.box(Vector3(0.012, 0.66, 0.006), Vector3(0.14 + i * 0.28, 0.12 + row * 0.6, 0.008 * way), "#5f6d5c", Vector3(0, 0, way * 25.0))
	part(m.mesh(), Vector3.ZERO, lattice)
	var body := StaticBody3D.new()
	gate.add_child(body)
	Blocks.add_shape(body, "Shut", Vector3(2.3, 2.2, 0.08), Vector3(0, 1.1, 0))
	_walls.append(body)
	return lattice


## A gate is open only where the cage stands still.
func _set_gates(instant: bool) -> void:
	for i: int in 2:
		var open := not moving and is_up == (i == 1)
		_walls[i].collision_layer = 0 if open else 1
		var wanted := 0.13 if open else 1.0
		if instant:
			_gates[i].scale.x = wanted
		elif not is_equal_approx(_gates[i].scale.x, wanted):
			create_tween().tween_property(_gates[i], "scale:x", wanted, 0.5).set_trans(Tween.TRANS_SINE)
			sound("freight_gate", Vector3(0, i * rise + 1.0, 0), -6.0, 1.0 if open else 0.9)


func _exit_tree() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and moving:
		player.rumble = 0.0
