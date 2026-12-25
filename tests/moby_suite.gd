class_name MobySuite
extends TestSuite
## Base for the Moby Dick floor's tests.

const HEIGHTS: Array[float] = [0.0, 6.0, 10.4, 14.6] # Of each storey above the lowest.


## Loads the floor once and returns the prop with this node name, such as "ChapelPulpit".
func enter(prop: String, storey := 0) -> Node3D:
	if game == null:
		await start_on(53 + storey)
	if game.floors.level < 53 or game.floors.level > 56:
		await game.floors.load_floor(53 + storey)
		game.elevator.place_at(53 + storey)
		await physics_frames(3)
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + prop) as Node3D
	check(found != null, "no prop called " + prop)
	return found


## Puts the player on their feet at a place given from a prop's origin.
func stand(prop: Node3D, at: Vector3) -> void:
	game.player.place(prop.to_global(at) + Vector3.UP * 0.02)
	await physics_frames(3)


## Puts the player on a storey's floor, by the plan's coordinates.
func stand_on(storey: int, x: float, z: float) -> void:
	game.player.place(Vector3(x, Building.elevation(53) + HEIGHTS[storey] + 0.02, z))
	await physics_frames(3)


func ship() -> Pequod:
	return get_tree().get_first_node_in_group(Pequod.GROUP) as Pequod
