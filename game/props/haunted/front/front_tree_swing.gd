class_name HauntedFrontSwing
extends HauntedProp
## A swing hung from the dead tree. It carries whoever sits on it, can be
## pushed, and is sometimes found moving after a look away. The origin is on the
## ground under it, and it swings toward +Z.

@export var hang := 2.95

const PULL := 9.8

var angle := 0.0
var speed := 0.0

var _top: Node3D
var _seat: Seat
var _creak := 0.0


func _ready() -> void:
	_top = pivot(Vector3(0, hang, 0))
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.24, 0.02, 0), Vector3(side * 0.235, -hang * 0.5, 0), Vector3(side * 0.23, 0.45 - hang, 0)], 0.011, "#6b5a40 r1", _top)
		ball(0.022, Vector3(side * 0.23, 0.42 - hang, 0), "#6b5a40 r1", _top)
	rounded(Vector3(0.56, 0.035, 0.24), 0.008, Vector3(0, 0.47 - hang, 0), "haunted_boards", _top)
	words("PIP'S", 0.05, Vector3(0, 0.47 - hang, 0.1215), Color("2a1a10"), "hand", _top).shaded = true
	var ground := pivot(Vector3(0, -hang, 0), _top)
	_seat = Seat.new()
	_seat.position = Vector3(0, 0.49, 0)
	_seat.size = Vector3(0.7, 0.9, 0.5)
	_seat.prompt = "Sit on the swing"
	ground.add_child(_seat)
	handle("Push the swing", Vector3(0.62, 0.5, 0.2), Vector3(0, 1.25 - hang, 0), func(by: Player) -> void:
		push(1.5 if to_local(by.global_position).z < 0.0 else -1.5), _top)
	set_process(false)
	_seat.used.connect(func(_by: Player) -> void: push(1.2))
	HauntedHouse.behind_back(self, 24.0, Vector3(0, 1, 0), _stir)


func push(by: float) -> void:
	speed += by / hang
	set_process(true)


func _stir() -> void:
	var house := HauntedHouse.of(self)
	if _seat.sitter == null and absf(angle) < 0.05 and house.player_place() == "yard" and house.is_restless():
		angle = 0.24
		push(0.4)


func _process(delta: float) -> void:
	var before := speed
	speed -= PULL / hang * sin(angle) * delta
	speed *= 1.0 - 0.09 * delta
	if _seat.sitter != null and absf(angle) < 0.34:
		speed *= 1.0 + 0.14 * delta # Whoever sits keeps it going.
	angle += speed * delta
	_top.rotation.x = -angle
	if (before > 0.0) != (speed > 0.0) and absf(angle) > 0.06:
		sound("haunted_front_creak", Vector3(0, hang, 0), linear_to_db(clampf(absf(angle) * 0.7, 0.03, 0.4)), 1.25)
	if _seat.sitter == null and absf(angle) < 0.004 and absf(speed) < 0.004:
		set_process(false)
