extends Prop
## A wall clock for one city. The second hand goes round and the minute does not
## change.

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
	_hand.rotation.z = -floorf(fmod(_time, 60.0)) / 60.0 * TAU
