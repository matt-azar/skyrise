class_name DeepLock
extends Prop
## A lock between the Long Canal and the sump, 2 m lower. The origin is on the
## towpath's level in the middle of the water, 3.2 m wide. Gates stand 3.2 m to
## either side along z. One pull on a chain does it all: shut one pair of gates,
## let the water in or out, open the other. Both chains can be reached from a boat.

const HALF := 1.6
const GATE := 3.2
const RATE := 0.24 # Meters of water each second.
const SWING := 1.3
const GATE_SECONDS := 2.6

var busy := false
var full := true

var _waters: DeepWaters
var _gates: Dictionary[String, Array] = {}
var _shapes: Dictionary[String, CollisionShape3D] = {}
var _wheel: Node3D
var _rush: AudioStreamPlayer3D
var _board: Label3D


func _ready() -> void:
	remember()
	_waters = DeepWaters.of(self)
	for side: float in [-1.0, 1.0]: # The chamber's sides and bottom.
		if side < 0.0:
			continue
		Blocks.add_box(self, "Wall", Vector3(0.35, 2.95, 9.4), Vector3(HALF + 0.175, -1.475, 0.4), "deep_ashlar")
	Blocks.add_box(self, "Bed", Vector3(3.6, 0.2, 7.6), Vector3(0, -3.05, 0.6), "deep_bed")
	Blocks.add_box(self, "Sill", Vector3(3.2, 2.0, 0.3), Vector3(0, -1.95, -GATE + 0.05), "deep_ashlar")
	box(Vector3(0.5, 0.05, 9.0), Vector3(HALF + 0.2, 0.02, 0.4), "deep_ashlar")
	_make_gate("lock_top", -GATE, -0.95)
	_make_gate("lock_low", GATE, -2.95)
	for z: float in [-1.4, 1.6]: # Ladders.
		for i: int in 9:
			box(Vector3(0.03, 0.03, 0.4), Vector3(HALF - 0.05, -0.25 - i * 0.3, z), "#2a2320 r0.7 m0.4")
		for side: float in [-0.2, 0.2]:
			box(Vector3(0.04, 2.8, 0.04), Vector3(HALF - 0.04, -1.4, z + side), "#2a2320 r0.7 m0.4")
	# Water marks.
	for i: int in 5:
		words("%d" % (i + 1), 0.13, Vector3(-HALF + 0.17, -2.4 + i * 0.5, 2.2), Color("cfc9b4"), "serif_bold").rotation.y = PI / 2.0
	_chain(Vector3(-HALF + 0.24, 0.0, 0.1))
	_chain(Vector3(-HALF + 0.24, 0.0, -4.4))
	_chain(Vector3(-HALF + 0.24, -1.6, 5.2))
	_windlass()
	_rush = loop("loop_deep_fill", Vector3(0, -1.5, 0), -4.0, 26.0)
	_show()


func _make_gate(id: String, z: float, foot: float) -> void:
	var tall := 0.35 - foot
	var pair: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		var hinge := pivot(Vector3(side * HALF, 0, z))
		for i: int in 5:
			box(Vector3(0.31, tall, 0.09), Vector3(-side * (0.18 + i * 0.32), foot + tall / 2.0, 0), "deep_wood_own", hinge)
		for y: float in [0.12, foot / 2.0, foot + 0.2]:
			box(Vector3(1.62, 0.14, 0.15), Vector3(-side * 0.82, y, 0), "deep_wood_own", hinge)
			box(Vector3(0.6, 0.06, 0.17), Vector3(-side * 0.3, y, 0), "#1c1f20 r0.6 m0.5", hinge)
		pair.append(hinge)
	_gates[id] = pair
	var shape := CollisionShape3D.new()
	var block := BoxShape3D.new()
	block.size = Vector3(HALF * 2.0, tall, 0.2)
	shape.shape = block
	shape.position = Vector3(0, foot + tall / 2.0, z)
	add_child(shape)
	_shapes[id] = shape


func _chain(at: Vector3) -> void:
	for i: int in 16:
		var link := box(Vector3(0.012 if i % 2 else 0.032, 0.06, 0.032 if i % 2 else 0.012), at + Vector3(0, 1.75 - i * 0.055, 0), "#54493c r0.5 m0.7")
		link.visibility_range_end = 20.0
	ball(0.055, at + Vector3(0, 0.84, 0), "#8f2f22 r0.5")
	handle("Work the lock", Vector3(0.3, 1.1, 0.3), at + Vector3(0, 1.25, 0), _on_used)


func _windlass() -> void:
	var at := Vector3(HALF + 1.0, 0, 0)
	Blocks.add_box(self, "Post", Vector3(0.24, 0.85, 0.24), at + Vector3(0, 0.425, 0), "#1c1f20 r0.55 m0.6")
	_wheel = pivot(at + Vector3(0.18, 0.9, 0))
	var rim: Array[Vector3] = []
	for i: int in 25:
		rim.append(Vector3(0, cos(i * TAU / 24.0), sin(i * TAU / 24.0)) * 0.3)
	tube(rim, 0.018, "#8f2f22 r0.5 m0.3", _wheel)
	for i: int in 3:
		var arm := box(Vector3(0.02, 0.6, 0.03), Vector3.ZERO, "#8f2f22 r0.5 m0.3", _wheel)
		arm.rotation.x = i * PI / 3.0
	handle("Work the lock", Vector3(0.4, 1.3, 0.8), at + Vector3(0.12, 0.7, 0), _on_used)
	box(Vector3(0.02, 0.34, 0.62), Vector3(HALF + 5.24, 1.75, 0.9), "#20352c r0.5")
	_board = words("", 0.075, Vector3(HALF + 5.22, 1.75, 0.9), Color("e8dfc4"), "serif_bold")
	_board.rotation.y = -PI / 2.0


func _on_used(player: Player) -> void:
	work(player)


func work(from: Node) -> void:
	if busy:
		Captions.say(self, "It is already moving.")
		return
	var shutting := "lock_top" if full else "lock_low"
	if _boat_in(shutting):
		Captions.say(self, "The boat is in the gate.")
		return
	busy = true
	fact("lock")
	sound("deep_chain", Vector3(0, 1, 0), -4.0)
	create_tween().tween_property(_wheel, ^"rotation:x", _wheel.rotation.x + TAU * 2.0, 3.0)
	_swing(shutting, false)
	await _pause(GATE_SECONDS + 0.2)
	if not is_inside_tree():
		return
	Captions.say(from, "Water goes out through the wall." if full else "Water comes in through the floor.", 4.0)
	_rush.play()
	var to := DeepWaters.LOW if full else DeepWaters.MAIN
	var fill := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	fill.tween_method(_waters.set_lock_level, _waters.lock_level, to, absf(to - _waters.lock_level) / RATE)
	await fill.finished
	if not is_inside_tree():
		return
	_rush.stop()
	full = not full
	_swing("lock_top" if full else "lock_low", true)
	await _pause(GATE_SECONDS)
	busy = false
	_waters.note("lock")
	_label()


func _pause(seconds: float) -> void:
	var tween := create_tween()
	tween.tween_interval(seconds)
	await tween.finished


func _swing(id: String, open: bool) -> void:
	sound("deep_gate", Vector3(0, 0, _shapes[id].position.z), -3.0, 1.0 if open else 0.92)
	_waters.gates[id] = false
	_shapes[id].set_deferred(&"disabled", open)
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_gates[id][i], ^"rotation:y", side * -SWING if open else 0.0, GATE_SECONDS)
	if open:
		await _pause(GATE_SECONDS * 0.8)
		_waters.gates[id] = true


func _boat_in(id: String) -> bool:
	var line := global_position.z + _shapes[id].position.z
	for boat: Node in get_tree().get_nodes_in_group(FloorManager.PERSIST):
		if boat is DeepBoat:
			var at := (boat as DeepBoat).at
			var reach := absf((boat as DeepBoat).bow().y) * 1.8 + 0.3
			return absf(at.x - global_position.x) < 2.2 and absf(at.y - line) < reach
	return false


## At once, as after loading. The lock always comes back full.
func _show() -> void:
	for id: String in _gates:
		var open := (id == "lock_top") == full
		_waters.gates[id] = open
		_shapes[id].disabled = open
		for i: int in 2:
			(_gates[id][i] as Node3D).rotation.y = (-1.0 if i == 0 else 1.0) * -SWING if open else 0.0
	_waters.set_lock_level(DeepWaters.MAIN if full else DeepWaters.LOW)
	_label()


func _label() -> void:
	_board.text = "LOCK No. 1\nFULL\nOPEN ABOVE" if full else "LOCK No. 1\nEMPTY\nOPEN BELOW"


func capture() -> Dictionary:
	return {"full": full}


func restore(state: Dictionary) -> void:
	full = state.full
	_show()
