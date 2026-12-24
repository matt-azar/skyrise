extends Prop
## The glass of a wall lamp, which goes dark with the power.

var _glass: MeshInstance3D


func _ready() -> void:
	_glass = rounded(Vector3(0.16, 0.4, 0.09), 0.02, Vector3(0, 0.3, 0.07), "#ffd79a r0.4 g2.2")
	_glass.visibility_range_end = 60.0
	Basement.of(self).power_changed.connect(_show)
	_show(Basement.of(self).power())


func _show(on: bool) -> void:
	_glass.material_override = null if on else Blocks.material("#8a7a5c r0.4")
