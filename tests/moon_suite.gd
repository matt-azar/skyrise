class_name MoonSuite
extends TestSuite
## Base for the moon base's tests.

const LEVEL := 69


## Loads the floor once and returns the prop with this node name, such as "Airlock".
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


func base() -> MoonBase:
	return get_tree().get_first_node_in_group(MoonBase.GROUP) as MoonBase


## Puts the player on their feet on the floor, by the plan's coordinates.
func stand_on(x: float, z: float) -> void:
	game.player.place(MoonBase.middle + Vector3(x, 0.02, z))
	await physics_frames(3)


## Puts the player on the ground outside, in a suit.
func stand_outside(x: float, z: float) -> void:
	base().set_suited(true)
	var at := MoonBase.middle + Vector3(x, 0, z)
	at.y = MoonGround.height(at) + 0.05
	game.player.place(at)
	await physics_frames(3)
