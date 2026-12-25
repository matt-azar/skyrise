class_name LabSuite
extends TestSuite
## Base for the secret lab's tests.

const LEVEL := 51


## Loads the floor once and returns the prop with this node name, such as "SignalsReceiver".
func enter(prop: String) -> Node3D:
	if game == null:
		await start_on(LEVEL)
	if game.floors.level != LEVEL:
		await game.floors.load_floor(LEVEL)
		game.elevator.place_at(LEVEL)
		await physics_frames(3)
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + prop) as Node3D
	check(found != null, "no prop called " + prop)
	return found


## Puts the player on their feet at a place given from a prop's origin.
func stand(prop: Node3D, at: Vector3) -> void:
	game.player.place(prop.to_global(at) + Vector3.UP * 0.02)
	await physics_frames(3)


## Puts the player on the floor, by the plan's coordinates.
func stand_on(x: float, z: float, height := 0.0) -> void:
	game.player.place(Vector3(x, Building.elevation(LEVEL) + height + 0.02, z))
	await physics_frames(3)


func lab() -> SecretLab:
	return get_tree().get_first_node_in_group(SecretLab.GROUP) as SecretLab
