extends Prop
## A rug with a pattern from art/textures/haunted_parlor/rug_<pattern>.jpg.

@export var pattern := "seance"
@export var size: Array = [3.4, 3.0]


func _ready() -> void:
	var top := part(HauntedParlorArt.picture(Vector2(size[0], size[1]), "rug_%s.jpg" % pattern), Vector3(0, 0.0095, 0))
	top.rotation.x = -PI / 2.0
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
