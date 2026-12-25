class_name P84Dust
## A stream of marble dust that falls to the ground.


static func fall(from: Prop, at: Vector3, seconds: float, size: float) -> void:
	var stream := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var puff := P84Scenery.of(from).paint("puff", {"thick": 0.9})
	quad.material = puff
	stream.mesh = quad
	stream.position = at
	stream.amount = 90
	stream.lifetime = 0.7
	stream.direction = Vector3.DOWN
	stream.spread = 9.0
	stream.gravity = Vector3(0.3, -2.6, -0.2)
	stream.initial_velocity_min = 0.05
	stream.initial_velocity_max = 0.25
	stream.scale_amount_min = size * 0.5
	stream.scale_amount_max = size * 1.8
	from.add_child(stream)
	from.get_tree().create_timer(seconds, false).timeout.connect(func() -> void:
		if is_instance_valid(stream):
			stream.emitting = false)
	from.get_tree().create_timer(seconds + 1.0, false).timeout.connect(func() -> void:
		if is_instance_valid(stream):
			stream.queue_free())
