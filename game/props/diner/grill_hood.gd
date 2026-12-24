extends Prop
## The switch for the fan in the hood, and its noise.

@export var at := Vector3(0.5, 1.99, 0.27)

var running := false

var _knob: Node3D
var _use: Interactable
var _fan: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	_knob = pivot(at)
	box(Vector3(0.05, 0.07, 0.008), Vector3(0, 0, 0.0), "#17191d r0.4", _knob)
	var lever := pivot(Vector3(0, 0, 0.004), _knob)
	box(Vector3(0.014, 0.034, 0.018), Vector3(0, 0.008, 0.006), "#c4202b r0.3", lever)
	_fan = loop("loop_diner_grill_hood", Vector3(0, 2.2, 0), -21.0, 12.0)
	_use = handle("", Vector3(0.14, 0.14, 0.1), at, func(_player: Player) -> void:
		running = not running
		sound("diner_grill_switch", at, -10.0)
		_show())
	_show()


func _show() -> void:
	(_knob.get_child(1) as Node3D).rotation.x = 0.5 if running else -0.5
	_use.prompt = "Turn the hood fan %s" % ("off" if running else "on")
	if not is_inside_tree() or running == _fan.playing:
		return
	if running:
		_fan.play()
	else:
		_fan.stop()


func capture() -> Variant:
	return running


func restore(state: Variant) -> void:
	running = bool(state)
	_show()
