extends Prop
## Mrs. Tansy's rocking chair. It rocks for a while after somebody sits down.

var _swing := 0.0
var _time := 0.0
var _seat: Seat
var _creak := 0


func _ready() -> void:
	_seat = Seat.new()
	_seat.position = Vector3(0, 0.44, 0.02)
	_seat.size = Vector3(0.6, 1.1, 0.7)
	add_child(_seat)
	_seat.used.connect(func(_by: Player) -> void:
		_swing = 0.09)


func _process(delta: float) -> void:
	var house := HauntedHouse.of(self)
	if house == null or house.distance(global_position) > 12.0:
		return
	_swing *= exp(-0.35 * delta)
	_time += delta
	rotation.x = sin(_time * 2.6) * _swing
	var beat := int(_time * 2.6 / PI)
	if beat != _creak:
		_creak = beat
		if _swing > 0.03:
			sound("greenhouse_creak", Vector3.ZERO, -30.0 + _swing * 90.0, 0.8)
