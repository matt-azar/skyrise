class_name LibSuite
extends TestSuite
## Base for the grand library's tests.

const HEIGHTS: Array[float] = [0.0, 4.4] # Of each storey above the lower one.


## Loads the floor once and returns the prop with this node name, such as "HallClock".
func enter(prop: String, storey := 0) -> Node3D:
	if game == null:
		await start_on(28 + storey)
	if game.floors.level < 28 or game.floors.level > 29:
		await game.floors.load_floor(28 + storey)
		game.elevator.place_at(28 + storey)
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
	game.player.place(Vector3(x, Building.elevation(28) + HEIGHTS[storey] + 0.02, z))
	await physics_frames(3)


func library() -> Lanthorn:
	return get_tree().get_first_node_in_group(Lanthorn.GROUP) as Lanthorn


## The first thing on a prop to use whose words start like this.
func prompted(prop: Node, words: String) -> Interactable:
	for thing: Node in prop.find_children("*", "Interactable", true, false):
		if (thing as Interactable).prompt.begins_with(words):
			return thing as Interactable
	check(false, "nothing to use called " + words)
	return null


func key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	await get_tree().process_frame
