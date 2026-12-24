extends Prop
## A cup of coffee somebody has only just put down.

const FULL := 0.042

var left := 3

var _coffee: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	_coffee = cylinder(0.036, 0.002, Vector3(0, FULL, 0), "#2a160c r0.1")
	_handle = handle("Take a sip", Vector3(0.18, 0.1, 0.18), Vector3(0, 0.05, 0), _sip)


func _sip(_player: Player) -> void:
	if left == 3:
		Captions.say(self, "The coffee is still warm.")
	left -= 1
	sound("slurp", Vector3.ZERO, -16.0)
	_coffee.position.y = 0.021 + 0.007 * left
	_coffee.scale = Vector3(0.6 + 0.13 * left, 1, 0.6 + 0.13 * left)
	if left == 0:
		_coffee.hide()
		_handle.enabled = false
