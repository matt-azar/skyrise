extends Prop
## Sand on the boards, against wet boots and spilled drink.


func _ready() -> void:
	var look := MobyInnParts.sand()
	var sheet := MobyInnParts.panel(self, Vector2(3.0, 2.7), Vector3.ZERO, look)
	sheet.rotation.x = -PI / 2.0
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.visibility_range_end = 16.0
