extends Prop
## An air compressor: a switch, a gauge that climbs, and a valve to let it out.

const FULL := 100.0

var on := false
var pressure := 0.0

var _needle: Node3D
var _motor: AudioStreamPlayer3D
var _switch: Interactable
var _wheel: Node3D


func _ready() -> void:
	remember()
	cylinder(0.075, 0.03, Vector3(0.22, 0.86, 0.2), "museum_brass").rotation.x = PI / 2.0
	cylinder(0.066, 0.032, Vector3(0.22, 0.86, 0.201), "#f0ead8 r0.4").rotation.x = PI / 2.0
	for i: int in 6:
		var turn := deg_to_rad(225.0 - 54.0 * i)
		words(str(i * 20), 0.016, Vector3(0.22 + cos(turn) * 0.048, 0.86 + sin(turn) * 0.048, 0.2185), Color("26241f"), "sign")
	_needle = pivot(Vector3(0.22, 0.86, 0.22))
	box(Vector3(0.004, 0.05, 0.002), Vector3(0, 0.02, 0), "#a02a20", _needle)
	_wheel = pivot(Vector3(-0.1, 0.86, 0.2))
	lathe([Vector2(0.03, -0.006), Vector2(0.038, 0.0), Vector2(0.03, 0.006), Vector2(0.024, 0.0), Vector2(0.03, -0.006)], Vector3.ZERO, "#a02a20 r0.4", _wheel).rotation.x = PI / 2.0
	box(Vector3(0.055, 0.007, 0.007), Vector3.ZERO, "#a02a20 r0.4", _wheel)
	_motor = loop("loop_museum_lab_compressor", Vector3(0, 0.6, 0), -12.0, 18.0)
	_switch = handle("", Vector3(0.5, 0.3, 0.3), Vector3(0, 0.62, 0.12), func(_player: Player) -> void:
		on = not on
		sound("breaker", Vector3(0, 0.6, 0.2), -12.0)
		_show())
	handle("Open the valve", Vector3(0.12, 0.12, 0.1), Vector3(-0.1, 0.86, 0.21), func(_player: Player) -> void:
		create_tween().tween_property(_wheel, "rotation:z", _wheel.rotation.z + PI, 0.5)
		if pressure < 4.0:
			Captions.say(self, "Nothing left in the tank.")
			return
		sound("museum_lab_hiss", Vector3(-0.1, 0.86, 0.2), -10.0 + pressure * 0.06)
		create_tween().tween_property(self, "pressure", 0.0, 1.5)
		set_process(true))
	_show()


func capture() -> Dictionary:
	return {"pressure": pressure}


func restore(state: Dictionary) -> void:
	pressure = state.get("pressure", 0.0)
	_show()


func _process(delta: float) -> void:
	if on:
		pressure += delta * 5.0
		if pressure >= FULL:
			pressure = FULL
			on = false
			sound("breaker", Vector3(0, 0.6, 0.2), -12.0)
			_show()
	_needle.rotation_degrees.z = 135.0 - pressure * 2.7 + (sin(Time.get_ticks_msec() * 0.06) * 1.2 if on else 0.0)
	if not on and (pressure <= 0.0 or pressure >= FULL):
		set_process(false)


func _show() -> void:
	_switch.prompt = "Stop the compressor" if on else "Start the compressor"
	if on:
		_motor.play()
	else:
		_motor.stop()
	set_process(true)
