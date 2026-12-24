extends Prop
## Caps the citizens left behind. Thrown up over the square, as they threw them for Caesar.

const MOST := 12
const COLORS: Array[String] = ["#8c8068 r1", "#6d5a44 r1", "#a39471 r1", "#75323a r1", "#5a6250 r1"]

var thrown := 0

var _caps: Array[RigidBody3D] = []


func _ready() -> void:
	handle("Throw up a cap", Vector3(0.5, 0.35, 0.5), Vector3(0, 0.3, 0), _throw)


func _throw(player: Player) -> void:
	if _caps.size() >= MOST:
		(_caps.pop_front() as RigidBody3D).queue_free()
	var cap := RigidBody3D.new()
	cap.collision_layer = 0
	cap.collision_mask = 1
	cap.mass = 0.1
	cap.linear_damp = 0.35
	cap.angular_damp = 1.2
	Blocks.add_shape(cap, "Shape", Vector3(0.2, 0.09, 0.2), Vector3(0, 0.045, 0))
	part(Shapes.lathe(PackedVector2Array([Vector2(0.09, 0.012), Vector2(0.1, 0), Vector2(0.105, 0.015), Vector2(0.09, 0.05), Vector2(0.055, 0.1), Vector2(0, 0.125)]), Blocks.material(COLORS[thrown % COLORS.size()]), 14), Vector3.ZERO, cap)
	add_child(cap)
	cap.top_level = true
	var out := (global_basis * Vector3(0, 0, 1)).rotated(Vector3.UP, randf_range(-0.5, 0.5))
	cap.global_position = to_global(Vector3(0, 1.5, 0.55)) # Clear of the rail.
	cap.linear_velocity = out * randf_range(1.8, 3.2) + Vector3.UP * randf_range(4.2, 5.4)
	cap.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
	_caps.append(cap)
	thrown += 1
	sound("pier_throwing_whoosh", Vector3(0, 1.5, 0), -14.0, 1.2)
	if is_instance_valid(player):
		await get_tree().create_timer(0.7, false).timeout
		sound("rome_forum_cheer", Vector3(0, -3.0, 4.0), -4.0, randf_range(0.94, 1.06))
		if thrown == 3:
			Captions.say(self, "“… and threw up their sweaty night-caps …”")
