extends TestSuite
## The cellar under the jazz club: the gin, its label, the wall that is a door, and the rest.


func _enter() -> void:
	await start_on(44)
	await settle()


func _prop(named: String) -> Node3D:
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + named) as Node3D
	check(found != null, "no prop called " + named)
	return found


## Stands the player before a prop, `at` from its origin in its own directions.
func _stand(prop: Node3D, at: Vector3) -> void:
	game.player.place(prop.to_global(at) + Vector3.UP * 0.02)
	await physics_frames(3)


func _find(prop: Node, prompt: String) -> Interactable:
	for thing: Interactable in prop.find_children("*", "Interactable", true, false):
		if thing.prompt == prompt and thing.collision_layer != 0:
			return thing
	check(false, "%s has nothing to %s" % [prop.name, prompt])
	return null


func _use(prop: Node, prompt: String) -> void:
	var thing := _find(prop, prompt)
	if thing != null:
		await use(thing, prompt)
		await settle()


func _type(words: String) -> void:
	for letter: String in words:
		var event := InputEventKey.new()
		event.unicode = letter.unicode_at(0)
		event.keycode = OS.find_keycode_from_string(letter.to_upper())
		event.physical_keycode = event.keycode
		event.pressed = true
		Input.parse_input_event(event)
		event = event.duplicate() as InputEventKey
		event.pressed = false
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


## Runs the still until so much has come over, with a little more gas as it goes.
func _run_to(still: LullCellarStill, share: float) -> void:
	for i: int in 3000:
		if still.run >= share:
			return
		still.set_gas(0.74 + still.run * 0.15)
		still.step(0.1)
	check(false, "the still stopped at %.2f, %d degrees" % [still.run, still.temp])


func test_gin() -> void:
	await _enter()
	var hands := Hands.of(game.player)
	var cabinet := _prop("CellarBotanicals") as LullCellarBotanicals
	await _stand(cabinet, Vector3(-0.2, 0, 1.15))
	for id: String in ["juniper", "juniper", "coriander", "angelica"]:
		await _use(cabinet, "Add " + LullCellarGin.title(id).to_lower())
	await _use(cabinet, "Add lemon peel")
	await _use(cabinet, "Add some of the unlabeled jar")
	equal(cabinet.scoops.size(), 6, "scoops in the pan")
	await _use(cabinet, "Take the pan")
	check(Hands.has(cabinet, String(LullCellarBotanicals.PAN)), "the pan is in hand")

	var still := _prop("CellarStill") as LullCellarStill
	await _stand(still, Vector3(-0.8, 0, 1.45))
	await _use(still, "Read the thermometer")
	await _use(still, "Fill the pot")
	await wait_until(func() -> bool: return still.filled, 6.0, "the pot to fill")
	await _use(still, "Open the hatch")
	equal(still.botanicals.size(), 6, "scoops in the pot")
	check(hands.item == null, "the pan went back")
	await _use(still, "Light the gas")
	check(still.gas > 0.9, "the gas is lit")
	await _stand(still, Vector3(1.25, 0, 1.3))
	await _use(still, "Run the still")
	var station := still.get_node(^"Station") as PropStation
	check(station.in_use(), "at the still")
	_run_to(still, LullCellarStill.HEADS_END)
	check(still.caught[0] < 0.01 and still.caught[2] < 0.01, "the heads are not in the demijohn")
	await press(&"fire")
	equal(still.spout, LullCellarStill.To.HEARTS, "the spout over the hearts")
	_run_to(still, 0.3)
	check(still._band.rotation.z < -0.15, "the green on the thermometer does not follow the run")
	var hot := still.temp
	still.temp = 150.0
	still.step(0.1)
	check(Captions.showing(still).contains("needs more heat"), "nobody says why the spirit stopped")
	still.temp = hot
	_run_to(still, LullCellarStill.TAILS_FROM - 0.01)
	await press(&"fire")
	still.step(0.5)
	await press(&"leave")
	await settle()
	var saved: Variant = JSON.parse_string(JSON.stringify(still.capture()))
	still.restore(saved)
	check(still.caught[1] > 0.4, "the hearts are caught: %s" % [still.caught])
	await _stand(still, Vector3(1.2, 0, 1.2))
	await _use(still, "Take the demijohn")
	check(Hands.has(still, String(LullCellarStill.DEMIJOHN)), "the demijohn is in hand")

	var table := _prop("CellarCutting") as LullCellarCutting
	await _stand(table, Vector3(-0.1, 0, 1.05))
	await _use(table, "Set down the demijohn")
	check(table.proof > 115.0, "raw gin is strong: %s" % table.proof)
	await _use(table, "Cut the gin with water")
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return table.proof < 91.0, 30.0, "the gin to be cut")
	Input.action_release(&"fire")
	await press(&"right")
	var words := table.words_now()
	check(words.contains("juniper") and words.contains("lemon") and words.contains("clean"), "a good run is described as one: " + words)
	await press(&"left")
	equal(table.bottles, 1, "a bottle")
	await press(&"leave")
	await settle()
	table.restore(JSON.parse_string(JSON.stringify(table.capture())))
	await physics_frames(60) # The view comes back from the table first.
	await _use(table, "Take the bottle")
	check(Hands.has(table, "jazz_gin"), "the bottle is in hand")

	var club := Lull.of(table)
	var news: Array = []
	club.news.connect(func(what: StringName, about: Variant) -> void:
		if what == &"bottle":
			news.append(about))
	var bench := _prop("CellarPress") as LullCellarPress
	await _stand(bench, Vector3(-0.2, 0, 1.1))
	await _use(bench, "Print a label")
	await _type("Wet Paint")
	equal(bench.title, "Wet Paint", "the name")
	for i: int in 2:
		await press(&"back")
	await press(&"right")
	await press(&"fire")
	equal(bench.step, LullCellarPress.Step.LOCKED, "locked up")
	bench.restore(JSON.parse_string(JSON.stringify(bench.capture())))
	await press(&"fire")
	await wait_until(func() -> bool: return bench.step == LullCellarPress.Step.PRINTED, 6.0, "the label to print")
	await press(&"fire")
	equal(news.size(), 1, "the bar is told")
	await press(&"leave")
	await settle()
	check(Hands.has(bench, "jazz_gin"), "the bottle comes along")
	var bottle: Dictionary = (club.memory.get("cellar", {}) as Dictionary).get("bottle", {})
	equal(bottle.get("name"), "Wet Paint", "the bottle's name")
	equal(bottle.get("color"), "#b8432c", "the ink")
	check((bottle.get("botanicals") as Array).has("juniper"), "what is in it")
	equal(bottle.get("words"), words, "what it tastes of")
	equal(hands.item.data.get("name"), "Wet Paint", "the bottle in hand has its label")
	check(LullCellarBottle.make(bottle).get_child_count() > 0, "the bar can stand it on a shelf")


func test_gin_words() -> void:
	equal(LullCellarGin.describe({"botanicals": [], "hearts": 1.0, "proof": 90}).split(".")[0], "It has almost no taste", "no botanicals")
	var bad := LullCellarGin.describe({"botanicals": ["lavender"], "heads": 1.0, "tails": 1.0, "proof": 150})
	check(bad.contains("nail polish") and bad.contains("cardboard") and bad.contains("juniper"), "bad gin is described: " + bad)
	for id: String in LullCellarGin.BOTANICALS:
		check(LullCellarGin.describe({"botanicals": [id, "juniper"], "proof": 90}).length() < 190, "short words for " + id)
	for one: String in LullCellarPress.PICTURES:
		check(LullCellarBottle.PICTURES.size() == LullCellarPress.PICTURES.size(), "each picture has an id")


func test_vault_door() -> void:
	await _enter()
	var door := _prop("CellarVaultDoor") as LullCellarVaultDoor
	var rail := _prop("CellarSkewer") as LullCellarSkewer
	await _stand(rail, Vector3(0.3, 0, 0.95))
	await _use(rail, "Take the skewer")
	check(Hands.has(rail, String(LullCellarSkewer.ID)), "the skewer is in hand")
	await _stand(door, Vector3(0.6, 0, 1.0))
	var cracks: Array[Interactable] = []
	for thing: Interactable in door.find_children("*", "Interactable", true, false):
		if thing.prompt == "Look into the crack":
			cracks.append(thing)
	equal(cracks.size(), LullCellarVaultDoor.CRACKS.size(), "cracks")
	for thing: Interactable in cracks:
		var at := door.to_local(thing.global_position)
		if at.distance_to(Vector3(0.21, 1.13, 0.15)) < 0.03:
			await use(thing, "the wrong crack")
	await settle()
	check(not door.is_open, "a wrong crack does nothing")
	for thing: Interactable in cracks:
		var at := door.to_local(thing.global_position)
		if at.distance_to(Vector3(0.98, 1.27, 0.15)) < 0.03:
			await use(thing, "the right crack")
	await wait_until(func() -> bool: return door.is_open, 3.0, "the wall to open")
	await wait_until(func() -> bool: return door._hinge.collision_layer != 0, 6.0, "the wall to swing")
	# Through it, and shut from inside.
	await _stand(door, Vector3(0, 0, 1.0))
	var inside := _prop("CellarTasting")
	game.player.yaw = 0.0
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return door.to_local(game.player.global_position).z < -0.9, 6.0, "walking into the vault")
	Input.action_release(&"forward")
	equal(Lull.of(inside).player_place(), "cellar", "the vault is part of the cellar")
	door.close()
	await wait_until(func() -> bool: return not door.is_open and door._hinge.collision_layer != 0, 6.0, "the wall to shut")
	await _stand(door, Vector3(0, 0, -1.0))
	await _use(door, "Push the bar")
	check(door.is_open, "the bar opens it from inside")
	door.restore(false)
	# Whoever leans on it gets in without a skewer.
	Hands.of(game.player).discard()
	await _stand(door, Vector3(0, 0, 1.0))
	game.player.yaw = 0.0
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return door.is_open, 8.0, "leaning on the wall")
	Input.action_release(&"forward")
	door.restore(false)
	await _stand(door, Vector3(0, 0, 0.9))
	await _use(door, "Lean on the wall")
	await wait_until(func() -> bool: return door.is_open, 5.0, "the wall to give in")


func test_wine() -> void:
	await _enter()
	var rack := _prop("CellarRackB")
	var table := _prop("CellarTasting") as LullCellarTasting
	await _stand(rack, Vector3(-0.3, 0, 0.95))
	var first: Interactable = rack.find_children("*", "Interactable", true, false)[0]
	await use(first, "a bottle")
	check(Hands.of(game.player).item != null, "a bottle is in hand")
	await _stand(table, Vector3(0, 0, 0.95))
	await use(table._place, "the table")
	check(table.open_wine >= 0, "the wine is opened")
	var before := table.level
	await use(table._glass, "the glass")
	check(table.level != before or table.level > 0, "there is wine to taste")
	table.restore(JSON.parse_string(JSON.stringify(table.capture())))
	check(table.open_wine >= 0, "the wine stays")
	var bins := _prop("CellarBins") as LullCellarBins
	await _stand(bins, Vector3(0.3, 0, 1.05))
	await use(bins._handles[1], "a bin")
	equal(bins.opened.count(true), 1, "an open bin")
	bins.restore(JSON.parse_string(JSON.stringify(bins.capture())))
	equal(bins.opened.count(true), 1, "it stays open")
	var cask := _prop("CellarCask") as LullCellarCask
	await _stand(cask, Vector3(0, 0, 1.2))
	await _use(cask, "Fill the cup")
	await wait_until(func() -> bool: return cask._full, 6.0, "the cup to fill")
	await use(cask._handle, "the cup")
	await wait_until(func() -> bool: return cask.cups == 1, 4.0, "the cup to empty")


func test_raid() -> void:
	await _enter()
	var chute := _prop("CellarChute") as LullCellarChute
	var club := Lull.of(chute)
	club.raided.emit(true)
	await settle()
	equal(chute.falls, 1, "the bottles fall")
	equal(chute.left, LullCellarChute.SWEEPS, "a fresh pile")
	var broom := _prop("CellarBroom")
	await _stand(broom, Vector3(0, 0, 1.0))
	await use(broom.find_children("*", "Interactable", true, false)[0] as Interactable, "the broom")
	check(Hands.has(broom, "broom"), "the broom is in hand")
	await _stand(chute, Vector3(0.0, 0, 1.75))
	for i: int in LullCellarChute.SWEEPS:
		await _use(chute, "Sweep up the glass")
	equal(chute.left, 0, "swept")
	chute.restore(JSON.parse_string(JSON.stringify(chute.capture())))
	equal(chute.left, 0, "it stays swept")
	club.raided.emit(false)
	await settle()
	equal(chute.falls, 1, "nothing falls when the bar comes back")


func test_small_things() -> void:
	await _enter()
	var furnace := _prop("CellarFurnace") as LullCellarFurnace
	await _stand(furnace, Vector3(-1.1, 0, 1.25))
	await use(furnace._bin_handle, "the coal")
	await _stand(furnace, Vector3(0, 0, 1.4))
	var coal := furnace.coal
	await use(furnace._door_handle, "the furnace door")
	if furnace.coal <= coal:
		await settle()
		await use(furnace._door_handle, "the open furnace")
	check(furnace.coal > coal, "coal goes in")
	var fuses := _prop("CellarFuses") as LullCellarFuses
	await _stand(fuses, Vector3(0, 0, 0.95))
	for i: int in 4:
		var was := fuses.on[i]
		await use(fuses._handles[i], "switch %d" % i)
		check(fuses.on[i] != was, "switch %d works" % i)
	check(not fuses.is_live("still"), "the still's lights are out")
	fuses.restore(JSON.parse_string(JSON.stringify(fuses.capture())))
	check(not fuses.is_live("still"), "they stay out")
	Hands.of(game.player).discard()
	var barrels := _prop("CellarBarrels") as LullCellarBarrels
	var from := barrels.places.duplicate()
	await _stand(barrels, Vector3(from[1], 0, 1.15))
	await use(barrels._bodies[1].find_children("*", "Interactable", true, false)[0] as Interactable, "a barrel")
	await wait_until(func() -> bool: return absf(barrels.places[1] - float(from[1])) > 0.15, 6.0, "a barrel to roll")
	var tub := _prop("CellarTub") as LullCellarTub
	await _stand(tub, Vector3(0, 0, 1.05))
	await _use(tub, "Take the ladle")
	check(Hands.of(game.player).item != null, "the ladle is in hand")
	Hands.of(game.player).discard()
	var crate := _prop("CellarCrate") as LullCellarCrate
	await _stand(crate, Vector3(0, 0, 1.05))
	for i: int in 2:
		await use(crate._handle, "the crate")
		await physics_frames(60)
	equal(crate.stage, 2, "under the thread")
	var labels := _prop("CellarAging") as LullCellarAging
	await _stand(labels, Vector3(-0.45, 0, 0.95))
	await _use(labels, "Dip the label in the tea")
	await wait_until(func() -> bool: return labels.dips == 1, 5.0, "a label to age")
	var type := _prop("CellarTypecase") as LullCellarTypeCase
	await _stand(type, Vector3(0, 0, 1.15))
	await use(type._handles[1], "a type drawer")
	equal(type.open_drawer, 1, "an open drawer")
	var radio := _prop("CellarRadio") as LullCellarRadio
	await _stand(radio, Vector3(0.1, -0.76, 1.55))
	var mode := radio.mode
	await use(radio._handle, "the radio")
	check(radio.mode != mode, "the radio turns")
	var saucer := _prop("CellarSaucer") as LullCellarSaucer
	await _stand(saucer, Vector3(0, 0, 1.0))
	await use(saucer._handle, "the saucer")
	await wait_until(func() -> bool: return saucer.full, 4.0, "milk")
	var iron := _prop("CellarIronDoor") as LullCellarIronDoor
	await _stand(iron, Vector3(0, 0, -1.1))
	await use(iron._handle, "the iron door")
	await wait_until(func() -> bool: return iron.is_open, 4.0, "the iron door to open")
