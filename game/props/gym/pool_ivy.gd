class_name GymPoolIvy
extends Node3D
## Somebody swims in lane 2. There is a ring on the water with every stroke and
## a line of bubbles below, and the counter goes up by itself. It stops at 63.

const MILE := 64
const STOPS_AT := 63
const LANE := 1
const PACE := 17.0 # Seconds for a length.
const TURN := 12.1
const STROKE := 1.1
const MANNERS := 10.0 # Seconds she waits after the player has left her lane.
const FACT := "gym.pool.mile"

var pool: GymPool
var count := 57
## The warm light along lane 2 when the mile is done: z, strength.
var thanks := Vector4.ZERO

var _along := -1.0 # -1 at the north wall, 1 at the south.
var _way := 1.0
var _left := 3 # Lengths until she rests.
var _wait := 14.0
var _stroke := 0.0
var _trail: GPUParticles3D


func _ready() -> void:
	_trail = pool.bubbles(44, 2.6, 0.07)
	add_child(_trail)
	pool.laps.length_swum.connect(_on_length)


## What the board shows for lane 2 while nobody else swims there.
func shown() -> int:
	return count


func is_swimming() -> bool:
	return count < STOPS_AT and _wait <= 0.0


## Where she is, in the basin's space.
func place() -> Vector3:
	return Vector3(GymPool.LANES[LANE], GymPool.WATER_Y - 0.25, _along * TURN)


func _physics_process(delta: float) -> void:
	if count >= STOPS_AT:
		_trail.emitting = false
		set_physics_process(false)
		return
	if _is_crowded():
		_wait = maxf(_wait, MANNERS)
	_wait -= delta
	_trail.emitting = _wait <= 0.0
	if _wait > 0.0:
		return
	_along += _way * delta * 2.0 / PACE
	_trail.position = place() + Vector3(0, -0.12, -_way * 0.5)
	_stroke += delta
	if _stroke > STROKE:
		_stroke = 0.0
		pool.ripple(place() + Vector3(0.22 if randf() < 0.5 else -0.22, 0, _way * 0.4), 0.42)
		pool.sound("gym_pool_stroke_%d" % randi_range(1, 3), place(), -19.0, randf_range(1.0, 1.1))
	if _along * _way >= 1.0:
		_along = _way
		_way = -_way
		count += 1
		pool.changed.emit(&"count")
		pool.ripple(place(), 0.6)
		_left -= 1
		if _left <= 0:
			_left = randi_range(2, 3)
			_wait = randf_range(20.0, 45.0)


func _is_crowded() -> bool:
	var player := pool.swimmer()
	if player == null:
		return false
	var at := pool.to_local(player.global_position)
	return GymPool.lane_at(at) == LANE or Vector2(at.x - place().x, at.z - place().z).length() < 2.4


func _on_length(lane: int, _seconds: float, _under: bool) -> void:
	if lane == LANE and count == STOPS_AT:
		_finish_the_mile()


## The last one, together.
func _finish_the_mile() -> void:
	count = MILE
	Facts.put(FACT)
	pool.changed.emit(&"count")
	pool.changed.emit(&"mile")
	GymClub.tell(self, &"mile", {})
	var from := pool.to_local(pool.swimmer().global_position).z if pool.swimmer() != null else -TURN
	var tween := create_tween()
	tween.tween_callback(pool.sound.bind("gym_pool_lapwing", Vector3(14.35, 6.0, -12.0), -4.0)).set_delay(1.2)
	tween.tween_property(self, ^"thanks", Vector4(from, 1.0, 0, 0), 1.0).from(Vector4(from, 0.0, 0, 0))
	tween.tween_property(self, ^"thanks", Vector4(-from, 1.0, 0, 0), 6.0).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, ^"thanks", Vector4(-from, 0.0, 0, 0), 5.0)
	for i: int in 6: # Somebody swims beside the light, once.
		var at := Vector3(14.35, GymPool.WATER_Y, lerpf(from, -from, i / 5.0))
		get_tree().create_timer(2.2 + i * 1.1).timeout.connect(pool.ripple.bind(at, 0.45))


## Once the mile is done it stays done.
static func is_done() -> bool:
	return Facts.has(FACT)


## She stops where she is for some seconds.
func rest(seconds: float) -> void:
	_wait = maxf(_wait, seconds)
