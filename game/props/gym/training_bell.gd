extends Prop
## An interval bell on the wall. The dial says how often it rings, and the hand
## goes round once in between.

const EVERY: Array[float] = [0.0, 30.0, 60.0, 180.0]
const NAMES: Array[String] = ["off", "every 30 seconds", "every minute", "every 3 minutes"]
const DIAL := Vector3(0, 0, 0.058)

var setting := 0

var _left := 0.0
var _hand: Node3D
var _knob: Node3D
var _gong: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var made := BowlingAssembly.new()
	made.cylinder(0.105, 0.004, DIAL, "#f1ece0 r0.6", Vector3(90, 0, 0), 32)
	for i: int in 12:
		var turn := TAU * i / 12.0
		made.box(Vector3(0.004, 0.018, 0.001), DIAL + Vector3(sin(turn), cos(turn), 0) * 0.09 + Vector3(0, 0, 0.0025), "#1c2b4a r0.6", Vector3(0, 0, -rad_to_deg(turn)))
	made.text("INTERVAL", 0.02, DIAL + Vector3(0, 0.045, 0.0026), "#1c2b4a r0.6", "round")
	for i: int in 4:
		var turn := deg_to_rad(60.0 - i * 40.0)
		made.text(["OFF", "30", "1", "3"][i], 0.016, Vector3(-sin(turn) * 0.05, -0.16 + cos(turn) * 0.045, 0.0565), "#1c2b4a r0.6", "bold")
	part(made.build(), Vector3.ZERO)
	_hand = pivot(DIAL + Vector3(0, 0, 0.005))
	box(Vector3(0.006, 0.08, 0.002), Vector3(0, 0.032, 0), "#e4572e r0.5", _hand)
	cylinder(0.01, 0.004, Vector3.ZERO, "#e4572e r0.5", _hand).rotation.x = PI / 2.0
	_knob = pivot(Vector3(0, -0.16, 0.056))
	cylinder(0.022, 0.024, Vector3(0, 0, 0.012), "#1c2b4a r0.35", _knob).rotation.x = PI / 2.0
	box(Vector3(0.004, 0.018, 0.002), Vector3(0, 0.011, 0.025), "#f2b632 r0.5", _knob)
	_gong = pivot(Vector3(0, 0.235, 0.03))
	var bell := lathe([Vector2(0.07, 0.0), Vector2(0.074, 0.004), Vector2(0.066, 0.026), Vector2(0.04, 0.045), Vector2(0, 0.052)], Vector3.ZERO, "#cfd2d6 r0.26 m0.5", _gong)
	bell.rotation.x = PI / 2.0
	handle("Ring the bell", Vector3(0.18, 0.18, 0.12), Vector3(0, 0.235, 0.05), func(_player: Player) -> void: _ring(0.0))
	_handle = handle("", Vector3(0.24, 0.34, 0.1), Vector3(0, -0.05, 0.04), func(_player: Player) -> void:
		_choose((setting + 1) % EVERY.size())
		sound("gym_training_lever", Vector3(0, -0.16, 0.06), -8.0, 1.3))
	_choose(0)


func capture() -> Variant:
	return setting


func restore(state: Variant) -> void:
	_choose(int(state))


func _choose(now: int) -> void:
	setting = now
	_left = EVERY[setting]
	_handle.prompt = "Interval bell: %s" % NAMES[setting]
	_knob.rotation.z = deg_to_rad(60.0 - setting * 40.0)
	_hand.rotation.z = 0.0
	set_process(setting > 0)


func _process(delta: float) -> void:
	_left -= delta
	_hand.rotation.z = -TAU * (1.0 - _left / EVERY[setting])
	if _left <= 0.0:
		_left += EVERY[setting]
		_ring(2.0)


func _ring(louder: float) -> void:
	sound("gym_training_bell", Vector3(0, 0.235, 0.05), -4.0 + louder)
	var tween := create_tween()
	for i: int in 5:
		tween.tween_property(_gong, "rotation:z", 0.05 * (1 if i % 2 == 0 else -1) * (5 - i) / 5.0, 0.03)
	tween.tween_property(_gong, "rotation:z", 0.0, 0.04)
