extends Prop
## Water on its way along the gutter to the drain.

var _drip: AudioStreamPlayer3D


func _ready() -> void:
	var water := LullAlleyPuddle.water(self)
	water.set_shader_parameter(&"flows", 1.0)
	var plane := PlaneMesh.new()
	plane.size = Vector2(8.35, 0.33)
	plane.material = water
	part(plane, Vector3(0, 0.0165, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drip = loop("loop_jazz_alley_drip", Vector3(4.35, -0.1, 0), -9.0, 9.0)
	_drip.autoplay = true
	handle("Look down the drain", Vector3(0.5, 0.1, 0.4), Vector3(4.35, 0.03, 0), func(_by: Player) -> void:
		Captions.say(self, ["Water, going down forty-four floors. You can hear most of them.", "A dime. It has been there since the sidewalk was real.", "Something down there is humming. No, that is the sign."][randi() % 3]))
