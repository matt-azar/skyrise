class_name CasinoNeonChair
extends Prop
## A lawn chair in the sign yard, set down exactly here by somebody.

signal filled(now: bool)

var _seat: Seat
var _was := false


func _ready() -> void:
	add_to_group(&"casino_neon_chair")
	_seat = get_node(^"Seat1") as Seat
	_seat.used.connect(func(_player: Player) -> void: set_process(true))
	set_process(false)


func _process(_delta: float) -> void:
	var now := _seat.sitter != null
	if now != _was:
		_was = now
		filled.emit(now)
	if not now:
		set_process(false)
