class_name SuburbBath
extends Prop
## A bathtub that fills and drains. The taps are at -x.

const LOW := 0.12
const FULL := 0.34

var running := false
var level := 0.0
var plugged := true

var _water: MeshInstance3D
var _stream: MeshInstance3D
var _sound: AudioStreamPlayer3D
var _tap: Interactable
var _plug: Interactable


func _ready() -> void:
	remember()
	part(SuburbKit.mesh("bathroom/bathroom", "bath"), Vector3.ZERO)
	Blocks.add_shape(self, "Shape", Vector3(1.5, 0.5, 0.7), Vector3(0, 0.25, 0))
	_water = rounded(Vector3(1.24, 0.004, 0.48), 0.0019, Vector3(0, LOW, 0), "#a9cfcb r0.03 a0.55")
	_stream = cylinder(0.011, 0.46, Vector3(-0.58, 0.34, 0), "#d8ecf4 r0.05 a0.5")
	_sound = loop("loop_water_tap", Vector3(-0.58, 0.3, 0), -8.0, 12.0)
	_tap = handle("", Vector3(0.24, 0.2, 0.36), Vector3(-0.66, 0.64, 0), func(_player: Player) -> void:
		running = not running
		_show())
	_tap.name = "Taps"
	_plug = handle("", Vector3(0.18, 0.24, 0.16), Vector3(-0.56, 0.44, 0.2), func(_player: Player) -> void:
		plugged = not plugged
		sound("click" if plugged else "glug", Vector3(-0.5, 0.2, 0.1), -8.0)
		_show())
	_plug.name = "Plug"
	_show()


func capture() -> Variant:
	return [running, level, plugged]


func restore(state: Variant) -> void:
	running = bool(state[0])
	level = float(state[1])
	plugged = bool(state[2])
	_show()


func _show() -> void:
	_tap.prompt = "Turn off the water" if running else "Run a bath"
	_plug.prompt = "Pull the plug" if plugged else "Put in the plug"
	_stream.visible = running
	if _sound.playing != running:
		_sound.playing = running
	_water.visible = level > 0.01
	_water.position.y = lerpf(LOW, FULL, level)
	set_process(running or (not plugged and level > 0.0))


## It never overflows. The taps close themselves when the tub is full.
func _process(delta: float) -> void:
	level = clampf(level + delta * ((0.045 if running else 0.0) - (0.0 if plugged else 0.09)), 0.0, 1.0)
	if level >= 1.0:
		running = false
	_show()
