class_name CasinoSuite
extends TestSuite
## Base for the Desert Comet's tests.


## Loads the casino once and returns the prop with this node name, such as "PitCraps".
func enter(prop: String) -> Node3D:
	if game == null:
		await start_on(61)
	if game.floors.level < 61 or game.floors.level > 64:
		await game.floors.load_floor(61)
		game.elevator.place_at(61)
		await physics_frames(3)
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + prop) as Node3D
	check(found != null, "no prop called " + prop)
	return found


## Puts the player on their feet at a place given from a prop's origin.
func stand(prop: Node3D, at: Vector3) -> void:
	game.player.place(prop.to_global(at) + Vector3.UP * 0.02)
	await physics_frames(3)


func casino() -> Casino:
	return get_tree().get_first_node_in_group(Casino.GROUP) as Casino
