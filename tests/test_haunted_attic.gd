extends TestSuite
## The attic of the Merrow House, used the way a player would: the photographer's
## studio and his last picture, the trunks, the belfry and the paper theater.

const LEVEL := 68


func test_haunted_attic_finch_sits_for_his_picture() -> void:
	var camera := await _go_to("AtticStudioCamera", Vector3(0, 0, 0.95)) as HauntedPlateCamera
	if camera == null:
		return
	var box := _prop("AtticStudioPlates")
	(box.find_children("*", "Interactable", true, false)[0] as Interactable).use(game.player)
	check(Hands.has(game, HauntedPlateCamera.PLATE), "no glass plate from the box")
	camera._load.use(game.player)
	check(camera.is_loaded, "the plate is not in the camera")
	check(not Hands.has(game, HauntedPlateCamera.PLATE), "the plate is still in hand")

	# Plain light: only a chair.
	camera._station.use(game.player)
	await get_tree().create_timer(2.6).timeout
	check(not camera._coming, "he came without the green lamp")

	camera._station.leave()
	await get_tree().create_timer(0.8).timeout

	# The green lamp from the hook, put down beside the chair.
	var hook := _prop("AtticStudioLantern") as HauntedLanternHook
	hook._handle.use(game.player)
	var lantern := Hands.carried(game) as HauntedLantern
	check(lantern != null, "no lantern in hand")
	if lantern == null:
		return
	lantern.turn(true)
	_stand(camera, Vector3(0.7, 0, -1.6))
	await physics_frames(3)
	Hands.of(game.player).put_down()
	await get_tree().create_timer(1.0).timeout
	check(Hands.carried(game) == null, "the lantern is still in hand")
	check(camera.is_inviting(), "green light on the chair does not reach it")
	camera._station.use(game.player)
	await wait_until(func() -> bool: return camera._coming, 5.0, "him to come into the glass")
	await get_tree().create_timer(2.0).timeout
	await camera.expose()
	var exposed := Hands.carried(game)
	check(exposed != null and exposed.id == HauntedPlateCamera.EXPOSED, "no exposed plate in hand")
	check(exposed != null and bool(exposed.data.get("finch", false)), "he is not on the plate")

	var room := _prop("AtticStudioDarkroom") as HauntedDarkroom
	_stand(room, Vector3(0, 0, 1.0))
	room._station.use(game.player)
	check(Hands.carried(game) == null, "the plate is still in hand in the darkroom")
	await room.next_tray()
	equal(room._tray, 0, "it left the developer blank")
	room.rock(HauntedDarkroom.ROCK_SECONDS)
	await room.next_tray()
	await room.next_tray()
	await room.next_tray()
	equal(room.prints.size(), 1, "prints on the line")
	var house := HauntedHouse.of(room)
	await wait_until(func() -> bool: return house.is_rested("finch"), 12.0, "Mr. Finch to rest")

	var saved: Variant = JSON.parse_string(JSON.stringify(room.capture()))
	room.restore({})
	equal(room.prints.size(), 0, "prints after forgetting")
	room.restore(saved)
	equal(room.prints.size(), 1, "prints remembered")
	check(room.memory.has("honest"), "his picture was not kept")


func test_haunted_attic_box_camera() -> void:
	var shelf := await _go_to("AtticStudioBoxCamera", Vector3(0, -0.8, 1.0)) as HauntedBoxCamera
	if shelf == null:
		return
	shelf._handle.use(game.player)
	check(Hands.has(game, HauntedBoxCamera.ID), "the camera was not taken")
	var room := _prop("AtticStudioDarkroom") as HauntedDarkroom
	game.player.place(Vector3(-14.5, Building.elevation(LEVEL) + 0.02, 8.6), PI / 2.0) # Room for company.
	await physics_frames(3)
	for i: int in 3:
		await HauntedBoxCamera.snap(Hands.carried(game), game.player)
	equal(room.film.size(), 3, "pictures on the roll")
	check(room.film.any(func(entry: Dictionary) -> bool: return not String(entry.who).is_empty()), "nobody extra in three pictures")
	shelf._handle.use(game.player)
	check(not Hands.has(game, HauntedBoxCamera.ID), "the camera was not put back")
	for i: int in 10: # Only the last few prints stay up.
		room._now = {"picture": "", "caption": str(i), "who": ""}
		room._hang()
	equal(room.prints.size(), HauntedDarkroom.KEEP_PRINTS, "prints on the line")
	equal(room.prints[-1].caption, "9", "the newest print")


func test_haunted_attic_trunks() -> void:
	var trunk := await _go_to("AtticTrunkCostumes", Vector3(0, 0, 1.0)) as HauntedTrunk
	if trunk == null:
		return
	trunk._latch.use(game.player)
	check(trunk.is_open, "the trunk stayed shut")
	for kind: String in HauntedFinery.NAMES:
		trunk._dress(game.player, kind)
		equal(HauntedFinery.worn(game), kind, "costume")
	trunk._dress(game.player, "widow")
	equal(HauntedFinery.worn(game), "", "costume after taking it off")
	var nest := _prop("AtticTrunkNest") as HauntedTrunk
	for i: int in 4: # A trunk in a trunk.
		check(nest != null, "only %d trunks in the nest" % i)
		if nest == null:
			return
		nest.set_open(true)
		nest = nest._inside.get_node_or_null(^"Next") as HauntedTrunk
	check(nest == null, "the trunks never end")


func test_haunted_attic_dust_sheets() -> void:
	var horse := await _go_to("AtticCoverHorse", Vector3(0, 0, 1.4)) as HauntedDustCover
	if horse == null:
		return
	horse._handle.use(game.player)
	check(horse.pulled, "the sheet is still on the horse")
	var nothing := _prop("AtticCoverNothing") as HauntedDustCover
	nothing.pull()
	await get_tree().create_timer(3.6).timeout
	check(not nothing.pulled and nothing._sheet.visible, "the sheet with nothing under it came off")
	check(nothing._sheet.position.y < 0.05, "it did not settle")
	var chair := _prop("AtticCoverChair") as HauntedDustCover
	var seat := chair.find_children("*", "Seat", true, false)[0] as Seat
	check(not seat.enabled, "a seat under a sheet")
	chair.pull()
	await wait_until(func() -> bool: return seat.enabled, 3.0, "the chair to be free")


func test_haunted_attic_bells() -> void:
	var bells := await _go_to("AtticBelfryBells", Vector3(0, 0, 2.4)) as HauntedBells
	if bells == null:
		return
	var bats := _prop("AtticBelfryBats") as HauntedBats
	bells.pull(2)
	check(not bells.is_haunted, "one bell set them all off")
	check(bats.state != HauntedBats.State.ASLEEP, "the bats slept through a bell")
	for i: int in 6:
		bells.pull(i)
	check(bells.is_haunted, "rounds were not answered")
	bells.pull(0)
	check(not bells.is_haunted, "they do not give way")
	await wait_until(func() -> bool: return bats.state == HauntedBats.State.ASLEEP, 60.0, "the bats to come home")


func test_haunted_attic_clock_strikes() -> void:
	var clock := await _go_to("AtticBelfryClock", Vector3(2.55, 0, -2.0)) as HauntedTowerClock
	if clock == null:
		return
	var heard: Array[int] = []
	HauntedHouse.of(clock).news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"strike":
			heard.append(int(about.hour)))
	clock.send()
	check(clock._goal < 0.0, "a run-down clock moved")
	clock.wind()
	clock.send()
	await wait_until(func() -> bool: return not heard.is_empty(), 6.0, "the hour")
	check(clock.striking >= 0 and heard[0] >= 1 and heard[0] <= 12, "a strange hour")
	clock.wound = false
	clock.restore(true)
	check(clock.wound, "it forgot it was wound")


func test_haunted_attic_belfry_instruments() -> void:
	var vane := await _go_to("AtticBelfryVane", Vector3(0, 0, 1.0)) as HauntedVane
	if vane == null:
		return
	var house := HauntedHouse.of(vane)
	for id: String in (HauntedHouse.data().spirits as Dictionary).keys():
		house.rest(id)
		await get_tree().physics_frame
	await get_tree().create_timer(1.0).timeout # It must have an answer when nobody is left.
	var spark := _prop("AtticBelfryInfluence") as HauntedInfluence
	check(spark.find_children("*", "Interactable", true, false).size() >= 1, "nothing to crank")
	var birds := _prop("AtticBelfryPigeons") as HauntedPigeons
	for found: Node in birds.find_children("*", "Interactable", true, false):
		(found as Interactable).use(game.player)
	for found: Node in spark.find_children("*", "Interactable", true, false):
		if not found is PropStation:
			(found as Interactable).use(game.player)
	await get_tree().create_timer(1.0).timeout


func test_haunted_attic_show_runs_to_the_end() -> void:
	var show := await _go_to("AtticTheaterStage", Vector3(0, 0, 3.0)) as HauntedPaperShow
	if show == null:
		return
	var scenes: Array[int] = []
	var ended := [false]
	HauntedHouse.of(show).news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"show_scene":
			scenes.append(int(about.scene))
		elif what == &"show" and not bool(about.on):
			ended[0] = true)
	show.play()
	await get_tree().create_timer(2.0).timeout
	check(show.curtain > 0.3, "the curtain stayed shut")
	Engine.time_scale = 12.0
	await wait_until(func() -> bool: return ended[0], 200.0, "the show to end")
	await physics_frames(3)
	Engine.time_scale = 1.0
	check(scenes.size() >= 5, "only %d scenes" % scenes.size())
	check(not show.is_playing, "still playing")


func test_haunted_attic_fortunes() -> void:
	var teller := await _go_to("AtticTheaterFortune", Vector3(0, 0, 1.0)) as HauntedFortune
	if teller == null:
		return
	teller.ask()
	await wait_until(func() -> bool: return not teller.waiting.is_empty(), 12.0, "a card")
	check(teller.waiting in HauntedAtticProp.words_hints().values(), "the first card is not about a spirit")
	teller._slot.use(game.player)
	check(Hands.has(game, HauntedFortune.CARD), "no card in hand")
	equal(teller.waiting, "", "card left in the slot")


## Everything in the four rooms can be used once without an error.
func test_haunted_attic_everything_works() -> void:
	if await _go_to("AtticTimber", Vector3(0, 0, 4.0)) == null:
		return
	var used := 0
	for prop: Node in _props().get_children():
		if not String(prop.name).begins_with("Attic"):
			continue
		for found: Node in prop.find_children("*", "Interactable", true, false):
			if not is_instance_valid(found) or not found.is_inside_tree():
				continue
			var thing := found as Interactable
			if not thing.enabled or thing.collision_layer == 0:
				continue
			game.player.place((prop as Node3D).global_transform * Vector3(0, 0.02 - (prop as Node3D).position.y + Building.elevation(LEVEL), 1.2), 0.0)
			thing.use(game.player)
			used += 1
			await get_tree().process_frame
			if thing is PropStation:
				await get_tree().create_timer(0.1).timeout
				(thing as PropStation).leave()
			elif thing is ActivityStation:
				(thing as ActivityStation).leave()
			if thing is Seat:
				await press(&"leave")
	check(used > 50, "only %d things to use" % used)


# --- Helpers


## Loads the attic and stands the player in front of a prop.
func _go_to(id: String, spot: Vector3) -> Node3D:
	await start_game()
	await game.floors.load_floor(LEVEL)
	var prop := _prop(id)
	check(prop != null, "no " + id + " in the attic")
	if prop != null:
		_stand(prop, spot)
		await physics_frames(3)
	return prop


func _stand(prop: Node3D, spot: Vector3) -> void:
	var ground := Vector3(prop.global_position.x, Building.elevation(LEVEL) + 0.02, prop.global_position.z)
	game.player.place(ground + prop.global_basis * spot, prop.global_rotation.y)


func _prop(id: String) -> Node3D:
	return _props().get_node_or_null(NodePath(id)) as Node3D


func _props() -> Node:
	return game.floors.floor_root.get_node(^"Generated/Props")
