class_name RestaurantSuite
extends TestSuite
## Base for the restaurant's tests.

const LEVEL := 3


## Loads the floor once and returns the prop with this node name, such as "KitchenRange".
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


func restaurant() -> Personne:
	return get_tree().get_first_node_in_group(Personne.GROUP) as Personne


## What a prop saves, after a trip through a save file.
func saved(prop: Node) -> Dictionary:
	return JSON.parse_string(JSON.stringify(prop.call("capture"))) as Dictionary


## A handle by the first words of its prompt.
func find(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Area3D", true, false):
		if node is Interactable and (node as Interactable).prompt.begins_with(prompt) and (node as Interactable).collision_layer != 0:
			return node as Interactable
	check(false, "nothing to use called " + prompt)
	return null


## Stands on the floor in front of a prop and uses one of its parts, as a player does.
func reach(prop: Node3D, from: Vector3, thing: Interactable, what: String) -> void:
	await stand(prop, from)
	await use(thing, what)


func key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame
