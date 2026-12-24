class_name DinerCounterStool
extends Prop
## A counter stool that spins, with whoever sits on it.

const TURNS := 2.0 # Around, from one good push.

var _top: Node3D
var _seat: Seat
var _push: Interactable
var _speed := 0.0
var _sitter: Player


func _ready() -> void:
	_top = pivot(Vector3(0, 0.53, 0))
	part(DinerCounterMesh.once("stool top", _build), Vector3.ZERO, _top)
	_seat = Seat.new()
	_seat.position = Vector3(0, 0.65, 0)
	_seat.size = Vector3(0.4, 0.75, 0.4)
	add_child(_seat)
	_seat.used.connect(func(player: Player) -> void:
		_sitter = player
		set_process(true)
		sound("diner_counter_sit", Vector3(0, 0.65, 0), -14.0))
	_push = handle("Spin the stool", Vector3(0.24, 0.3, 0.24), Vector3(0, 0.38, 0), func(_player: Player) -> void: spin())
	set_process(false)


static func _build(mesh: DinerCounterMesh) -> void:
	mesh.lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.15, 0.02), Vector2(0.178, 0.026), Vector2(0.182, 0.032), Vector2(0.176, 0.038), Vector2(0.182, 0.044), Vector2(0.176, 0.05), Vector2(0.182, 0.056), Vector2(0.176, 0.062)], Vector3.ZERO, "chrome", Vector3.ZERO, 32)
	mesh.lathe([Vector2(0.176, 0.062), Vector2(0.186, 0.072), Vector2(0.187, 0.088), Vector2(0.176, 0.106), Vector2(0.15, 0.118), Vector2(0.1, 0.124), Vector2(0.03, 0.122), Vector2(0, 0.119)], Vector3.ZERO, "#b81f2b r0.28", Vector3.ZERO, 32)
	mesh.lathe([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.011, 0.004), Vector2(0, 0.0055)], Vector3(0, 0.118, 0), "#efe4cb r0.36", Vector3.ZERO, 12)
	var piping: Array[Vector3] = []
	for i: int in 33:
		piping.append(Vector3(sin(TAU * i / 32.0) * 0.1865, 0.075, cos(TAU * i / 32.0) * 0.1865))
	mesh.tube(piping, 0.004, "#efe4cb r0.36", 6)


## Sends it around. A second push while it turns makes it faster.
func spin() -> void:
	_speed = minf(_speed + TURNS * TAU * 0.62, 22.0)
	sound("diner_counter_spin", Vector3(0, 0.6, 0), -9.0, randf_range(0.94, 1.08))
	set_process(true)


func is_spinning() -> bool:
	return _speed > 0.02


func _process(delta: float) -> void:
	var turn := _speed * delta
	_speed = maxf(_speed - (0.35 + _speed * 0.55) * delta, 0.0)
	_top.rotation.y = fposmod(_top.rotation.y + turn, TAU)
	if _sitter != null:
		if _seat.sitter != _sitter: # They got up, a little dizzy.
			_sitter = null
		else:
			_sitter.yaw += turn
			_reach_from_seat(_sitter)
	if _sitter == null:
		_push.position = Vector3(0, 0.38, 0)
		_push.prompt = "Spin the stool"
		if not is_spinning():
			set_process(false)


## While somebody sits, the push is off the counter's edge, straight below their eyes.
func _reach_from_seat(player: Player) -> void:
	var ahead := Vector3(-sin(player.yaw), 0, -cos(player.yaw))
	_push.global_position = global_position + ahead * 0.34 + Vector3.UP * 0.66
	_push.prompt = "Push off"
