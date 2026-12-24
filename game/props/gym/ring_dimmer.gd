extends GymRingProp
## The studio's dimmer: a big knob, and a button for sunrise. The origin is on
## the wall in the middle of the plate.

const LEVELS: Array[float] = [0.0, 0.2, 0.45, 0.75, 1.0]
const NAMES: Array[String] = ["Off", "Low", "Half", "Bright", "Full"]

var _knob: Node3D
var _dial: Interactable
var _at := 3


func _ready() -> void:
	_knob = pivot(Vector3(0, 0.035, 0.012))
	var turned := lathe([Vector2(0.036, 0), Vector2(0.036, 0.004), Vector2(0.028, 0.008), Vector2(0.026, 0.028), Vector2(0, 0.03)], Vector3.ZERO, "chrome", _knob)
	turned.rotation.x = PI / 2.0
	box(Vector3(0.004, 0.02, 0.002), Vector3(0, 0.016, 0.03), "#e4572e r0.5", _knob)
	for i: int in 5:
		var angle := _angle(i)
		box(Vector3(0.0035, 0.009, 0.002), Vector3(-sin(angle) * 0.047, 0.035 + cos(angle) * 0.047, 0.012), "#1c2b4a r0.6").rotation.z = angle
	cylinder(0.014, 0.012, Vector3(0, -0.055, 0.016), "#f2b632 r0.4").rotation.x = PI / 2.0
	words("SUNRISE", 0.012, Vector3(0, -0.083, 0.013), Color("1c2b4a"), "bold")
	_dial = handle("", Vector3(0.12, 0.11, 0.06), Vector3(0, 0.04, 0.03), func(_by: Player) -> void: turn())
	handle("Sunrise", Vector3(0.12, 0.05, 0.05), Vector3(0, -0.06, 0.025), func(_by: Player) -> void:
		GymRingLights.of(self).sunrise()
		sound(S + "key", Vector3.ZERO, -10.0)
		tell("The lights go out. Then, very slowly, morning.", 3.5)
		fact("gym_ring_sunrise"))
	FloorManager.when_complete(_read)


func turn() -> void:
	_at = (_at + 1) % LEVELS.size()
	GymRingLights.of(self).set_level(LEVELS[_at])
	sound("click", Vector3.ZERO, -12.0, 0.9)
	_show()


func _read() -> void:
	var lights: GymRingLights = GymRingLights.of(self)
	if lights == null:
		return
	for i: int in LEVELS.size():
		if absf(LEVELS[i] - lights.level) < 0.05:
			_at = i
	_show()


func _angle(step: int) -> float:
	return deg_to_rad(120.0 - 60.0 * step)


func _show() -> void:
	_knob.rotation.z = _angle(_at)
	_dial.prompt = "Lights: " + NAMES[_at].to_lower()
