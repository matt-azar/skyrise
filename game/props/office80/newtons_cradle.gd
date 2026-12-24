class_name Office80Cradle
extends Prop
## Five steel balls on strings. Each is a real pendulum, and each knock passes
## its speed along the row.

const COUNT := 5
const BALL := 0.0135
const STRING := 0.108
const TOP := 0.158
const PULL := 0.72
const STEP := 1.0 / 600.0
const BOUNCE := 0.993
const AIR := 0.05

var angles := PackedFloat64Array([0, 0, 0, 0, 0])
var speeds := PackedFloat64Array([0, 0, 0, 0, 0])

var _station: PropStation
var _hangers: Array[Node3D] = []
var _pulled := 0
var _count := 1
var _lift := 0.0
var _left_over := 0.0
var _hardest := 0.0
var _quiet := 0.0


func _ready() -> void:
	for i: int in COUNT:
		var hanger := pivot(Vector3((i - 2) * BALL * 2.0, TOP, 0))
		ball(BALL, Vector3(0, -STRING, 0), "#c8ccd0 r0.08 m1", hanger)
		cylinder(0.002, 0.004, Vector3(0, -STRING + BALL + 0.001, 0), "chrome", hanger)
		for side: float in [-1.0, 1.0]:
			part(Shapes.tube(PackedVector3Array([Vector3(0, 0, side * 0.048), Vector3(0, -STRING + BALL + 0.002, 0)]), 0.0003, Blocks.material("#d8d8d0 r0.4"), 4), Vector3.ZERO, hanger)
		Office80Brandt.fuse(hanger)
		_hangers.append(hanger)
	_station = station("Swing the balls", "Hold [1] to [4]  Pull that many back     [Q]  Still them", Vector3(0.22, 0.18, 0.15), Vector3(0, 0.09, 0), Vector3(0.04, 0.2, 0.42), Vector3(0, 0.075, 0))
	_station.field_of_view = 45.0
	_station.pressed.connect(_on_pressed)
	_station.finished.connect(_release)
	set_process(false)


func pull(count: int) -> void:
	_pulled = clampi(count, 1, 4)
	_lift = 0.0
	set_process(true)


func _release() -> void:
	_pulled = 0


func _on_pressed(event: InputEvent) -> void:
	var which := Captions.picked(event)
	if which >= 0 and which < 4:
		pull(which + 1)
	elif event is InputEventKey and not event.is_pressed() and _pulled > 0 and not event.is_action(&"fire"):
		_release()
	elif event.is_action_pressed(&"fire"):
		pull(_count)
	elif event.is_action_released(&"fire"):
		_release()
	elif Office80Brandt.step_of(event) != 0:
		_count = clampi(_count + Office80Brandt.step_of(event), 1, 4)
		Captions.say(self, "%d" % _count, 0.8)
	elif event.is_action_pressed(&"extra"):
		for i: int in COUNT:
			speeds[i] *= 0.05
			angles[i] *= 0.15
		sound("office80_cradle", Vector3(0, 0.05, 0), -22.0, 0.8)


func _process(delta: float) -> void:
	if _pulled > 0:
		_lift = minf(_lift + delta * 2.2, 1.0)
		for i: int in _pulled:
			angles[i] = lerpf(angles[i], -PULL * smoothstep(0.0, 1.0, _lift), minf(delta * 14.0, 1.0))
			speeds[i] = 0.0
	_left_over += minf(delta, 0.05)
	while _left_over >= STEP:
		_left_over -= STEP
		advance()
	for i: int in COUNT:
		_hangers[i].rotation.z = angles[i]
	_quiet += delta
	if _hardest > 0.12 and _quiet > 0.045:
		sound("office80_cradle", Vector3(0, 0.05, 0), clampf(linear_to_db(_hardest / 7.0), -34.0, -3.0), randf_range(0.985, 1.015))
		_quiet = 0.0
	_hardest = 0.0
	var energy := 0.0
	for i: int in COUNT:
		energy += absf(angles[i]) + absf(speeds[i]) * 0.1
	if energy < 0.006 and _pulled == 0:
		set_process(false)


## One small step of time.
func advance() -> void:
	for i: int in COUNT:
		if i < _pulled:
			continue
		speeds[i] -= (9.81 / STRING * sin(angles[i]) + speeds[i] * AIR) * STEP
		angles[i] += speeds[i] * STEP
	# A knock runs down the whole row before anything else moves.
	for sweep: int in COUNT * 2:
		var knocked := false
		for i: int in COUNT - 1:
			var closing := speeds[i] - speeds[i + 1]
			if angles[i] < angles[i + 1] - 0.00001 or closing <= 0.00001:
				continue
			var swap := closing * (1.0 + BOUNCE) / 2.0
			if i >= _pulled:
				speeds[i] -= swap
			speeds[i + 1] += swap
			_hardest = maxf(_hardest, closing)
			knocked = true
		if not knocked:
			break
