class_name InfernoB13Wheel
extends Prop
## The great wheel of B13. It turns by itself, slowly, and a leather tongue clicks from pin to pin.

const MODEL := "res://art/models/inferno_b13/wheel.glb"
const LEVEL := -13
const ROUND := 110.0 ## Seconds to go round once.
const PINS := 48

var _wheel: MeshInstance3D
var _tongue: Node3D
var _pin := 0


func _ready() -> void:
	_wheel = part(InfernoParts.of(MODEL).wheel, Vector3.ZERO)
	_wheel.name = "Wheel"


func _process(delta: float) -> void:
	if not InfernoParts.is_near(self, LEVEL):
		return
	_wheel.rotation.z = fposmod(_wheel.rotation.z - TAU / ROUND * delta, TAU)
	var pin := int(_wheel.rotation.z / TAU * PINS)
	if pin != _pin:
		_pin = pin
		sound("inferno_b13_pin", Vector3(0, 3.9, 0.5), -10.0, randf_range(0.94, 1.05))
