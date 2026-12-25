class_name SuburbBlind
extends Prop
## A roller blind with a sunny view printed on it. Behind this one is the city.
## The origin is on the wall under the window, facing in.

const WIDE := 1.5
const TOP := 2.12
const LOW := 0.74

var is_up := false

var _cloth: Node3D
var _pull: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	cylinder(0.03, WIDE + 0.06, Vector3(0, TOP, 0.05), "#f0ece0 r0.6").rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]: # What it turns in.
		rounded(Vector3(0.006, 0.075, 0.09), 0.002, Vector3(side * (WIDE / 2 + 0.036), TOP, 0.045), "chrome")
		cylinder(0.008, 0.02, Vector3(side * (WIDE / 2 + 0.04), TOP, 0.05), "chrome").rotation.z = PI / 2.0
	_cloth = pivot(Vector3(0, TOP, 0.05))
	var tall := TOP - LOW
	box(Vector3(WIDE, tall, 0.004), Vector3(0, -tall / 2, 0), "#bcd6e4 r0.9", _cloth)
	box(Vector3(WIDE, tall * 0.34, 0.005), Vector3(0, -tall * 0.83, 0), "#8fb56a r0.9", _cloth)
	cylinder(0.12, 0.0055, Vector3(0.42, -0.3, 0), "#f6e6a0 r0.9", _cloth).rotation.x = PI / 2.0
	for i: int in 3: # Three houses, printed.
		var x := -0.48 + 0.42 * i
		box(Vector3(0.24, 0.18, 0.006), Vector3(x, -tall * 0.62, 0), ["#f0dfa8 r0.9", "#a3cdb4 r0.9", "#e8b8b4 r0.9"][i], _cloth)
		part(Shapes.prism(PackedVector2Array([Vector2(-0.15, 0), Vector2(0.15, 0), Vector2(0, 0.09)]), 0.006, Blocks.material("#6d6a72 r0.9")), Vector3(x, -tall * 0.62 + 0.09, 0), _cloth)
		box(Vector3(0.04, 0.09, 0.007), Vector3(x, -tall * 0.62 - 0.045, 0), "#f4f1e8 r0.9", _cloth)
	_pull = pivot(Vector3(0, LOW, 0.05))
	rounded(Vector3(WIDE, 0.03, 0.014), 0.005, Vector3.ZERO, "#e4dfd0 r0.6", _pull)
	tube([Vector3(0, 0, 0), Vector3(0, -0.12, 0)], 0.002, "#e4dfd0 r0.8", _pull)
	var ring: Array[Vector3] = []
	for i: int in 17:
		ring.append(Vector3(sin(TAU * i / 16.0) * 0.016, -0.137 + cos(TAU * i / 16.0) * 0.016, 0))
	tube(ring, 0.0035, "#c8b68c r0.5", _pull)
	_handle = handle("", Vector3(WIDE, TOP - LOW + 0.1, 0.1), Vector3(0, (TOP + LOW) / 2, 0.06), func(_player: Player) -> void: pull(not is_up))
	pull(false, true)


func capture() -> Variant:
	return is_up


func restore(state: Variant) -> void:
	pull(bool(state), true)


func pull(up: bool, instant := false) -> void:
	is_up = up
	_handle.prompt = "Pull down the blind" if up else "Raise the blind"
	var part_left := 0.06 if up else 1.0
	var low := TOP - (TOP - LOW) * part_left
	if instant:
		_cloth.scale.y = part_left
		_pull.position.y = low
		return
	sound("suburb_blind", Vector3(0, TOP, 0), -8.0)
	var seconds := 0.28 if up else 0.7
	create_tween().tween_property(_cloth, ^"scale:y", part_left, seconds).set_trans(Tween.TRANS_QUAD)
	create_tween().tween_property(_pull, ^"position:y", low, seconds).set_trans(Tween.TRANS_QUAD)
