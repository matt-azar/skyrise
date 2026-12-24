extends Prop
## A wall clock for one city. The second hand climbs to twelve and thinks better
## of it.

@export var city := "NEW YORK"
@export var ink := "#f3ead3"

var _hand: Node3D
var _time := 0.0


func _ready() -> void:
	words(city, 0.075, Vector3(0, -0.29, 0.03), Color(ink), "round")
	_hand = pivot(Vector3(0, 0, 0.036))
	box(Vector3(0.004, 0.17, 0.002), Vector3(0, 0.055, 0), "#c9652a r0.5", _hand)
	_time = float(absi(hash(city)) % 50)


func _process(delta: float) -> void:
	_time += delta
	# One minute, except that the last second never comes.
	var second := floorf(fmod(_time, 61.0))
	if second >= 59.0:
		second = 59.0 - absf(sin(_time * 5.0)) * 0.35
	_hand.rotation.z = -second / 60.0 * TAU
