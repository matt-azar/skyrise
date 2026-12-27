extends TestSuite
## Evening Acres: the street, the two houses that open, and the desk behind the sky.


func _find(prop: String) -> Node3D:
	if game == null:
		await start_on(70)
	if game.floors.level != 70 and game.floors.level != 71:
		await game.floors.load_floor(70)
		game.elevator.place_at(70)
		await physics_frames(12)
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + prop) as Node3D
	check(found != null, "no prop called " + prop)
	return found


func _town() -> SuburbTown:
	await _find("Town")
	return SuburbTown.of(game)


## Puts the player's feet on a spot of the plan.
func _stand(x: float, z: float, up := false) -> void:
	game.player.place(Vector3(x, Building.elevation(70) + (3.0 if up else 0.0) + 0.02, z))
	await physics_frames(4)


func _by_prompt(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(prompt):
			return node as Interactable
	check(false, "%s has nothing to '%s'" % [prop.name, prompt])
	return null


## Stands somewhere, looks at a thing and uses it like a person.
func _use(prop: String, x: float, z: float, prompt: String, up := false) -> Node3D:
	var found := await _find(prop)
	await _stand(x, z, up)
	await use(_by_prompt(found, prompt), prompt)
	return found


func _save_and_return() -> void:
	await game.floors.load_floor(1)
	await game.floors.load_floor(70)
	await physics_frames(12)


func test_suburb_arrival_shows_the_street() -> void:
	var town := await _town()
	equal(town.hour, SuburbTown.Hour.EVENING, "hour on arrival")
	equal(town.lamps.values().count(true), 2 + 11, "lamps lit at first, with the ones nobody else turns off")
	check(town.is_lit("w_bed_side"), "the lit window")


func test_suburb_lamps_come_on_only_unseen() -> void:
	var town := await _town()
	await _stand(-8.0, 8.0)
	await look_at_point(Vector3(-11, Building.elevation(70) + 1.6, 8))
	await physics_frames(3)
	for i: int in 30:
		var id := town.turn_one()
		if id.is_empty():
			break
		check(not town.is_watched((town._places[id] as Node3D).global_position), id + " came on in plain sight")
	check(town.lit_count() > 20, "most lamps come on in the evening")
	town.set_hour(SuburbTown.Hour.NOON)
	town.turn_one()
	check(town.lit_count() > 0, "and one goes off at noon")


func test_suburb_sky_desk_changes_the_hour() -> void:
	var desk := await _find("SkyDesk") as SuburbSkyDesk
	var sky := await _find("Sky") as SuburbSky
	await _stand(0.9, 14.1, true)
	await use(_by_prompt(desk, "Turn the sky to night"), "night")
	equal(SuburbTown.of(desk).hour, SuburbTown.Hour.NIGHT, "hour")
	sky.finish()
	await _stand(0.3, 14.1, true)
	await use(_by_prompt(desk, "Throw the switch with no label"), "no label")
	equal(SuburbTown.of(desk).hour, SuburbTown.Hour.WORN, "hour with no label")
	sky.finish()
	await use(_by_prompt(desk, "Turn the crickets off"), "crickets")
	check(bool(SuburbTown.of(desk).memory.no_crickets), "crickets")
	await _save_and_return()
	equal((await _town()).hour, SuburbTown.Hour.WORN, "hour after a save")


func test_suburb_doorbells_and_doors() -> void:
	var heard: Array[String] = []
	(await _town()).news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"doorbell":
			heard.append(String(about.at)))
	await _use("WFrontDoor", -9.8, 7.6, "Ring the bell")
	await _use("EFrontDoor", 9.8, 9.4, "Ring the bell")
	await _use("FrontTenDoor", 1.5, -9.6, "Ring the bell")
	await _use("Chimes", 5.0, -1.6, "Ring Welcome", true)
	equal(heard, ["6", "8", "10", "4"] as Array[String], "bells")
	var door := await _use("WFrontDoor", -9.8, 8.1, "Open door") as Door
	check(door.is_open, "front door")


func test_suburb_mail_and_letters() -> void:
	for row: Array in [["4", 2.75, 4.4], ["6", -4.5, 9.15], ["8", 4.2, 7.85], ["10", 3.4, -7.9]]:
		var box := await _use("Mailbox" + row[0], row[1], row[2], "Open the mailbox") as SuburbMailbox
		check(box.is_open and (box.get_node("Letter") as Document).enabled, "letter at " + String(row[0]))
	for id: String in ["letter_4", "letter_6", "letter_8", "letter_10"]:
		check(JSON.stringify(Building.read_json("res://data/documents/suburb.json")[id]).contains("C. Alder"), id)


func test_suburb_mower_leaves_stripes() -> void:
	var mower := await _find("Mower") as SuburbMower
	mower.position = Vector3(-9.0, 0, 4.4)
	mower.rotation.y = 0.0
	await _stand(-8.0, 4.4)
	for i: int in 3:
		await use(_by_prompt(mower, "Pull the cord"), "cord")
	check(mower.running, "the third pull starts it")
	await _stand(-9.0, 5.9)
	await use(_by_prompt(mower, "Push the mower"), "grip")
	check(mower.pushed_by != null, "holding on")
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return mower.mown_cells() > 4, 8.0, "stripes")
	Input.action_release(&"forward")
	await physics_frames(3)
	mower.let_go()
	var cut := mower.mown_cells()
	await _save_and_return()
	equal((await _find("Mower") as SuburbMower).mown_cells(), cut, "stripes after a save")


func test_suburb_lemonade_costs_five_cents() -> void:
	var stand := await _use("Lemonade", 4.8, 6.05, "Pour a cup") as SuburbLemonade
	check(Hands.of(game.player).item == null, "nothing for free")
	await use(_by_prompt(stand, "Pay"), "jar")
	equal(stand.coins, 8, "coins")
	await use(_by_prompt(stand, "Pour a cup"), "pitcher")
	check(Hands.has(stand, "suburb_lemonade"), "a cup")


func test_suburb_dog_bowl_fills_from_a_cup() -> void:
	var dog := await _find("Dog") as SuburbDog
	dog._fill(false)
	var cup := Held.new(&"suburb_lemonade", "Paper cup")
	cup.data = {"water": 1.0}
	Hands.of(game.player).take(cup)
	var bowl := dog.to_global(Vector3(0.75, 0, 1.5))
	await _stand(bowl.x, bowl.z)
	await use(dog.get_node(^"Bowl") as Interactable, "bowl")
	check(dog.full, "bowl is full")
	equal(float(cup.data.water), 0.0, "cup is empty")


func test_suburb_leash_is_in_one_place() -> void:
	var dog := await _find("Dog") as SuburbDog
	var spot := dog.to_global(SuburbDog.LEASH + Vector3(0, 0, 0.9))
	await _stand(spot.x, spot.z)
	await use(dog._leash_handle, "leash")
	check(Hands.has(dog, "suburb_leash"), "leash in hand")
	check(not dog._leash.visible, "leash still on the ground")
	await use(dog._leash_handle, "the place of the leash")
	check(Hands.of(game.player).item == null, "leash still in hand")
	check(dog._leash.visible, "leash back on the ground")
	dog._leash_handle.use(game.player)
	var lying := Hands.of(game.player).put_down()
	await physics_frames(3)
	check(not dog._leash.visible, "a second leash on the ground")
	equal(dog._leash_handle.collision_layer, 0, "layer of the empty place")
	check(dog._leash_is_about(), "leash lying about")
	var state: Variant = dog.capture()
	dog.restore(false) # An older save has only the bowl.
	check(not dog.full and dog._leash.visible, "older save")
	dog.restore(state)
	check(not dog._leash.visible, "leash gone in a saved game")
	lying.free()
	check(not dog._leash_is_about(), "leash lost")


func test_suburb_yard_things_work() -> void:
	var swings := await _find("Swings") as SuburbSwings
	var at := swings.to_global(Vector3(-0.62, 0, 1.1))
	await _stand(at.x, at.z)
	await use(swings._hung[0].get_node(^"Push1") as Interactable, "swing")
	await wait_until(func() -> bool: return absf(swings.swing_of(0)) > 0.05, 4.0, "a swing")
	var line := await _use("Laundry", -13.4, -4.9, "Push the line") as SuburbLaundry
	line._take(0, game.player)
	equal(line.hanging(), 5, "shirts")
	Hands.of(game.player).discard()
	var sprinkler := await _use("Sprinkler", -14.5, 2.5, "Wind the sprinkler") as SuburbSprinkler
	check(sprinkler.left > 0.0, "sprinkler runs")
	var trike := await _find("Tricycle") as SuburbTricycle
	await _stand(0.0, 1.6)
	game.player.place(Vector3(-13.0, Building.elevation(70) + 0.02, 5.0))
	await physics_frames(3)
	var before := trike.place
	for i: int in 40:
		if trike.place == before:
			trike.wander()
	check(trike.place != before, "the tricycle has moved")


func test_suburb_television_and_telephone() -> void:
	var tv := await _use("WTv", -14.3, 5.95, "Turn on the television") as SuburbTelevision
	check(tv.on, "television")
	for i: int in 4:
		await use(tv.get_node(^"Dial") as Interactable, "dial")
	equal(tv.channel, SuburbTelevision.Channel.STREET, "all the way round")
	var phone := await _use("WPhone", -15.6, 8.3, "Pick up") as SuburbPhone
	phone.dial("8")
	var other := await _find("EPhone") as SuburbPhone
	check(other.ringing, "it rings next door")
	phone._left = 0.05
	await wait_until(func() -> bool: return not other.ringing, 2.0, "somebody to pick up")
	phone._station.leave()
	await physics_frames(3)
	phone.dial("6")
	check(phone.line == "6" and not phone.ringing, "own number is busy")


func test_suburb_kitchens_differ_in_one_thing() -> void:
	var west := await _find("WKitchen") as SuburbKitchen
	var east := await _find("EKitchen") as SuburbKitchen
	check(west.is_odd() != east.is_odd(), "one of them is different")
	var town := SuburbTown.of(west)
	for i: int in SuburbKitchen.THINGS:
		town.memory["odd"] = [i, "w"]
		town.tell(&"odd")
		var odd := 0
		for k: int in SuburbKitchen.THINGS:
			odd += 1 if west._odd[k].visible else 0
			check(east._even[k].visible, "the east kitchen is plain")
		equal(odd, 1, "different things")
	await _stand(-17.8, 5.5)
	await use(_by_prompt(west, "Turn on the burner"), "burner")
	check(west._lit[0] or west._lit[1], "burner")
	await _use("WTap", -17.9, 5.88, "Turn on the tap")
	await _use("WOven", -17.7, 5.2, "Open oven")
	await _use("WFridge", -17.6, 4.1, "Open fridge")


func test_suburb_dinner_is_laid_again() -> void:
	var dinner := await _use("EDinner", 13.3, 4.2, "Eat") as SuburbDinner
	var left := 0
	for i: int in 4:
		left += dinner.left_on(i)
	equal(left, 11, "one bite gone")
	dinner.lay_again()
	equal(dinner.left_on(0) + dinner.left_on(1), 6, "laid again")


func test_suburb_bed_moves_the_sky() -> void:
	var bed := await _use("WBedDouble", -12.6, 5.4, "Lie down", true) as SuburbBed
	check(game.player.station != null, "lying down")
	bed.sleep()
	await wait_until(func() -> bool: return SuburbTown.of(bed).hour == SuburbTown.Hour.NIGHT, 5.0, "the hour to change")


func test_suburb_upstairs_things_work() -> void:
	var blind := await _use("WBlind", -18.2, 5.9, "Raise the blind", true) as SuburbBlind
	check(blind.is_up, "blind")
	var marks := await _use("WHeightMarks", -14.8, 8.2, "Stand against", true) as SuburbHeightMarks
	equal(marks.measured, 1, "measured")
	var bath := await _use("EBath", 17.0, 5.2, "Run a bath", true) as SuburbBath
	bath._process(8.0)
	check(bath.level > 0.2, "water")
	bath._process(60.0)
	check(not bath.running, "the taps close themselves")
	var box := await _use("EMovingBox", 17.0, 10.3, "Open the moving box", true) as SuburbMovingBox
	for i: int in 4:
		box.unpack()
	equal(box.out, SuburbMovingBox.THINGS, "unpacked")
	var door := await _use("EBlankDoor", 18.75, 4.9, "Open door", true) as SuburbBlankDoor
	check(door.is_open, "the wrong door")
	await _use("EDresser", 11.75, 12.1, "Open the drawer", true)
	await _use("EWardrobe", 14.67, 11.2, "Open wardrobe", true)
	await _use("WUpToilet", -17.3, 12.1, "Flush", true)
	await _use("WUpBasin", -16.9, 10.8, "Turn on the tap", true)
	await _use("WUpCabinet", -16.9, 10.7, "Open cabinet", true)


func test_suburb_sales_office_works() -> void:
	var tape := await _use("Tape", 2.5, -2.75, "Play the tour") as SuburbTape
	check(tape.playing, "tour")
	var model := await _find("Model") as SuburbModel
	await _stand(2.6, 0.1)
	var town := SuburbTown.of(model)
	var before := town.lit_count()
	await use(model.get_node(^"House6") as Interactable, "a roof")
	equal(town.lit_count(), before + 1, "a lamp comes on in the real house")
	var paint := await _use("Paint", 3.0, -1.2, "Choose Lilac", true) as SuburbPaint
	await _stand(0.0, 1.6)
	game.player.place(Vector3(3.0, Building.elevation(70) + 3.02, -1.2))
	await physics_frames(2)
	paint._paint()
	equal(paint.chosen, 2, "the house has been painted")


func test_suburb_garage_works() -> void:
	var door := await _use("GarageDoor", -6.3, 0.3, "Close the garage") as SuburbGarageDoor
	await wait_until(func() -> bool: return door._wall.collision_layer == 1, 8.0, "the door to shut")
	var radio := await _use("Radio", -6.1, -1.2, "Turn on the radio") as SuburbRadio
	check(radio.on, "radio")
	await _use("BenchDrawers", -5.9, -1.7, "Open the drawer")


func test_suburb_words_exist() -> void:
	var spoken: Dictionary = Building.read_json("res://data/voices/suburb.json").lines
	for id: String in spoken:
		check(ResourceLoader.exists("res://art/voices/suburb/%s.ogg" % id), "no recording of " + id)
	var pages := Building.read_json("res://data/documents/suburb.json")
	for prop: Dictionary in Building.read_json("res://data/floors/suburb.json").props:
		var text := String(prop.get("set", {}).get("text", ""))
		if text.begins_with("suburb/"):
			check(pages.has(text.trim_prefix("suburb/")), "no document " + text)


func test_suburb_leaves_the_sky_of_other_floors_alone() -> void:
	await _find("Sky")
	var worlds := game.find_children("*", "WorldEnvironment", true, false)
	await game.floors.load_floor(1)
	await physics_frames(3)
	for world: Node in worlds:
		check((world as WorldEnvironment).environment.ambient_light_source != Environment.AMBIENT_SOURCE_COLOR, "the street's light came along")
