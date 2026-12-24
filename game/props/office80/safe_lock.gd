class_name Office80Lock
extends RefCounted
## A combination lock with three wheels. A number counts when the dial turns
## back on it or rests there, and being one off is good enough.

const NUMBERS: Array[int] = [10, 17, 86]

var number := 0
## How many wheels are lined up.
var caught := 0

var _way := 0


static func apart(a: int, b: int) -> int:
	var gap := posmod(a - b, 100)
	return mini(gap, 100 - gap)


## Turns one mark: right (1) counts down, left (-1) counts up. True if a wheel caught.
func turn(way: int) -> bool:
	var before := caught
	if _way != 0 and way != _way:
		_turned_back()
	_way = way
	number = posmod(number - way, 100)
	return caught > before


## The dial has stopped for a moment. True if a wheel caught.
func rest() -> bool:
	if caught < 3 and apart(number, NUMBERS[caught]) <= 1:
		caught += 1
		return true
	return false


func opens() -> bool:
	return caught == 3 or caught == 2 and apart(number, NUMBERS[2]) <= 1


func _turned_back() -> void:
	if rest():
		return
	# Going a little too far and coming back is not a mistake.
	if caught > 0 and apart(number, NUMBERS[caught - 1]) <= 3 or caught < 3 and apart(number, NUMBERS[caught]) <= 4:
		return
	caught = 1 if apart(number, NUMBERS[0]) <= 1 else 0
