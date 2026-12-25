class_name CasinoBackLock
extends RefCounted
## The works of a combination lock with three wheels, as in a real one. The dial drives
## the third wheel, which picks up the second, which picks up the first, each only after
## almost a whole turn the same way. Each wheel has one notch, and the bolts are free when
## all three notches lie under the fence.
##
## Turning left brings higher numbers to the mark. Left four times to the first number,
## right three times to the second, left twice to the third.

const MARKS := 100
const PLAY := 95.0 # How far a wheel turns before it catches the next.
const SLACK := 1.6 # How far off a notch may be.

var dial := 0.0 # Counted on past 100, so whole turns are kept.
var wheels: Array[float] = [0.0, 0.0, 0.0] # First to third.

var _notches: Array[float] = []


func _init(numbers: Array[int]) -> void:
	# Dial it right once, and cut the notches where the wheels came to rest.
	turn(300.0 + numbers[0])
	turn(-_down(dial, numbers[1], 3))
	turn(_up(dial, numbers[2], 2))
	for wheel: float in wheels:
		_notches.append(fposmod(wheel, MARKS))
	dial = 0.0
	wheels.assign([-31.0, -58.0, -12.0])


## Turns the dial by some marks, left if above 0. Returns how many wheels began to move.
func turn(by: float) -> int:
	var before := wheels.duplicate()
	dial += by
	var driver := dial
	var moved := 0
	for i: int in [2, 1, 0]:
		var gap := driver - wheels[i]
		wheels[i] = driver - PLAY if gap > PLAY else driver if gap < 0.0 else wheels[i]
		driver = wheels[i]
		moved += 1 if not is_equal_approx(before[i], wheels[i]) else 0
	return moved


## The number at the mark.
func number() -> int:
	return posmod(roundi(dial), MARKS)


## How far a wheel's notch is from the fence, from -50 to 50 marks.
func off(wheel: int) -> float:
	return wrapf(wheels[wheel] - _notches[wheel], -50.0, 50.0)


func is_free() -> bool:
	return range(3).all(func(i: int) -> bool: return absf(off(i)) <= SLACK)


## How far to turn left, or right, until a number has come up so many times.
func _up(from: float, to: int, times: int) -> float:
	var first := fposmod(to - from, MARKS)
	return (first if first > 0.5 else float(MARKS)) + MARKS * (times - 1)


func _down(from: float, to: int, times: int) -> float:
	var first := fposmod(from - to, MARKS)
	return (first if first > 0.5 else float(MARKS)) + MARKS * (times - 1)
