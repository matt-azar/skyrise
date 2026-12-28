class_name InfernoB15Ladder
extends "res://game/props/moby/library_ladder.gd"
## A rolling ladder on the rail of a stack of drawers. Its origin is the middle of the stack's front.

const DARK := "res://game/props/generated/inferno_b15_ladder_body.tscn" # Loaded late, as it is made from data.


func _ready() -> void:
	remember()
	_car = pivot(Vector3(start, 0, 0))
	_car.add_child((load(DARK) as PackedScene).instantiate())
	_station = station("Climb the ladder", "", Vector3(0.36, 1.5, 0.12), Vector3(0, 0.95, 0.5), Vector3(0, EYE, 0.75), Vector3(0, EYE, 0))
	remove_child(_station)
	_car.add_child(_station)
	for side: float in [-1.0, 1.0]:
		_pushers.append(handle("Push the ladder", Vector3(0.12, 1.6, 0.3), Vector3(side * 0.27, 0.95, 0.45), func(_player: Player) -> void: _push(-side), _car))
	_station.began.connect(_mount)
	_station.finished.connect(_step_off, CONNECT_DEFERRED)
	_station.pressed.connect(_on_pressed)
	set_process(false)
