class_name HotelThreshold
extends Prop
## What shows under a door on the gallery: daylight, or mist and pine needles.
## Origin on the floor at the wall's face, with the door behind it.

@export var misty := false

var _look: ShaderMaterial
var _wait := 5.0


func _ready() -> void:
	_look = ShaderMaterial.new()
	_look.shader = load("res://game/props/hotel/hotel_threshold.gdshader") as Shader
	_look.set_shader_parameter(&"misty", misty)
	var pool := PlaneMesh.new()
	pool.size = Vector2(1.25, 0.8) if misty else Vector2(1.0, 0.42)
	part(pool, Vector3(0, 0.012, pool.size.y / 2.0)).material_override = _look
	set_process(not misty)
	if misty:
		var dice := RandomNumberGenerator.new()
		dice.seed = 13
		for i: int in 9:
			var needle := box(Vector3(0.0025, 0.0015, dice.randf_range(0.03, 0.055)), Vector3(dice.randf_range(-0.42, 0.42), 0.004, dice.randf_range(0.02, 0.5) * dice.randf()), "#4a5a24 r0.9" if i % 3 else "#7a5a2c r0.9")
			needle.rotation.y = dice.randf() * PI
		return
	box(Vector3(0.93, 0.006, 0.004), Vector3(0, 0.005, -0.06), "#ffd9a0 g5")


## Now and then the light under the door dims, as if something went by.
func _process(delta: float) -> void:
	_wait -= delta
	if _wait < 0.0:
		_wait = randf_range(20.0, 50.0)
		var camera := get_viewport().get_camera_3d()
		if camera != null and camera.global_position.distance_to(global_position) < 14.0:
			var pass_by := create_tween()
			pass_by.tween_method(func(share: float) -> void: _look.set_shader_parameter(&"strength", share), 1.0, 0.35, 0.7).set_trans(Tween.TRANS_SINE)
			pass_by.tween_method(func(share: float) -> void: _look.set_shader_parameter(&"strength", share), 0.35, 1.0, 0.9).set_trans(Tween.TRANS_SINE)
