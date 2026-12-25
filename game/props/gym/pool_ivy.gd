class_name GymPoolIvy
extends Node3D
## The count that the board keeps for lane 2. It was left at 63 lengths.

const MILE := 64
const LANE := 1
const FACT := "gym.pool.mile"

var pool: GymPool
var count := 63


func _ready() -> void:
	pool.laps.length_swum.connect(_on_length)


func _on_length(lane: int, _seconds: float, _under: bool) -> void:
	if lane == LANE and count == MILE - 1:
		count = MILE
		Facts.put(FACT)
		pool.changed.emit(&"count")
