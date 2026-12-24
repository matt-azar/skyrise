class_name GymPoolLaps
extends Node3D
## The touchpads at both ends of each lane, and what the counter board shows.
##
## A length runs from touching one end to touching the other. A dive from the
## block counts as leaving the north end.

signal length_swum(lane: int, seconds: float, under_water: bool)

const NORTH := -1
const SOUTH := 1
const PAD := 0.75 # How near the wall a hand reaches it.
const REST := 6.0 # Longer than this at the wall, or standing still, is a rest.
const SHOWN_FOR := 25.0 # A lane keeps its last swim this long after the swimmer left.

var pool: GymPool
## For each lane: lengths, last (seconds or NAN), began (clock or NAN), idle (seconds since anyone swam there).
var lanes: Array[Dictionary] = []

var _lane := -1
var _from := 0 # The end last touched.
var _began := 0.0
var _under := true
var _in_a_row := 0
var _still := 0.0
var _clock := 0.0


func _ready() -> void:
	for i: int in 3:
		lanes.append({"lengths": 0, "last": NAN, "began": NAN, "idle": 1000.0})


## A racing dive from a block.
func start(lane: int) -> void:
	_lane = lane
	_from = NORTH
	_began = _clock
	_under = true
	_in_a_row = 0
	_still = 0.0
	lanes[lane] = {"lengths": 0, "last": NAN, "began": _clock, "idle": 0.0}


## The seconds to show for a lane: running, the last length, or NAN.
func shown_seconds(lane: int) -> float:
	var row := lanes[lane]
	return _clock - float(row.began) if not is_nan(row.began) else float(row.last)


func is_idle(lane: int) -> bool:
	return float(lanes[lane].idle) > SHOWN_FOR


func capture() -> Array:
	return lanes.map(func(row: Dictionary) -> int: return int(row.lengths))


func restore(saved: Array) -> void:
	for i: int in mini(saved.size(), 3):
		lanes[i].lengths = int(saved[i])


func _physics_process(delta: float) -> void:
	_clock += delta
	for row: Dictionary in lanes:
		row.idle += delta
	var player := pool.swimmer()
	if player == null:
		if _lane >= 0 and (_from == 0 or _clock - _began > 3.0): # Out of the water, though not in the middle of a dive.
			_stop()
		return
	var at := pool.to_local(player.global_position)
	var lane := GymPool.lane_at(at)
	if lane != _lane:
		if _lane >= 0:
			lanes[_lane].began = NAN
		_lane = lane
		_from = 0
		_in_a_row = 0
	var row := lanes[lane]
	row.idle = 0.0
	var end := NORTH if at.z < GymPool.LOW.z + PAD else SOUTH if at.z > GymPool.HIGH.z - PAD else 0
	if absf(at.z) < GymPool.HIGH.z - 2.5 and not player.is_under_water():
		_under = false
	if player.velocity.length() < 0.35:
		_still += delta
		if _still > REST:
			_in_a_row = 0
			row.began = NAN
	else:
		_still = 0.0
	if end == 0:
		return
	if _from == -end and _in_the_middle_since():
		_finish(lane, _clock - _began)
	if _from != end:
		_from = end
	# The clock starts again when the swimmer leaves the wall.
	_began = _clock
	_under = true
	row.began = _clock


func _in_the_middle_since() -> bool:
	return _clock - _began > 5.0


func _finish(lane: int, seconds: float) -> void:
	var row := lanes[lane]
	if _in_a_row == 0:
		row.lengths = 0
	_in_a_row += 1
	row.lengths = _in_a_row
	row.last = seconds
	pool.sound("gym_pool_pad", Vector3(GymPool.LANES[lane], GymPool.WATER_Y, _from * -12.4), -6.0)
	GymClub.post(self, "swim_length", seconds)
	if _under:
		GymClub.post(self, "swim_breath", seconds)
	GymClub.post(self, "swim_lengths", _in_a_row)
	var words := "%s: %.1f seconds%s" % ["1 length" if _in_a_row == 1 else "%d lengths" % _in_a_row, seconds, ", all of it under water" if _under else ""]
	Captions.say(self, words, 3.0)
	length_swum.emit(lane, seconds, _under)


func _stop() -> void:
	lanes[_lane].began = NAN
	_lane = -1
	_from = 0
	_in_a_row = 0
