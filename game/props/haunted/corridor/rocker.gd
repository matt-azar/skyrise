extends Prop
## A rocking chair that has only just been left.

var _amount := 0.0
var _seat: Seat


func _ready() -> void:
	_seat = Seat.new()
	_seat.position = Vector3(0, 0.42, 0.05)
	_seat.size = Vector3(0.6, 1.1, 0.7)
	add_child(_seat)
	HauntedHouse.behind_back(self, 6.0, Vector3(0, 0.6, 0), func() -> void:
		if HauntedHouse.of(self).distance(global_position) < 9.0:
			_amount = 1.0)


func _process(delta: float) -> void:
	_amount = 1.0 if _seat.sitter != null else move_toward(_amount, 0.0, delta * 0.12)
	rotation.x = 0.0 if _amount <= 0.0 else 0.07 * _amount * sin(Time.get_ticks_msec() / 1000.0 * 2.3)
