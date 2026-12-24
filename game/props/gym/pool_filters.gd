extends Prop
## Three sand filters. Backwash them and the pool gets clearer: 0.17 for each.

const TANKS: Array[float] = [-1.5, 0.0, 1.5]
const SECONDS := 4.6

var _gauges: Array[GymPoolGauge] = []
var _wheels: Array[GymPoolWheel] = []
var _clean: Array[bool] = [false, false, false]
var _busy := false


func _ready() -> void:
	remember()
	for i: int in 3:
		_gauges.append(GymPoolGauge.add_to(self, Vector3(TANKS[i] - 0.27, 1.2, 0.5), 0.085, "PSI", 0.8))
		_wheels.append(GymPoolWheel.add_to(self, Vector3(TANKS[i], 0.88, 0.84), 0.12, GymClub.ORANGE))
		box(Vector3(0.02, 0.02, 0.1), Vector3(TANKS[i], 0.88, 0.8), "chrome")
		words(str(i + 1), 0.26, Vector3(TANKS[i] + 0.27, 1.0, 0.475), Color("f1ece0"), "bold").rotation.y = 0.5
		handle("Backwash filter %d" % (i + 1), Vector3(0.4, 0.5, 0.35), Vector3(TANKS[i], 0.88, 0.82), _on_used.bind(i))


func _on_used(_player: Player, i: int) -> void:
	if _busy:
		return
	if _clean[i]:
		Captions.say(self, "Filter %d is clean. The sand is resting." % (i + 1))
		return
	if not GymPool.of(self).settings.pump:
		Captions.say(self, "Nothing moves. The pumps are off.")
		return
	_busy = true
	_wheels[i].turn(1.0)
	sound("gym_pool_valve", Vector3(TANKS[i], 0.9, 0.8), -6.0)
	sound("gym_pool_rush", Vector3(TANKS[i], 0.9, 0.3), -2.0)
	_gauges[i].value = 0.1
	await get_tree().create_timer(SECONDS).timeout
	if not is_inside_tree():
		return
	_busy = false
	_clean[i] = true
	_wheels[i].turn(-1.0)
	sound("gym_pool_valve", Vector3(TANKS[i], 0.9, 0.8), -10.0, 1.1)
	_gauges[i].value = 0.38
	_tell()
	var done := _clean.count(true)
	Captions.say(self, "The water in the pool is clearer already." if done < 3 else "Three out of three. You could read a newspaper at the far end.")


func _tell() -> void:
	GymPool.of(self).put(&"clarity", 1.0 - 0.17 * _clean.count(true))


func capture() -> Dictionary:
	return {"clean": _clean.duplicate()}


func restore(state: Dictionary) -> void:
	_clean.assign(state.get("clean", _clean))
	for i: int in 3:
		if _clean[i]:
			_gauges[i].value = 0.38
