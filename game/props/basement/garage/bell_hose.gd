class_name GarageLap
extends Prop
## An air hose across the lane that rings a bell under every axle. Driving from it
## down one ramp, across the lower deck, up the other and back over it is a lap,
## and the attendants kept a board of those.

signal lapped(seconds: float)

const BEST := "garage:best_lap"
const RUNNING := "garage:laps"
const GROUP := &"garage_lap"

@export var wide := 7.4

var going := false
var time := 0.0

var _low := false # Has been down to the lower deck.
var _sides := {} # Which halves of it were seen.
var _last := {}


func _ready() -> void:
	add_to_group(GROUP)
	tube([Vector3(0, 0.018, -wide / 2.0), Vector3(0, 0.018, wide / 2.0)], 0.017, "#131313 r0.8")
	for z: float in [-wide / 2.0 + 0.3, 0.0, wide / 2.0 - 0.3]:
		box(Vector3(0.12, 0.012, 0.05), Vector3(0, 0.03, z), "steel")
	Blocks.light_from_probes(self)


func _physics_process(delta: float) -> void:
	var car := driven_by_player(self)
	if car == null:
		going = false
		_last.clear()
		return
	if going:
		time += delta
		var low := car.global_position.y - global_position.y < -3.0
		if low:
			_low = true
			_sides[car.global_position.x > 0.0] = true
	for i: int in 2:
		var spot: Array = car.spec.wheels[i]
		var at := to_local(car.global_transform * Vector3(0, 0, spot[1]))
		if absf(at.z) < wide / 2.0 and absf(at.y) < 1.0 and _last.has(i) and signf(at.x) != signf(_last[i]) and absf(at.x) < 2.0:
			sound("garage_bell", Vector3(0, 0.6, 0), 2.0, 1.0 if i == 1 else 0.97)
			if i == 1:
				_crossed()
		_last[i] = at.x


func _crossed() -> void:
	if going and _low and _sides.size() == 2:
		var best: float = Facts.value(BEST, 0.0)
		if best <= 0.0 or time < best:
			Facts.put(BEST, time, ["garage"])
		Facts.put(RUNNING, int(Facts.value(RUNNING, 0)) + 1, ["garage"])
		Captions.say(self, "Lap time: %s" % clock(time))
		lapped.emit(time)
	elif going and _low and time < 120.0:
		Captions.say(self, "That lap did not count. Drive down one ramp and up the other.")
	going = true
	time = 0.0
	_low = false
	_sides = {}


## The car the player drives, or nothing.
static func driven_by_player(from: Node) -> GarageCar:
	var player := from.get_tree().get_first_node_in_group(&"player") as Player
	var seat := player.station as GarageDriver if player != null else null
	return seat.car if seat != null else null


static func clock(seconds: float) -> String:
	return "%d:%04.1f" % [int(seconds / 60.0), fmod(seconds, 60.0)]
