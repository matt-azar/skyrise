class_name PenthouseKitchenProp
extends Prop
## Base for the kitchen's and dining room's props: words that follow what the
## player carries, and small habits that wait until nobody is looking.

const CLOSE := 5.0
const FAR := 9.0


## Calls `_refresh()` a few times a second while the player is close.
func keep_fresh() -> void:
	var clock := Timer.new()
	clock.wait_time = 0.15
	clock.autostart = true
	clock.timeout.connect(func() -> void:
		if away() < CLOSE:
			_refresh())
	add_child(clock)


func _refresh() -> void:
	pass


## Calls `_left_alone()` once each time the player goes away and `_back_again()`
## when they return.
func mind_visits() -> void:
	var clock := Timer.new()
	clock.wait_time = 0.5
	clock.autostart = true
	clock.set_meta(&"here", false)
	clock.timeout.connect(func() -> void:
		var far := away()
		if clock.get_meta(&"here") and far > FAR:
			clock.set_meta(&"here", false)
			_left_alone()
		elif not clock.get_meta(&"here") and far < CLOSE:
			clock.set_meta(&"here", true)
			_back_again())
	add_child(clock)


func _left_alone() -> void:
	pass


func _back_again() -> void:
	pass


## How far the player is, or a long way if there is none.
func away() -> float:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	return player.global_position.distance_to(global_position) if player != null else 1000.0


## True while a place on this prop is in front of the player's eyes.
func watched(at := Vector3.ZERO) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var way := to_global(at) - camera.global_position
	return way.normalized().dot(-camera.global_basis.z) > 0.5


func pause(seconds: float) -> Signal:
	return get_tree().create_timer(seconds, false).timeout


func show_mesh(mesh: Mesh, at := Vector3.ZERO, parent: Node3D = self) -> MeshInstance3D:
	return PenthouseLarder.show_mesh(mesh, at, parent)
