class_name LibLadder
extends "res://game/props/moby/library_ladder.gd"
## A rolling ladder on a bookcase's brass rail. Its origin is the case's, and
## `reach` is how far it rolls each way.


func _ready() -> void:
	remember()
	_car = pivot(Vector3(start, 0, 0))
	_car.add_child((load("res://game/props/generated/lib_core_ladder_body.tscn") as PackedScene).instantiate())
	_station = station("Climb the ladder", "", Vector3(0.36, 1.5, 0.12), Vector3(0, 0.95, 0.5), Vector3(0, EYE, 0.75), Vector3(0, EYE, 0))
	remove_child(_station)
	_car.add_child(_station)
	for side: float in [-1.0, 1.0]:
		_pushers.append(handle("Push the ladder", Vector3(0.12, 1.6, 0.3), Vector3(side * 0.27, 0.95, 0.45), func(_player: Player) -> void: _push(-side), _car))
	_station.began.connect(_mount)
	_station.finished.connect(_step_off, CONNECT_DEFERRED)
	_station.pressed.connect(_on_pressed)
	set_process(false)


## Up there, a book is taken into the hand and the reader stays on the ladder.
func _process(delta: float) -> void:
	super(delta)
	if _climbed > 1.0:
		Lanthorn.stamp(self, "ladder")
