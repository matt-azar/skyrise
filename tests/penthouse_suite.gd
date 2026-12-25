class_name PenthouseSuite
extends TestSuite
## Base for the penthouse's tests: goes straight to the storey holding a prop.

static var _latest: int ## The suite that closed the finale last. One before it may still be leaving.


## Loads the penthouse and returns the prop with this node name, such as "GrandPiano".
func enter(prop: String) -> Node3D:
	Building.with_finale = false
	_latest = get_instance_id()
	if game == null:
		await start_on(int(Building.storeys("penthouse")[0].level))
	for stop: Dictionary in Building.stops():
		if not String(stop.floor).begins_with("penthouse"):
			continue
		if game.floors.level != int(stop.level):
			await game.floors.load_floor(int(stop.level))
			game.elevator.place_at(int(stop.level))
		var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + prop) as Node3D
		if found != null:
			return found
	check(false, "no prop called " + prop)
	return null


## Puts the player on their feet at a place given from a prop's origin.
func stand(prop: Node3D, at: Vector3) -> void:
	game.player.place(prop.to_global(at) + Vector3.UP * 0.02)
	await physics_frames(3)


## Its levels belong to the finale again after each test.
func _exit_tree() -> void:
	if _latest == get_instance_id():
		Building.with_finale = true
