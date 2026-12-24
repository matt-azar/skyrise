class_name HotelThreshold
extends Prop
## What shows under a door on the gallery: daylight, or mist and pine needles.
## Origin on the floor at the wall's face, with the door behind it.

@export var misty := false


func _ready() -> void:
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/hotel/hotel_threshold.gdshader") as Shader
	look.set_shader_parameter(&"misty", misty)
	var pool := PlaneMesh.new()
	pool.size = Vector2(1.25, 0.8) if misty else Vector2(1.0, 0.42)
	part(pool, Vector3(0, 0.012, pool.size.y / 2.0)).material_override = look
	if misty:
		var dice := RandomNumberGenerator.new()
		dice.seed = 13
		for i: int in 9:
			var needle := box(Vector3(0.0025, 0.0015, dice.randf_range(0.03, 0.055)), Vector3(dice.randf_range(-0.42, 0.42), 0.004, dice.randf_range(0.02, 0.5) * dice.randf()), "#4a5a24 r0.9" if i % 3 else "#7a5a2c r0.9")
			needle.rotation.y = dice.randf() * PI
		return
	box(Vector3(0.93, 0.006, 0.004), Vector3(0, 0.005, -0.06), "#ffd9a0 g5")
