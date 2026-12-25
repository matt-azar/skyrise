class_name LibRareGate
extends Prop
## The iron gate at the top of the stairs: two leaves that fold back flat against
## the wall. The air in the room stays right only while it is shut.

const GROUP := &"lib_rare_gate"
const WIDE := 0.62
const TALL := 2.3
const OPEN := 176.0

var open := true

var _leaves: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	for side: int in [-1, 1]:
		var leaf := pivot(Vector3(side * 0.645, 0, 0))
		part(_leaf(side), Vector3.ZERO, leaf)
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		Blocks.add_shape(body, "Leaf", Vector3(WIDE, TALL, 0.04), Vector3(-side * WIDE / 2.0, 0, 0))
		leaf.add_child(body)
		_handles.append(handle("Shut the gate", Vector3(WIDE, 0.9, 0.1), Vector3(-side * WIDE / 2.0, 1.15, 0), _use, leaf))
		_leaves.append(leaf)
	_set_now()


func capture() -> Dictionary:
	return {"open": open}


func restore(state: Dictionary) -> void:
	open = bool(state.get("open", true))
	_set_now()


func _set_now() -> void:
	for i: int in 2:
		_leaves[i].rotation.y = _turn(i)
		_handles[i].prompt = "Shut the gate" if open else "Open the gate"


## Both swing into the room, which is to the north.
func _turn(i: int) -> float:
	return (deg_to_rad(OPEN) * (1.0 if i == 0 else -1.0)) if open else 0.0


func _use(_player: Player) -> void:
	open = not open
	sound("lib_rare_gate", Vector3(0, 1.1, 0), -6.0, 1.0 if open else 0.92)
	var swing := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i: int in 2:
		_handles[i].prompt = "Shut the gate" if open else "Open the gate"
		swing.tween_property(_leaves[i], "rotation:y", _turn(i), 1.3)


## Verdigris bars in a frame, with a lantern worked into the middle.
func _leaf(side: int) -> ArrayMesh:
	var iron := "#4a6b60 r0.6 m0.4"
	var gilt := "#b08c46 r0.4 m0.8"
	var pieces: Array[Array] = []
	var x0 := 0.0
	var x1 := -side * WIDE
	for x: float in [x0, x1]:
		pieces.append([Ironwork.box(Vector3(0.028, TALL - 0.04, 0.028), 0.004, iron), Vector3(x - signf(x1) * 0.0 + (0.014 if x == minf(x0, x1) else -0.014), TALL / 2.0 + 0.01, 0)])
	for y: float in [0.04, 0.5, 1.62, TALL - 0.03]:
		pieces.append([Ironwork.box(Vector3(WIDE, 0.026, 0.024), 0.003, iron), Vector3(x1 / 2.0, y, 0)])
	for i: int in 5:
		var x := x1 * (i + 1.0) / 6.0
		pieces.append([Ironwork.rod(Vector3(x, 0.05, 0), Vector3(x, 0.5, 0), 0.006, iron, 6), Vector3.ZERO])
		pieces.append([Ironwork.rod(Vector3(x, 1.62, 0), Vector3(x, TALL - 0.03, 0), 0.006, iron, 6), Vector3.ZERO])
		if i != 2:
			pieces.append([Ironwork.rod(Vector3(x, 0.5, 0), Vector3(x, 1.62, 0), 0.006, iron, 6), Vector3.ZERO])
		pieces.append([Shapes.sphere(Vector3.ONE * 0.022, Blocks.material(gilt), 10), Vector3(x, 1.62, 0)])
		pieces.append([Ironwork.spun([Vector2(0.004, 0), Vector2(0.013, 0.02), Vector2(0, 0.06)], gilt, 8), Vector3(x, TALL - 0.02, 0)])
	var mid := x1 / 2.0
	var ring := TorusMesh.new()
	ring.inner_radius = 0.082
	ring.outer_radius = 0.1
	ring.rings = 28
	ring.ring_segments = 8
	ring.material = Blocks.material(gilt)
	pieces.append([ring, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(mid, 1.06, 0))])
	pieces.append([Ironwork.rod(Vector3(mid, 0.5, 0), Vector3(mid, 0.97, 0), 0.006, iron, 6), Vector3.ZERO])
	pieces.append([Ironwork.rod(Vector3(mid, 1.15, 0), Vector3(mid, 1.62, 0), 0.006, iron, 6), Vector3.ZERO])
	pieces.append([Ironwork.box(Vector3(0.05, 0.075, 0.012), 0.004, gilt), Vector3(mid, 1.05, 0)])
	pieces.append([Ironwork.box(Vector3(0.07, 0.01, 0.016), 0.003, iron), Vector3(mid, 1.007, 0)])
	pieces.append([Ironwork.box(Vector3(0.07, 0.01, 0.016), 0.003, iron), Vector3(mid, 1.093, 0)])
	return Ironwork.join(pieces)
