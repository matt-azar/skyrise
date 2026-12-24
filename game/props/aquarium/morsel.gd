class_name Morsel
extends RefCounted
## A handful of food sinking through a tank.

const BITES := 24
const SINK_SPEED := 0.16
const LASTS := 40.0

var food: StringName
## In the tank's own space.
var at: Vector3
var bites := BITES
var age := 0.0


func _init(new_food: StringName, new_at: Vector3) -> void:
	food = new_food
	at = new_at


## Takes a bite. Returns false once it is gone.
func eat() -> bool:
	bites -= 1
	return bites >= 0


func is_gone() -> bool:
	return bites <= 0 or age > LASTS
