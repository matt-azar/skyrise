extends GymRingProp
## A small tabletop fountain: water over three white stones in a blue dish.

var running := true

var _sheets: Array[MeshInstance3D] = []
var _sound: AudioStreamPlayer3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var water := ShaderMaterial.new()
	water.shader = load("res://game/props/gym/ring_water.gdshader") as Shader
	for each: Array in [[0.076, 0.045, 0.054], [0.058, 0.098, 0.045], [0.04, 0.145, 0.036]]:
		_sheets.append(part(Shapes.sphere(Vector3(each[0] * 2.0, each[2] * 1.12, each[0] * 2.0) * 1.03, water, 20), Vector3(0, each[1] + 0.008, 0)))
	_sound = loop("loop_gym_ring_fountain", Vector3(0, 0.1, 0), -12.0, 7.0)
	_handle = handle("", Vector3(0.36, 0.22, 0.36), Vector3(0, 0.1, 0), func(_by: Player) -> void:
		running = not running
		sound("click", Vector3.ZERO, -14.0, 1.1)
		_show())
	_show()


func capture() -> Variant:
	return running


func restore(state: Variant) -> void:
	running = state
	_show()


func _show() -> void:
	for sheet: MeshInstance3D in _sheets:
		sheet.visible = running
	if running:
		_sound.play()
	else:
		_sound.stop()
	_handle.prompt = "Turn off the fountain" if running else "Turn on the fountain"
