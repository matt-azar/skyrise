class_name DinerYardSlide
extends Prop
## A rocket to climb, with a slide out of its side. From the hatch at the top one
## sees the whole lot. The still parts are the prop's boxes: the slide runs to +Z and
## the ladder goes up at -X.

const TOP := 2.02 # The hatch's floor.
const FOOT := 0.34
const LONG := 2.72 # How far the slide goes, over the ground.
const START := 0.42 # Where it leaves the rocket.
const CLIMB := 1.25

enum { CLIMBING, SITTING, SLIDING, LANDED }

var state := CLIMBING
var seat: PierSeat

var _rider: Node3D
var _out: Node3D
var _height := 0.0
var _along := 0.0
var _speed := 0.0
var _rung := 0


## The slide's surface: how high it is, a share of the way down.
static func surface(share: float) -> Vector3:
	var fall := smoothstep(0.0, 1.0, share) * 0.45 + share * 0.55
	return Vector3(0, lerpf(TOP, FOOT, fall), START + LONG * share)


func _ready() -> void:
	process_priority = -2
	_rider = pivot(Vector3(-0.85, 0, 0))
	_out = pivot(Vector3(0, 0, START + LONG + 0.55))
	_out.rotation.y = PI
	seat = PierSeat.add(self, "Climb the rocket", "[Space]  Slide      [Esc]  Climb down", Vector3(0.36, 1.7, 0.6), Vector3(-0.72, 1.0, 0), _rider, Vector3.ZERO, -90.0)
	seat.began.connect(_begin)
	seat.finished.connect(_done)
	seat.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and not event.is_echo():
			go())
	set_process(false)


func _begin() -> void:
	state = CLIMBING
	_height = 0.0
	_rung = 0
	_along = 0.0
	_speed = 0.0
	seat.way_out = null
	_put()
	set_process(true)


func _done() -> void:
	set_process(false)


func go() -> void:
	if state != SITTING:
		return
	state = SLIDING
	_speed = 0.8
	sound("diner_yard_slide", Vector3(0, 1.2, START + 1.0), -8.0)


func _put() -> void:
	match state:
		CLIMBING: # Up the ladder, then in through the hatch and round to the slide.
			var up := minf(_height, 1.0)
			var into := smoothstep(0.0, 1.0, _height - 1.0)
			var on_ladder := Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-0.92, 1.62 + up * (TOP - 0.55), 0))
			var inside := Transform3D(Basis(Vector3.UP, -PI), Vector3(0, TOP + 0.74, START - 0.06))
			_rider.transform = on_ladder.interpolate_with(inside, into)
		SITTING:
			_rider.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, TOP + 0.74, START - 0.06))
		SLIDING, LANDED:
			var here := surface(_along)
			var ahead := surface(minf(_along + 0.05, 1.0)) - surface(minf(_along, 0.95))
			_rider.transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, asin(ahead.normalized().y) * 0.35), here + Vector3(0, 0.74, 0))


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	match state:
		CLIMBING:
			_height += delta / CLIMB * (1.0 if _height < 1.0 else 1.4)
			if int(_height * 5.0) > _rung and _height < 1.0:
				_rung = int(_height * 5.0)
				sound("reststop_clunk", Vector3(-0.7, 0.4 * _rung, 0), -20.0, 1.5 + 0.06 * _rung)
			if _height >= 2.0:
				state = SITTING
		SLIDING:
			var slope := (surface(minf(_along + 0.02, 1.0)).y - surface(maxf(_along - 0.02, 0.0)).y) / (LONG * 0.04)
			_speed += (-slope * 6.4 - 0.9) * delta
			_speed = maxf(_speed, 0.7)
			_along += _speed * delta / LONG
			if _along >= 1.0:
				_along = 1.0
				state = LANDED
				_put()
				seat.way_out = _out
				fact("diner_rocket_slide")
				seat.leave()
				return
	_put()
