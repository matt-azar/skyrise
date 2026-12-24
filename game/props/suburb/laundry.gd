class_name SuburbLaundry
extends Prop
## A rotary clothesline. It turns with a push. The shirts come off one at a time,
## and there is always the same number of them.

const ARMS := 1.45
const HIGH := 1.95
const SHIRTS := 6

var _top: Node3D
var _speed := 0.0
var _shirts: Array[Node3D] = []
var _pegs: Array[Interactable] = []
var _taken: Array[int] = []


func _ready() -> void:
	remember()
	cylinder(0.024, HIGH + 0.12, Vector3(0, (HIGH + 0.12) / 2.0, 0), "#c8ccce r0.35 m0.7")
	_top = pivot(Vector3(0, HIGH, 0))
	for i: int in 4:
		var way := Vector3(0, 0, ARMS).rotated(Vector3.UP, TAU * i / 4.0)
		tube([Vector3(0, -0.45, 0), way + Vector3(0, 0.08, 0)], 0.012, "#c8ccce r0.35 m0.7", _top)
		for line: int in 4:
			var from := way * (0.4 + 0.18 * line)
			var to := from.rotated(Vector3.UP, TAU / 4.0)
			tube([from + Vector3(0, 0.02 * line, 0), (from + to) / 2.0 + Vector3(0, 0.02 * line - 0.03, 0), to + Vector3(0, 0.02 * line, 0)], 0.003, "#e8ece8 r0.8", _top)
	for i: int in SHIRTS:
		var angle := TAU * (i / 2) / 3.0 + 0.4
		var side := Vector3(0, 0, ARMS * 0.7).rotated(Vector3.UP, TAU * (i % 4) / 4.0)
		var next := side.rotated(Vector3.UP, TAU / 4.0)
		var hung := pivot(side.lerp(next, 0.32 if i < 4 else 0.7) + Vector3(0, 0.015, 0), _top)
		hung.rotation.y = atan2((next - side).x, (next - side).z) + PI / 2.0
		_shirt(hung, angle)
		_shirts.append(hung)
		_pegs.append(handle("Take down the shirt", Vector3(0.44, 0.6, 0.14), Vector3(0, -0.32, 0), func(player: Player) -> void: _take(i, player), hung))
	handle("Push the line round", Vector3(0.3, 0.5, 0.3), Vector3(0, 1.2, 0), func(_player: Player) -> void:
		_speed = minf(_speed + 1.6, 4.5)
		sound("suburb_line", Vector3(0, HIGH, 0), -9.0)
		set_process(true))
	SuburbTown.of(self).whenever_unseen(self, 12.0, Vector3(0, 1.5, 0), _hang_again)
	set_process(false)


func capture() -> Variant:
	return _taken


func restore(state: Variant) -> void:
	for i: Variant in state:
		_taken.append(int(i))
		_shirts[int(i)].hide()
		_shirts[int(i)].process_mode = Node.PROCESS_MODE_DISABLED


func hanging() -> int:
	return SHIRTS - _taken.size()


func _take(i: int, player: Player) -> void:
	_taken.append(i)
	_shirts[i].hide()
	_pegs[i].enabled = false
	sound("rustle", _shirts[i].global_position - global_position, -8.0)
	var held := Held.new(&"suburb_shirt", "White shirt, still damp", Vector3(0.3, 0.05, 0.24))
	Blocks.add_mesh(held, "Cloth", Blocks.rounded_mesh(Vector3(0.28, 0.05, 0.22), 0.02, "#f1efe8 r0.95"), Vector3(0, 0.03, 0))
	Blocks.add_mesh(held, "Collar", Blocks.rounded_mesh(Vector3(0.12, 0.02, 0.05), 0.008, "#e4e2da r0.95"), Vector3(0, 0.062, -0.06))
	held.verb = "Smell"
	held.on_use = func(_who: Player) -> void: Captions.say(self, "Soap. A little paint.")
	Hands.of(player).take(held)


## Somebody keeps up with the washing.
func _hang_again() -> void:
	if _taken.is_empty() or SuburbTown.of(self).distance_to_player(self) < 5.0:
		return
	var i: int = _taken.pop_front()
	_shirts[i].show()
	_shirts[i].process_mode = Node.PROCESS_MODE_INHERIT
	_pegs[i].enabled = true


func _process(delta: float) -> void:
	_speed *= exp(-0.45 * delta)
	_top.rotation.y += _speed * delta
	for shirt: Node3D in _shirts:
		shirt.rotation.x = move_toward(shirt.rotation.x, minf(_speed * 0.16, 0.6), delta)
	if _speed < 0.02:
		set_process(false)


func _shirt(hung: Node3D, turn: float) -> void:
	var outline := PackedVector2Array([Vector2(-0.17, -0.62), Vector2(0.17, -0.62), Vector2(0.18, -0.16), Vector2(0.33, -0.3), Vector2(0.4, -0.21), Vector2(0.2, 0.0), Vector2(0.06, 0.0), Vector2(0.0, -0.05), Vector2(-0.06, 0.0), Vector2(-0.2, 0.0), Vector2(-0.4, -0.21), Vector2(-0.33, -0.3), Vector2(-0.18, -0.16)])
	part(Shapes.prism(outline, 0.014, Blocks.material("#f1efe8 r0.95")), Vector3.ZERO, hung)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.012, 0.05, 0.022), Vector3(side * 0.15, 0.0, 0), "#b98c58 r0.8", hung)
	for k: int in 4:
		cylinder(0.005, 0.017, Vector3(0, -0.14 - 0.11 * k, 0), "#c8c4b8 r0.4", hung).rotation.x = PI / 2.0
	hung.rotation.z = sin(turn * 5.0) * 0.02
