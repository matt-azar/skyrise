class_name HotelBehindBack
## Lets things change only while nobody is looking.


## Asks every few seconds, and calls `action` when nobody could see `at`, a
## point from the prop's origin. Ends with the prop.
static func whenever(prop: Node3D, seconds: float, at: Vector3, action: Callable) -> Timer:
	var timer := Timer.new()
	timer.name = "BehindBack"
	timer.wait_time = seconds
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		if is_unseen(prop, at):
			action.call())
	prop.add_child(timer)
	return timer


static func is_unseen(prop: Node3D, at: Vector3) -> bool:
	var hotel := Hotel.of(prop)
	return hotel != null and not hotel.is_watched(prop.to_global(at))


static func distance(prop: Node3D) -> float:
	var player := prop.get_tree().get_first_node_in_group(&"player") as Node3D
	return player.global_position.distance_to(prop.global_position) if player != null else INF
