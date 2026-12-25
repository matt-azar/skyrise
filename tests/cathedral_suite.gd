class_name CathedralSuite
extends TestSuite
## Base for the cathedral's tests.


## Loads the floor once and returns the prop with this node name, such as "OrganConsole".
func enter(prop: String, level := 76) -> Node3D:
	if game == null:
		await start_on(level)
	if game.floors.level < 75 or game.floors.level > 79:
		await game.floors.load_floor(level)
		game.elevator.place_at(level)
		await physics_frames(3)
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + prop) as Node3D
	check(found != null, "no prop called " + prop)
	return found


## Puts the player on their feet at a place given from a prop's origin.
func stand(prop: Node3D, at: Vector3) -> void:
	game.player.place(prop.to_global(at) + Vector3.UP * 0.02)
	await physics_frames(3)


func cathedral() -> Cathedral:
	return get_tree().get_first_node_in_group(Cathedral.GROUP) as Cathedral
