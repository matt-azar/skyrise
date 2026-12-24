class_name RomeBrutusGate
extends Prop
## The gate of the orchard, with a knocker. Two leaves stand folded back against the wall.
## The origin is on the ground in the middle of the opening, and +Z is the orchard's side.

const WIDE := 2.2
const TALL := 2.15
const OPEN := 2.75 # Radians.

var is_open := true

var _leaves: Array[AnimatableBody3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		var leaf := AnimatableBody3D.new()
		leaf.sync_to_physics = false
		leaf.position = Vector3(side * WIDE / 2.0, 0, 0.13)
		add_child(leaf)
		_leaves.append(leaf)
		_build(leaf, side)
		_handles.append(handle("", Vector3(0.9, 1.3, 0.14), Vector3(-side * 0.6, 1.35, 0), func(_player: Player) -> void: swing(not is_open), leaf))
	var knocker := handle("Knock", Vector3(0.18, 0.24, 0.16), Vector3(-0.12, 1.32, -0.07), func(_player: Player) -> void: knock(), _leaves[1])
	knocker.name = "Knocker"
	swing(true, true)


func _build(leaf: Node3D, side: float) -> void:
	var made := BowlingAssembly.new()
	for i: int in 6:
		made.box(Vector3(0.17, TALL - 0.12 - 0.03 * absf(sin(i * 2.3 + side)), 0.03), Vector3(-side * (0.1 + i * 0.178), TALL / 2.0, 0), "rome_timber_moving")
	for y: float in [0.35, 1.75]:
		made.box(Vector3(1.05, 0.12, 0.035), Vector3(-side * 0.54, y, 0.03), "#4a3423 r0.8")
		made.box(Vector3(0.75, 0.035, 0.012), Vector3(-side * 0.4, y, -0.021), "#34322f r0.6 m0.6")
	part(made.build(), Vector3.ZERO, leaf)
	Blocks.add_shape(leaf, "Shape", Vector3(1.07, TALL, 0.06), Vector3(-side * 0.54, TALL / 2.0, 0))
	if side > 0.0: # A plain ring on a plate. On the outside, so it faces the orchard while the gate is open.
		cylinder(0.05, 0.012, Vector3(-0.12, 1.36, -0.025), "#7a5a30 r0.42 m0.85", leaf).rotation.x = PI / 2.0
		var ring: Array[Vector3] = []
		for i: int in 13:
			ring.append(Vector3(-0.12 + sin(TAU * i / 12.0) * 0.055, 1.31 + cos(TAU * i / 12.0) * 0.055, -0.045))
		tube(ring, 0.008, "#7a5a30 r0.42 m0.85", leaf)


func knock() -> void:
	sound("rome_brutus_knock", Vector3(0.9, 1.3, 0.1), -3.0)
	var rome := Rome.of(self)
	if rome != null:
		rome.tell(&"brutus_knock")


func swing(now: bool, instant := false) -> void:
	is_open = now
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		_handles[i].prompt = "Shut the gate" if now else "Open the gate"
		var turn := side * OPEN if now else 0.0
		if instant:
			_leaves[i].rotation.y = turn
		else:
			create_tween().tween_property(_leaves[i], ^"rotation:y", turn, 0.9).set_trans(Tween.TRANS_SINE)
	if not instant:
		sound("creak", Vector3(0, 1, 0), -10.0, 0.8)
