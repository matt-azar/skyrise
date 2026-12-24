extends TestSuite
## The gallery at the Lull, its telephone booths and its washrooms.


func _enter(id: String) -> Node3D:
	if game == null:
		await start_game()
		await game.floors.load_floor(44)
		game.elevator.place_at(44)
		await physics_frames(3)
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/Gallery" + id) as Node3D
	check(found != null, "no prop called Gallery" + id)
	return found


## Puts the player somewhere before a prop, measured from it.
func _stand(prop: Node3D, at: Vector3) -> void:
	await wait_until(func() -> bool: return game.player.station == null and float(game.player.get(&"_station_blend")) == 0.0, 2.0, "the camera to come back")
	var to := prop.to_global(at)
	game.player.place(Vector3(to.x, prop.global_position.y - prop.position.y + 0.02, to.z))
	await physics_frames(3)


func _handle(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(prompt):
			return node as Interactable
	check(false, "%s has nothing to %s" % [prop.name, prompt])
	return null


func _start(prop: Node3D, at: Vector3) -> PropStation:
	await _stand(prop, at)
	var station := prop.get_node(^"Station") as PropStation
	await use(station, String(prop.name))
	await wait_until(func() -> bool: return bool(station.get(&"_armed")), 1.0, "the station to be ready")
	return station


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


func _dial(phone: LullGalleryPhone, number: String) -> void:
	for letter: String in number:
		var before := phone.dialed.length()
		await _key(OS.find_keycode_from_string(letter))
		check(phone.dialed.length() > before or phone.dialed.is_empty(), "%s was not dialed" % letter)
		await wait_until(func() -> bool: return not (phone.get(&"_tween") as Tween).is_running(), 4.0, "the dial to come back")


func test_jazz_gallery_pictures() -> void:
	var crooked := await _enter("Street2") as LullGalleryPicture
	check(not crooked.straight, "the crooked picture is straight already")
	await _stand(crooked, Vector3(0, 0, 1.0))
	await use(crooked.get_node(^"Station") as Interactable, "the crooked picture")
	check(crooked.straight, "it is still crooked")
	game.player.station.leave()
	crooked.restore({"straight": false})
	check(not crooked.straight, "restore did not hang it crooked")
	crooked.restore({"straight": true})
	var changing := await _enter("Rhythm1") as LullGalleryPicture
	var station := changing.get_node(^"Station") as PropStation
	await _stand(changing, Vector3(0, 0, 0.9))
	await use(station, "a photograph")
	station.leave()
	await _stand(await _enter("Stand0"), Vector3(0, 0, 0.8)) # Behind the middle wall.
	changing.set(&"_away", LullGalleryPicture.AWAY)
	await wait_until(func() -> bool: return changing.changed, 3.0, "the photograph to become another")
	equal(changing.shown(), "greer", "the picture there")
	equal((changing.capture() as Dictionary).changed, true, "saved")
	for id: String in ["Empty", "PosterDance", "Music1", "LadiesMusic", "GentsMusic", "PosterNorth"]:
		var picture := await _enter(id) as LullGalleryPicture
		await _stand(picture, Vector3(0, 0, 0.95))
		await use(picture.get_node(^"Station") as Interactable, id)
		check(not (picture.get_node(^"Station") as PropStation).hint.is_empty(), id + " has no caption")
		game.player.station.leave()


func test_jazz_gallery_viewers_and_book() -> void:
	var scope := await _enter("Stereoscope") as LullGalleryStereoscope
	var station := await _start(scope, Vector3(0.1, 0, 0.75))
	check(scope.get(&"_layer") != null, "nothing to see in the stereoscope")
	await press(&"right")
	await wait_until(func() -> bool: return scope.card == 1, 2.0, "the next card")
	station.leave()
	check(scope.get(&"_layer") == null, "the card is still there after leaving")
	var prints := await _enter("Contacts") as LullGalleryContacts
	station = await _start(prints, Vector3(0, 0, 0.75))
	var first := prints.frame()
	Input.action_press(&"right")
	await wait_until(func() -> bool: return prints.frame() == first + 1, 3.0, "the loupe to slide")
	Input.action_release(&"right")
	station.leave()
	var book := await _enter("GuestBook")
	station = await _start(book, Vector3(0, 0, 0.75))
	await press(&"fire")
	equal(book.get(&"signed"), 1, "names signed")
	station.leave()
	book.call(&"restore", 2)
	equal(book.call(&"capture"), 2, "names after a load")
	var box := await _enter("Donation")
	await _stand(box, Vector3(0, 0, 0.8))
	await use(_handle(box, "Give"), "the donation box")
	equal(box.get(&"given"), 1, "nickels given")


func test_jazz_gallery_telephone() -> void:
	var booth := await _enter("BoothOne") as LullGalleryBooth
	await _stand(booth, Vector3(-0.05, 0, 0.05))
	check(not booth.is_lit(), "the light is on with the door open")
	await use((booth.get(&"_handles") as Array)[1] as Interactable, "the folding door")
	await wait_until(booth.is_lit, 2.0, "the light")
	var phone := booth.phone
	await use(phone.get_node(^"Station") as Interactable, "the telephone")
	await wait_until(func() -> bool: return bool(phone.get_node(^"Station").get(&"_armed")), 1.0, "the station to be ready")
	await press(&"fire")
	check(phone.paid, "the nickel was not taken")
	await _dial(phone, "TIME")
	equal(phone.reached, "8463", "the number reached")
	await wait_until(func() -> bool: return (phone.get(&"_voice") as Voice).line == "jazz_gallery/time_1", 6.0, "the time")
	await _key(KEY_Q)
	check(not phone.is_lifted, "Q did not hang up")
	await _stand(booth, Vector3(-0.05, 0, 0.05))
	await use(_handle(phone, "Check"), "the coin return")
	check(Hands.has(game.player, "nickel"), "no nickel came back")
	Hands.of(game.player).discard()
	await use(_handle(booth, "Open the door"), "the folding door")
	check(booth.is_open, "the booth will not open")
	var kept: Variant = phone.capture()
	phone.restore({})
	phone.restore(kept)
	equal(phone.visits.get("8463"), 1, "calls remembered")


func test_jazz_gallery_every_number() -> void:
	var booth := await _enter("BoothOne") as LullGalleryBooth
	var phone := booth.phone
	for number: String in LullGalleryPhone.NUMBERS:
		await _stand(booth, Vector3(-0.05, 0, 0.05))
		await use(phone.get_node(^"Station") as Interactable, "the telephone")
		phone.pay()
		await _dial(phone, number)
		equal(phone.reached, number, "the number reached")
		await wait_until(func() -> bool: return (phone.get(&"_voice") as Voice).is_speaking() or (phone.get(&"_hum") as AudioStreamPlayer3D).playing, 6.0, "somebody at " + number)
		(phone.get_node(^"Station") as PropStation).leave()


func test_jazz_gallery_way_to_the_cellar() -> void:
	var booth := await _enter("BoothTwo") as LullGalleryBooth
	var phone := booth.phone
	check(not booth.way.is_open, "the way is open already")
	await _stand(booth, Vector3(-0.05, 0, 0.05))
	await use(phone.get_node(^"Station") as Interactable, "the telephone")
	phone.pay()
	await _dial(phone, "GINS")
	(phone.get_node(^"Station") as PropStation).leave()
	await wait_until(func() -> bool: return booth.way.is_open, 3.0, "the back to open")
	await physics_frames(60)
	# Walk through into the cellar.
	await _stand(booth, Vector3(0, 0, 0.1))
	await look_at_point(booth.to_global(Vector3(0, 1.6, -4.0)))
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return booth.to_local(game.player.global_position).z < -1.4, 4.0, "a walk into the cellar")
	Input.action_release(&"forward")
	booth.way.close(true)
	await physics_frames(5)
	# The plain handle on the cellar side, and back.
	await _stand(booth, Vector3(0, 0, -1.7))
	await use(_handle(booth.way, "Open door"), "the door in the cellar")
	check(booth.way.is_open, "it does not open from the cellar")
	await physics_frames(60)
	await _stand(booth, Vector3(0, 0, -1.4))
	await look_at_point(booth.to_global(Vector3(0, 1.6, 4.0)))
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return booth.to_local(game.player.global_position).z > 0.9, 4.0, "a walk back to the gallery")
	Input.action_release(&"forward")
	booth.way.close(true)
	await _stand(booth, Vector3(0, 0, 0.15))
	await use(_handle(booth.way, "Lift the catch"), "the catch")
	check(booth.way.is_open, "the catch does nothing")


func test_jazz_gallery_washrooms() -> void:
	var stall := await _enter("LadiesStall1") as LullGalleryStall
	await _stand(stall, Vector3(0.12, 0, 0.3))
	await use(_handle(stall, "Pull the chain"), "the chain")
	equal(stall.flushes, 1, "flushes")
	await use(_handle(stall, "Close the lid"), "the lid")
	check(not stall.lid_up, "the lid is up")
	await use(_handle(stall, "Close the stall"), "the stall door")
	check(not stall.is_open(), "the door is open")
	stall.restore([true, true])
	check(stall.is_open() and stall.lid_up, "the stall came back wrong")
	var sink := await _enter("LadiesSink2") as LullGallerySink
	await _stand(sink, Vector3(0, 0, 0.75))
	await use(_handle(sink, "Turn on the hot"), "the hot tap")
	check(sink.is_running(), "no water")
	await use(_handle(sink, "Wash"), "the basin")
	equal(sink.washed, 1, "hands washed")
	await use(_handle(sink, "Turn off the hot"), "the hot tap")
	check(not sink.is_running(), "it still runs")
	var tray := await _enter("LadiesTray") as LullGalleryTray
	await _stand(tray, Vector3(0, 0, 0.62))
	await use(_handle(tray, "Take a towel"), "the towels")
	check(Hands.has(game.player, "towel"), "no towel")
	Hands.of(game.player).discard()
	await use(_handle(tray, "Take a comb"), "the combs")
	check(Hands.has(game.player, "comb"), "no comb")
	Hands.of(game.player).discard()
	await use(_handle(tray, "Take a mint"), "the mints")
	await use(_handle(tray, "Leave a tip"), "the dish")
	var kept: Variant = tray.capture()
	tray.restore({})
	tray.restore(kept)
	equal([tray.tips, tray.mints, tray.towels], [1, 13, 5], "tips, mints and towels")
	var vanity := await _enter("LadiesVanity")
	await _stand(vanity, Vector3(-0.35, 0, 0.75))
	await use(_handle(vanity, "Try Blue"), "a scent")
	equal(vanity.get(&"wearing"), "Blue Hour", "the scent")
	await _stand(vanity, Vector3(0.4, 0, 0.75))
	await use(_handle(vanity, "Powder"), "the puff")
	for id: String in ["LadiesRadiator", "LadiesVent", "GentsShade"]:
		var prop := await _enter(id)
		var before: Variant = prop.call(&"capture")
		await _stand(prop, Vector3(0.0 if id != "LadiesRadiator" else -0.6, 0, 0.75))
		var handles := prop.find_children("*", "Interactable", true, false)
		await use(handles[0] as Interactable, id)
		check(prop.call(&"capture") != before, id + " did not change")
		prop.call(&"restore", before)
		equal(prop.call(&"capture"), before, id + " restored")


func test_jazz_gallery_shine() -> void:
	var stand := await _enter("GentsShine")
	var station := await _start(stand, Vector3(0, 0, 1.25))
	for i: int in 24:
		await press(&"fire")
	check(stand.get(&"shined"), "the shoes are still dull")
	station.leave()
	var urinal := await _enter("GentsUrinal2")
	await _stand(urinal, Vector3(0, 0, 0.8))
	await use(_handle(urinal, "Flush"), "the lever")
	await physics_frames(20)
