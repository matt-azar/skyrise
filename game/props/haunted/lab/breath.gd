class_name HauntedColdAir
extends Prop
## Makes breath show in the cold room. Sometimes there is more than yours.
## `room` is its half width and half depth.

@export var room := Vector2(4.0, 3.15)

var _wait := 2.0
var _count := 0


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = randf_range(3.4, 4.2)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var at := to_local(player.global_position)
	if absf(at.x) > room.x or absf(at.z) > room.y or at.y < -0.5 or at.y > 2.0 or player.station != null:
		return
	var eye := player.camera.global_transform
	_breathe(to_local(eye * Vector3(0, -0.13, -0.3)), global_basis.inverse() * -eye.basis.z, 0.1)
	_count += 1
	var house := HauntedHouse.of(self)
	if _count % 5 == 4 and house != null and not house.is_at_peace(): # Beside you, at your height.
		var side := 1.0 if randf() < 0.5 else -1.0
		get_tree().create_timer(1.4).timeout.connect(func() -> void:
			if is_instance_valid(player):
				var now := player.camera.global_transform
				_breathe(to_local(now * Vector3(side * 0.55, -0.1, -0.75)), global_basis.inverse() * -now.basis.z, 0.13)
				sound("haunted_lab_breath", to_local(now * Vector3(side * 0.5, 0, 0)), -20.0))


func _breathe(at: Vector3, way: Vector3, amount: float) -> void:
	var cloud := HauntedLab.puff(self, at, Color(0.9, 0.95, 1.0, amount), 14, 0.17, 0.34, -0.05, 1.9, 0.015)
	cloud.direction = way + Vector3(0, 0.15, 0)
	cloud.spread = 14.0
	cloud.explosiveness = 0.5
	cloud.damping_min = 0.25
	cloud.damping_max = 0.3
