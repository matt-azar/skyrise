extends Prop
## Five metronomes on one loose shelf. Each nudges the shelf a little, and so
## they fall into step, as Huygens noticed of two clocks in 1665.

const Stock := preload("res://game/props/mall/east16/stock.gd")
const MANY := 5
const GAP := 0.24
const PULL := 0.6
const COLORS: Array[String] = ["#d86c9c r0.4", "#1f8a86 r0.4", "#f0b040 r0.4", "#eaa888 r0.4", "#6a3a62 r0.4"]

@export var top := 0.86

var swinging: Array[bool] = []
## 1 when all that are swinging swing together.
var agreement := 0.0

var _phase: Array[float] = []
var _speed: Array[float] = []
var _swing: Array[float] = []
var _arms: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _together := 0.0
var _said := false


func _ready() -> void:
	for i: int in MANY:
		var at := Vector3((i - 2) * GAP, top, 0)
		var body := lathe([Vector2(0.085, 0), Vector2(0.085, 0.015), Vector2(0.036, 0.235), Vector2(0, 0.245)], at, COLORS[i])
		body.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.085, 0), Vector2(0.085, 0.015), Vector2(0.036, 0.235), Vector2(0, 0.245)]), Blocks.material(COLORS[i]), 4)
		body.rotation.y = PI / 4
		var arm := pivot(at + Vector3(0, 0.05, 0.075))
		box(Vector3(0.006, 0.21, 0.004), Vector3(0, 0.105, 0), "chrome", arm)
		box(Vector3(0.026, 0.024, 0.01), Vector3(0, 0.13 + i * 0.012, 0.002), "brass", arm)
		_arms.append(arm)
		_phase.append(0.0)
		_speed.append(TAU * (0.86 + 0.01 * (i - 2)))
		_swing.append(0.0)
		swinging.append(false)
		_handles.append(handle("Start the metronome", Vector3(0.18, 0.28, 0.2), at + Vector3(0, 0.13, 0.02), func(_player: Player) -> void: set_going(i, not swinging[i])))


func set_going(i: int, on: bool) -> void:
	swinging[i] = on
	_handles[i].prompt = "Stop the metronome" if on else "Start the metronome"
	if on:
		_phase[i] = PI / 2
	sound("mall_latch", _arms[i].position, -14.0, 1.2)
	_said = false


func _physics_process(delta: float) -> void:
	if not Stock.near(self, 12.0):
		return
	var going: Array[int] = []
	for i: int in MANY:
		_swing[i] = move_toward(_swing[i], 1.0 if swinging[i] else 0.0, delta * 0.8)
		if swinging[i]:
			going.append(i)
		if _swing[i] > 0.0 or _arms[i].rotation.z != 0.0:
			_arms[i].rotation.z = -sin(_phase[i]) * 0.5 * _swing[i]
	if going.is_empty():
		agreement = 0.0
		return
	var sum := Vector2.ZERO
	for i: int in going:
		sum += Vector2.from_angle(_phase[i])
	sum /= going.size()
	agreement = sum.length()
	for i: int in going:
		var before := sin(_phase[i])
		_phase[i] = wrapf(_phase[i] + delta * (_speed[i] + PULL * agreement * sin(sum.angle() - _phase[i])), -PI, PI)
		if signf(before) != signf(sin(_phase[i])):
			sound("mall_metronome", _arms[i].position, -13.0, 0.9 + i * 0.05)
	_together = _together + delta if going.size() == MANY and agreement > 0.985 else 0.0
	if _together > 3.0 and not _said:
		_said = true
		Captions.say(self, "They have agreed on something.")
