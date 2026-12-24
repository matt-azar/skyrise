class_name BowlingPlay
## Sizes of a lane, and the physics layer its balls and pins have to themselves.
## A lane's origin is on the ground at the foul line. The pins are at -Z.

const LAYER := 1 << 8

const TOP := 0.015 # Height of the boards.
const HALF := 0.527 # Half a lane's width.
const GUTTER := 0.235
const GUTTER_DEPTH := 0.075
const PITCH := 1.75
const APPROACH := 4.3
const HEAD_PIN := -18.29
const DECK_END := -19.2
const PIT_END := -20.1
const SPACING := 0.3048
const ROW := 0.264
const BALL := 0.108 # A ball's radius.

## Physics steps a second while a ball is rolling. Thin pins and fast balls need it.
const FINE_TICKS := 240

static var _users := 0
static var _usual := 60


## Runs physics finely until `coarse` is called as many times.
static func fine() -> void:
	if _users == 0:
		_usual = Engine.physics_ticks_per_second
		Engine.physics_ticks_per_second = FINE_TICKS
		Engine.max_physics_steps_per_frame = 12
	_users += 1


static func coarse() -> void:
	_users -= 1
	if _users == 0:
		Engine.physics_ticks_per_second = _usual
		Engine.max_physics_steps_per_frame = 8


static func surface(friction: float, bounce: float) -> PhysicsMaterial:
	var made := PhysicsMaterial.new()
	made.friction = friction
	made.bounce = bounce
	return made


## Pin 1 is in front, and numbers run left to right in each row behind it.
static func spot(pin: int) -> Vector3:
	var row := 0
	var first := 1
	while pin >= first + row + 1:
		first += row + 1
		row += 1
	return Vector3((pin - first - row / 2.0) * SPACING, TOP, HEAD_PIN - row * ROW)
