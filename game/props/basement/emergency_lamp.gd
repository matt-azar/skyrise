extends Prop
## A battery lamp on the wall, facing +Z. It comes on when the basement's power
## goes off.

@export var energy := 1.6
@export var reach := 11.0

var _heads: Array[MeshInstance3D] = []
var _light: OmniLight3D


func _ready() -> void:
	rounded(Vector3(0.34, 0.2, 0.09), 0.012, Vector3(0, 0, 0.045), "#b9b7a6 r0.5")
	box(Vector3(0.012, 0.012, 0.004), Vector3(0.12, -0.06, 0.091), "#4dff7a r0.4 g2")
	for side: float in [-1.0, 1.0]:
		var head := cylinder(0.055, 0.05, Vector3(side * 0.1, 0.14, 0.07), "#b9b7a6 r0.5")
		head.rotation = Vector3(PI / 2.0 + 0.35, side * 0.5, 0)
		var lens := cylinder(0.047, 0.006, Vector3(side * 0.1 + side * 0.012, 0.13, 0.1), "#d8d2c0 r0.2")
		lens.rotation = head.rotation
		_heads.append(lens)
	_light = lamp(Vector3(0, 0.05, 0.4), Color("ffd9a0"), energy, reach)
	var basement := Basement.of(self)
	basement.power_changed.connect(_show)
	_show(basement.power())


func _show(power: bool) -> void:
	_light.visible = not power
	for lens: MeshInstance3D in _heads:
		lens.material_override = null if power else Blocks.material("#fff0d0 r0.3 g4")
