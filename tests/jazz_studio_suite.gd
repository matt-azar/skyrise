class_name JazzStudioSuite
extends TestSuite
## Base for the tests of the jazz club's recording booth and arranger's room.


## Loads the floor once and returns the prop with this node name, such as "BoothLathe".
func enter(prop: String) -> Node3D:
	if game == null:
		await start_game()
	if game.floors.level != 44:
		await game.floors.load_floor(44)
		game.elevator.place_at(44)
		await physics_frames(3)
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + prop) as Node3D
	check(found != null, "no prop called " + prop)
	return found


## Puts the player on their feet at a place given from a prop's origin, on the floor.
func stand(prop: Node3D, at: Vector3) -> void:
	await wait_until(func() -> bool: return game.player.station == null and float(game.player.get(&"_station_blend")) == 0.0, 2.0, "the camera to come back")
	var to := prop.to_global(at)
	to.y = game.floors.floor_root.global_position.y + 0.02
	game.player.place(to)
	await physics_frames(3)


func held() -> Held:
	return Hands.of(game.player).item


func handle_of(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).enabled and (node as Interactable).prompt.begins_with(prompt):
			return node as Interactable
	check(false, "%s has nothing to %s" % [prop.name, prompt])
	return null


## Uses a prop's station by looking at it, standing at `at` from the prop.
func start(prop: Node3D, at: Vector3, station := ^"Station") -> ActivityStation:
	await stand(prop, at)
	var found := prop.get_node(station) as ActivityStation
	await use(found, String(prop.name))
	equal(game.player.station, found, "the station in use at " + prop.name)
	if found is PropStation:
		await wait_until(func() -> bool: return found.get(&"_armed"), 1.0, "the station to be ready")
	return found


func leave() -> void:
	await press(&"leave")
	equal(game.player.station, null, "station after leaving")


## Types with the keyboard.
func write(text: String, enter_too := true) -> void:
	for i: int in text.length():
		await _key(KEY_NONE, text.unicode_at(i))
	if enter_too:
		await _key(KEY_ENTER, 0)


func _key(code: Key, letter: int) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.unicode = letter
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


## Clicks a point of a screen as the player would, through the camera.
func click(screen: ScreenStation, at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	await wait_until(func() -> bool: return float(game.player.get(&"_station_blend")) >= 1.0, 2.0, "the camera to arrive")
	var local := Vector3((at.x / screen.pixels.x - 0.5) * screen.screen_size.x, (0.5 - at.y / screen.pixels.y) * screen.screen_size.y, 0)
	var place := game.player.camera.unproject_position(screen.to_global(local))
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.position = place
		event.global_position = place
		event.pressed = down
		get_viewport().push_input(event, true)
	await get_tree().process_frame


## A save as it comes back from disk.
func saved(prop: Node) -> Variant:
	return JSON.parse_string(JSON.stringify(prop.call(&"capture")))


func club() -> Lull:
	return get_tree().get_first_node_in_group(Lull.GROUP) as Lull


func band() -> LullBand:
	return LullBand.of(self)


func near(found: float, wanted: float, by: float, message: String) -> void:
	check(absf(found - wanted) <= by, "%s is %.2f, not %.2f" % [message, found, wanted])
