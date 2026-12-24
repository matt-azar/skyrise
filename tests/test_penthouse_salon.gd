extends PenthouseSuite
## The foyer, the salon and the gallery.


## Walks up to something, and lets the first pictures after a floor loads go by.
func _go(prop: Node3D, at: Vector3) -> void:
	await stand(prop, at)
	await get_tree().create_timer(0.15).timeout


func _handle(prop: Node3D, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == prompt:
			return node as Interactable
	check(false, "%s has nothing to \"%s\"" % [prop.name, prompt])
	return null


## What the player carries. Naming the Hands class here would keep it, and all
## it knows, in memory after the last test, which counts as a failure.
func _held() -> Node3D:
	return game.player.camera.get_node(^"Hands").get(&"item") as Node3D


func _use_held() -> void:
	(_held().get(&"on_use") as Callable).call(game.player)


func _type(code: Key, down: bool, letter := "") -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	if not letter.is_empty():
		event.unicode = letter.unicode_at(0)
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame


func test_penthouse_salon_piano_plays_and_closes() -> void:
	var piano := await enter("SalonPiano")
	var heard: Array[String] = []
	piano.connect(&"key_moved", func(midi: int, down: bool) -> void: heard.append("%d %s" % [midi, down]))
	await _go(piano, Vector3(0.95, 0, 1.5))
	await use(piano.get(&"play") as Interactable, "the keys")
	await _type(KEY_Q, true)
	await physics_frames(10)
	check((piano.get(&"_dips") as Dictionary)[60] > 0.9, "the key did not go down")
	await _type(KEY_Q, false)
	await _type(KEY_Z, true)
	await press(&"leave")
	equal(heard, ["60 true", "60 false", "48 true", "48 false"] as Array[String], "notes, with the last let go on leaving")
	await wait_until(func() -> bool: return not piano.is_processing(), 2.0, "the keys to rest")
	var low := piano.call(&"key_place", 21) as Vector3
	var high := piano.call(&"key_place", 108) as Vector3
	check(absf(low.x + high.x) < 0.001 and high.x < 0.62, "the keyboard is off center: %s to %s" % [low, high])
	piano.call(&"move_lid", false)
	await get_tree().create_timer(2.8).timeout
	check(absf((piano.get(&"_lid") as Node3D).rotation.z) < 0.01, "the lid is still up")
	equal(piano.call(&"capture"), false, "the lid's state")
	piano.call(&"restore", true)
	check((piano.get(&"_lid") as Node3D).rotation.z > 0.6, "the lid forgot it was open")


func test_penthouse_salon_house_panel_runs_the_room() -> void:
	var panel := await enter("SalonHousePanel")
	var props := panel.get_parent()
	var chandelier := props.get_node(^"SalonChandelier")
	var shades := props.get_node(^"SalonShades")
	await get_tree().process_frame
	check(absf(float(chandelier.get(&"level")) - 0.55) < 0.01, "the evening should start half lit")
	await _go(panel, Vector3(0, -1.16, 1.0))
	await use(_handle(panel, "Party"), "Party")
	await use(_handle(panel, "Nobody home"), "Nobody home")
	check(bool(shades.call(&"is_moving")), "the shades are still")
	await get_tree().create_timer(2.0).timeout
	check(float(chandelier.get(&"level")) < 0.01, "the chandelier is still lit")
	panel.call(&"restore", panel.call(&"capture"))
	check(not bool(shades.call(&"is_moving")) and (shades.get(&"drops") as Array)[3] == 1.0, "restoring should put the shades down at once")
	await use(_handle(panel, "Raise the shades"), "the lever")
	await use(_handle(panel, "Turn up the chandelier"), "the dimmer")
	equal(panel.get(&"light"), 0.25, "light after one click")


func test_penthouse_salon_fire_and_clock() -> void:
	var fire := await enter("SalonFireplace")
	check(bool(fire.get(&"is_lit")), "the fire should be burning")
	await _go(fire, Vector3(1.22, 0, 1.4))
	await use(_handle(fire, "Turn off the gas"), "the valve")
	check(not bool(fire.get(&"is_lit")), "the fire is still burning")
	fire.call(&"restore", true)
	check(fire.is_processing(), "the fire did not come back")
	var clock := await enter("SalonClock")
	await _go(clock, Vector3(0, 0, 1.0))
	await use(_handle(clock, "Wind the clock"), "the clock")
	await wait_until(func() -> bool: return clock.get(&"is_running"), 3.0, "the clock to run")
	check(float(clock.get(&"minutes")) < 575.0, "the hands did not go back")
	clock.set(&"_swing", 47.9)
	await wait_until(func() -> bool: return not clock.get(&"is_running"), 2.0, "the clock to stop")
	equal(clock.get(&"minutes"), 580.0, "it always stops at 9:40")


func test_penthouse_salon_guestbook_keeps_names() -> void:
	var book := await enter("SalonGuestbook")
	await _go(book, Vector3(0, -0.86, 0.75))
	await use(book.get_node(^"Station") as Interactable, "the guestbook")
	for letter: String in ["M", "a", "e"]:
		await _type(OS.find_keycode_from_string(letter.to_upper()), true, letter)
	await _type(KEY_ENTER, true)
	await press(&"leave")
	equal(book.get(&"signed"), ["Mae"] as Array[String], "names")
	book.call(&"restore", JSON.parse_string(JSON.stringify(book.call(&"capture"))))
	equal(book.get(&"signed"), ["Mae", "Ivy"] as Array[String], "names on the next visit")
	book.call(&"restore", book.call(&"capture"))
	equal((book.get(&"signed") as Array).size(), 2, "she signs once")


func test_penthouse_salon_hat_coat_umbrella_and_drink() -> void:
	var coats := await enter("SalonCoatStand")
	await _go(coats, Vector3(0, 0, 1.2))
	await use(_handle(coats, "Take the hat"), "the hat")
	check(_held() != null and _held().get(&"id") == &"hat", "no hat in hand")
	_use_held()
	equal(_held().get(&"verb"), "Take off", "wearing the hat")
	var horse := await enter("SalonHorse")
	await _go(horse, Vector3(0, 0, 1.3))
	await physics_frames(3)
	await use(_handle(horse, "Put the hat on the horse"), "the horse")
	check(_held() == null, "the hat is still in hand")
	await physics_frames(2)
	await use(_handle(horse, "Take the hat"), "the horse's hat")
	await _go(coats, Vector3(0, 0, 1.2))
	_handle(coats, "Hang up the hat").use(game.player)
	check(_held() == null, "the hat was not hung up")
	_handle(coats, "Take the green coat").use(game.player)
	_use_held()
	equal(_held().get(&"verb"), "Take off", "wearing the coat")
	var umbrellas := await enter("SalonUmbrellaStand")
	await _go(umbrellas, Vector3(0, 0, 1.0))
	await use(_handle(umbrellas, "Take an umbrella"), "an umbrella")
	check(_held() != null and _held().get(&"id") == &"umbrella", "no umbrella")
	_use_held()
	equal(_held().get(&"verb"), "Close", "an open umbrella")
	var trolley := await enter("SalonTrolley")
	_handle(trolley, "Pour a drink").use(game.player)
	_use_held()
	equal(_held().get(&"title"), "Empty glass", "after drinking")


func test_penthouse_salon_gallery() -> void:
	var glass := await enter("SalonOperaGlass")
	await _go(glass, Vector3(0, 0, 0.9))
	var place := glass.get_node(^"Station") as PropStation
	await use(place, "the opera glasses")
	var before := place.view.global_basis.z
	await press(&"fire")
	equal(place.field_of_view, 13.0, "zoom")
	Input.action_press(&"left")
	await physics_frames(20)
	Input.action_release(&"left")
	check(before.angle_to(place.view.global_basis.z) > 0.02, "the glasses did not turn")
	await press(&"leave")
	check(glass.find_children("*", "CanvasLayer", true, false).all(func(node: Node) -> bool: return node.is_queued_for_deletion()), "the rims are still up")
	var picture := await enter("SalonPictureMoon")
	await _go(picture, Vector3(0, -1.75, 1.4))
	await use(_handle(picture, "Straighten the picture"), "the crooked picture")
	check(bool(picture.get(&"is_straight")), "still crooked")


func test_penthouse_salon_piano_plays_a_roll_by_itself() -> void:
	var piano := await enter("SalonPiano")
	piano.call(&"play_roll", "prelude_in_c")
	await wait_until(func() -> bool: return not (piano.get(&"down") as Dictionary).values().filter(func(held: bool) -> bool: return held).is_empty(),
			5.0, "the first note")
	piano.call(&"stop_roll")
	await wait_until(func() -> bool: return not piano.is_processing(), 2.0, "the keys to rest")
