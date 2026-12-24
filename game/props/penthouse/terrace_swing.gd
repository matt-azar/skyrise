extends PenthouseTerraceProp
## A bench on ropes. Sit down and push off with Space.

const PIVOT := 2.28
const GRAVITY_OVER_LENGTH := 9.8 / 1.8

var _hung: Node3D
var _seat: Seat
var _angle := 0.0
var _speed := 0.0
var _was := 0.0
var _hinted := false


func _ready() -> void:
	_hung = pivot(Vector3(0, PIVOT, 0))
	for i: int in 5: # Slats.
		rounded(Vector3(1.24, 0.024, 0.082), 0.008, Vector3(0, 0.44 - PIVOT, -0.19 + i * 0.094), "pent_walnut", _hung)
	rounded(Vector3(1.2, 0.07, 0.44), 0.03, Vector3(0, 0.487 - PIVOT, 0.0), "pent_velvet", _hung)
	for i: int in 3:
		rounded(Vector3(1.24, 0.07, 0.02), 0.008, Vector3(0, 0.66 + i * 0.105 - PIVOT, -0.235 - i * 0.012), "pent_walnut", _hung)
	rounded(Vector3(0.36, 0.34, 0.12), 0.055, Vector3(-0.4, 0.68 - PIVOT, -0.13), "pent_rust", _hung).rotation = Vector3(-0.25, 0.18, 0.1)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.6, 0.02, 0), Vector3(side * 0.6, 0.86 - PIVOT, -0.02), Vector3(side * 0.6, 0.45 - PIVOT, 0.2)], 0.009, "pent_brass", _hung)
		tube([Vector3(side * 0.6, 0.86 - PIVOT, -0.02), Vector3(side * 0.6, 0.66 - PIVOT, -0.24), Vector3(side * 0.6, 0.45 - PIVOT, -0.2)], 0.009, "pent_brass", _hung)
		tube([Vector3(side * 0.6, 0.7 - PIVOT, -0.22), Vector3(side * 0.6, 0.72 - PIVOT, 0.06), Vector3(side * 0.6, 0.62 - PIVOT, 0.12)], 0.014, "pent_walnut", _hung)
	_seat = Seat.new()
	_seat.name = "Seat1"
	_seat.position = Vector3(0, 0.52 - PIVOT, 0.0)
	_seat.size = Vector3(1.2, 1.1, 0.6)
	_hung.add_child(_seat)
	# The shape stands on the ground, not on the pivot.
	(_seat.get_child(0) as Node3D).position.y = 0.55 - 0.52
	_seat.used.connect(func(player: Player) -> void:
		fact("terrace_swing")
		_speed = 0.35
		await get_tree().process_frame
		player.hint_changed.emit("[Space]  Push off      Walk to stand up"))
	handle("Give it a push", Vector3(1.3, 0.12, 0.1), Vector3(0, 0.98 - PIVOT, -0.27), func(_player: Player) -> void: _speed += 0.7, _hung)


func _process(delta: float) -> void:
	var riding := _seat.sitter != null
	if riding and Input.is_action_just_pressed(&"fire") and absf(_angle) < 0.45:
		_speed += 0.42 if _speed >= 0.0 else -0.42
	if absf(_angle) < 0.0005 and absf(_speed) < 0.002:
		return
	_was = _speed
	_speed += (-GRAVITY_OVER_LENGTH * sin(_angle) - _speed * (0.09 if riding else 0.2)) * delta
	_angle = clampf(_angle + _speed * delta, -0.62, 0.62)
	_hung.rotation.x = _angle
	if signf(_was) != signf(_speed) and absf(_angle) > 0.07:
		sound("penthouse_terrace_creak", Vector3(0.6, PIVOT, 0), -20.0 + 10.0 * absf(_angle), 0.9 if _angle > 0.0 else 1.05)

