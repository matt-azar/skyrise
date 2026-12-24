extends Prop
## The glass of a wall lamp, which goes dark with the power.


func _ready() -> void:
	var glass := rounded(Vector3(0.16, 0.4, 0.09), 0.02, Vector3(0, 0.3, 0.07), "#ffd79a r0.4 g2.2")
	glass.visibility_range_end = 60.0
	var show_glass := func(on: bool) -> void: glass.material_override = null if on else Blocks.material("#8a7a5c r0.4")
	Basement.of(self).power_changed.connect(show_glass)
	show_glass.call(Basement.of(self).power())
