extends "res://game/props/penthouse/library_ladder.gd"
## The library's ladder, on a brass rail along the bookcases.

const BODY := "res://game/props/generated/moby_library_ladder_body.tscn" # Loaded late, as it is made from data.


func _ready() -> void:
	remember()
	_car = pivot(Vector3(start, 0, 0))
	_car.add_child((load(BODY) as PackedScene).instantiate())
	_station = station("Climb the ladder", "", Vector3(0.36, 1.5, 0.12), Vector3(0, 0.95, 0.5), Vector3(0, EYE, 0.75), Vector3(0, EYE, 0))
	remove_child(_station)
	_car.add_child(_station)
	for side: float in [-1.0, 1.0]:
		_pushers.append(handle("Push the ladder", Vector3(0.12, 1.6, 0.3), Vector3(side * 0.27, 0.95, 0.45), func(_player: Player) -> void: _push(-side), _car))
	_station.began.connect(_mount)
	_station.finished.connect(_step_off, CONNECT_DEFERRED)
	_station.pressed.connect(_on_pressed)
	set_process(false)


func _push(way: float) -> void:
	var to := clampf(_car.position.x + way * 1.2, -reach, reach)
	if is_equal_approx(to, _car.position.x):
		sound("click", _car.position + Vector3(0, 2.3, 0.2), -12.0, 0.6)
		return
	Sounds.play(_car, "moby_library_ladder", Vector3(0, 0.3, 0.5), -7.0)
	create_tween().tween_property(_car, "position:x", to, 1.0).set_trans(Tween.TRANS_SINE)
