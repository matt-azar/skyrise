extends Prop
## Two pipes with a slot down the front, one plastic and one copper. The same magnet
## goes down both. In the copper it makes currents that hold it back, and it takes its
## time.

const TOP := 1.06
const LOW := 0.1
const SPEEDS: Array[float] = [0.0, 0.17] # Where drag balances weight, in meters a second. 0 for none.
const X: Array[float] = [-0.09, 0.09]

var times: Array[float] = [0.0, 0.0]

var _magnets: Array[Node3D] = []
var _at: Array[float] = [TOP, TOP]
var _speed: Array[float] = [0.0, 0.0]
var _since := -1.0
var _use: Interactable


func _ready() -> void:
	for i: int in 2:
		var magnet := pivot(Vector3(X[i], TOP, 0))
		cylinder(0.016, 0.028, Vector3(0, 0.014, 0), "#b9bcbd r0.2 m1", magnet)
		cylinder(0.0162, 0.013, Vector3(0, 0.0205, 0), "#b5322a r0.4", magnet)
		_magnets.append(magnet)
	LabPhysicsKit.label(self, "PLASTIC", 0.022, Vector3(X[0], 0.045, 0.082))
	LabPhysicsKit.label(self, "COPPER", 0.022, Vector3(X[1], 0.045, 0.082))
	_use = handle("Drop both magnets", Vector3(0.32, 1.05, 0.16), Vector3(0, 0.6, 0), func(_by: Player) -> void:
		if _since >= 0.0:
			return
		_since = 0.0
		_at = [TOP, TOP]
		_speed = [0.0, 0.0]
		times = [0.0, 0.0]
		sound("lab_physics_tap", Vector3(0, TOP, 0), -14.0, 1.4)
		set_process(true))
	set_process(false)


func _process(delta: float) -> void:
	_since += delta
	var landed := 0
	for i: int in 2:
		if _at[i] <= LOW:
			landed += 1
			continue
		if SPEEDS[i] > 0.0:
			_speed[i] = SPEEDS[i] * (1.0 - exp(-_since * 9.81 / SPEEDS[i]))
		else:
			_speed[i] += 9.81 * delta
		_at[i] -= _speed[i] * delta
		if _at[i] <= LOW:
			_at[i] = LOW
			times[i] = _since
			sound("lab_physics_clink", Vector3(X[i], LOW, 0), -6.0 if i == 0 else -16.0)
		_magnets[i].position.y = _at[i]
	if landed == 2 and _since > maxf(times[0], times[1]) + 1.2: # Back on top, for the next visitor.
		for magnet: Node3D in _magnets:
			magnet.position.y = TOP
		_since = -1.0
		set_process(false)
