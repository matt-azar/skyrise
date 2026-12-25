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
	part(SuburbKit.mesh("street/lawn", "pole"), Vector3.ZERO)
	_top = pivot(Vector3(0, HIGH, 0))
	part(SuburbKit.mesh("street/lawn", "line_top"), Vector3.ZERO, _top)
	for i: int in SHIRTS:
		var angle := TAU * (i / 2) / 3.0 + 0.4
		var side := Vector3(0, 0, ARMS * 0.7).rotated(Vector3.UP, TAU * (i % 4) / 4.0)
		var next := side.rotated(Vector3.UP, TAU / 4.0)
		var hung := pivot(side.lerp(next, 0.32 if i < 4 else 0.7) + Vector3(0, 0.015, 0), _top)
		hung.rotation.y = atan2((next - side).x, (next - side).z) + PI / 2.0
		part(SuburbKit.mesh("street/lawn", "shirt"), Vector3.ZERO, hung)
		hung.rotation.z = sin(angle * 5.0) * 0.02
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
	Blocks.add_mesh(held, "Cloth", SuburbKit.mesh("street/lawn", "shirt_folded"), Vector3(0, 0.005, 0))
	held.verb = "Smell"
	held.on_use = func(_who: Player) -> void: Captions.say(self, "It smells of soap.")
	Hands.of(player).take(held)


## Hangs the shirts again.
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
