extends Prop
## The wet floor sign can be picked up and stood somewhere else, for good.

var _handle: Interactable
var _shape: CollisionShape3D


func _ready() -> void:
	remember()
	_shape = find_children("*", "CollisionShape3D", false, false)[0] as CollisionShape3D
	_handle = handle("Move the sign", Vector3(0.36, 0.66, 0.42), Vector3(0, 0.32, 0), _take)


func capture() -> Variant:
	return [position.x, position.z, rotation.y]


func restore(state: Variant) -> void:
	var saved := state as Array
	if saved.size() == 3:
		position = Vector3(saved[0], position.y, saved[1])
		rotation.y = saved[2]


func _take(player: Player) -> void:
	_stand(false)
	var held := Held.new(&"wet_floor_sign", "Wet floor sign", Vector3(0.3, 0.63, 0.36))
	held.add_child((load("res://art/models/WetFloorSign_01/WetFloorSign_01.gltf") as PackedScene).instantiate())
	held.verb = "Stand it here"
	held.mass = 1.0
	held.pose = Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.34, -0.85, -0.75))
	held.on_use = _put
	sound("click", Vector3(0, 0.6, 0), -10.0, 0.7)
	Hands.of(player).take(held)


func _put(by: Player) -> void:
	var turned := Basis(Vector3.UP, by.yaw)
	var chest := by.global_position + Vector3.UP * 0.4
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _shape.shape
	query.collision_mask = 1
	query.exclude = [get_rid(), by.get_rid()]
	var space := get_world_3d().direct_space_state
	for reach: float in [1.1, 0.8, 0.6]:
		var at := by.global_position + turned * Vector3.FORWARD * reach
		query.transform = Transform3D(turned, at + Vector3.UP * 0.36)
		var way := PhysicsRayQueryParameters3D.create(chest, at + Vector3.UP * 0.4, 1, [by.get_rid()])
		if space.intersect_shape(query, 1).is_empty() and space.intersect_ray(way).is_empty():
			global_position = Vector3(at.x, global_position.y, at.z)
			global_rotation.y = by.yaw
			Hands.of(by).discard()
			_stand(true)
			sound("door_close", Vector3.ZERO, -14.0, 1.8)
			return
	Captions.say(by, "No room here.")


func _stand(now: bool) -> void:
	visible = now
	_handle.enabled = now
	_shape.set_deferred(&"disabled", not now)
