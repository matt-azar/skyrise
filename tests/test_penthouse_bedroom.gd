extends PenthouseSuite
## The penthouse's bedroom, bathroom and guest room.


## Like enter(), but stays on the floor if the prop is already here.
func _find(prop: String) -> Node3D:
	if game != null and game.floors.floor_root != null:
		var here := game.floors.floor_root.get_node_or_null("Generated/Props/" + prop) as Node3D
		if here != null:
			return here
	var found := await enter(prop)
	await physics_frames(20)
	return found


## Feet on the storey's floor, beside something that may stand on a table.
func _stand_by(prop: Node3D, at: Vector3) -> void:
	var spot := prop.to_global(at)
	spot.y = Building.elevation(game.floors.level) + (4.0 if spot.y - Building.elevation(game.floors.level) > 3.9 else 0.0) + 0.02
	game.player.place(spot)
	await physics_frames(4)


func _handle(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(prompt):
			return node as Interactable
	check(false, "%s has nothing to '%s'" % [prop.name, prompt])
	return null


## Stands somewhere, looks at a thing and uses it like a person.
func _use_from(prop: Node3D, at: Vector3, prompt: String) -> void:
	await _stand_by(prop, at)
	await use(_handle(prop, prompt), prompt)


func test_penthouse_bedroom_things_are_in_reach() -> void:
	await _use_from(await _find("BedroomNightstand"), Vector3(0.1, 0, 1.3), "Open the drawer")
	await _use_from(await _find("BedroomLamp"), Vector3(0.1, 0, 0.85), "Turn off")
	await _use_from(await _find("BedroomClock"), Vector3(0.1, 0, 0.75), "Wind the clock")
	await _use_from(await _find("BedroomDresser"), Vector3(0.2, 0, 1.0), "Open the drawer")
	await _use_from(await _find("BedroomPerfume"), Vector3(-0.1, 0, 0.75), "Spray Summer Rain")
	await _use_from(await _find("BedroomBrush"), Vector3(-0.6, 0, 0.7), "Brush")
	await _use_from(await _find("BedroomMusicBox"), Vector3(0.1, 0, 0.75), "Open the jewelry")
	await _use_from(await _find("BedroomMirror"), Vector3(0, 0, 1.0), "Lift")
	await _use_from(await _find("BedroomSlippers"), Vector3(0, 0, 0.8), "Step into")
	await _use_from(await _find("BedroomCurtains"), Vector3(1.5, 0, 0.75), "Close the curtains")
	await _use_from(await _find("BedroomBreakfast"), Vector3(-0.1, 0, 0.8), "Sip")
	await _use_from(await _find("BathroomBelt"), Vector3(0, 0, 0.9), "Start")
	await _use_from(await _find("BathroomTaps"), Vector3(0, 0, 0.75), "Turn on the hot")
	await _use_from(await _find("BathroomTaps"), Vector3(0, 0, 0.75), "Take the soap")
	Hands.of(game.player).discard()
	await _use_from(await _find("BathroomTub"), Vector3(1.3, 0, 0.1), "Run a hot")
	await _use_from(await _find("BathroomTub"), Vector3(0, 0, 1.4), "Pull the plug")
	await _use_from(await _find("BathroomTub"), Vector3(-0.95, 0, 0.6), "Pour in")
	await _use_from(await _find("BathroomTub"), Vector3(-0.9, 0, 0.0), "Squeeze")
	await _use_from(await _find("BathroomShower"), Vector3(0.36, 0, 0.3), "Turn on the shower")
	await _use_from(await _find("BathroomToilet"), Vector3(0.2, 0, 0.9), "Pull the chain")
	await _use_from(await _find("BathroomToilet"), Vector3(0.0, 0, 1.0), "Open the lid")
	await _use_from(await _find("BathroomTowels"), Vector3(0, 0, 0.8), "Take a towel")
	Hands.of(game.player).discard()
	await _use_from(await _find("BathroomRobes"), Vector3(0.3, 0, 1.0), "Feel")
	await _use_from(await _find("GuestSuitcase"), Vector3(0.1, 0, 0.75), "Turn over")
	await _use_from(await _find("GuestSuitcase"), Vector3(-0.2, 0, 0.75), "Take the token")
	Hands.of(game.player).discard()
	await _use_from(await _find("GuestBell"), Vector3(0, 0, 0.9), "Ring")
	await _use_from(await _find("GuestHanger"), Vector3(0, 0, 0.8), "Flip")
	await _use_from(await _find("GuestScreen"), Vector3(0, 0, 1.0), "Fold")
	await _use_from(await _find("GuestFlowers"), Vector3(0, 0, -0.9), "Smell")


func test_penthouse_bedroom_papers_can_be_read() -> void:
	for spot: Array in [["BedroomDiary", Vector3(0.1, 0, 0.7)], ["BedroomLetter", Vector3(-0.4, 0, 0.9)], ["GuestCard", Vector3(1.3, 0, 0.2)], ["GuestTicket", Vector3(0, 0, 0.85)]]:
		var paper := await _find(spot[0])
		await _stand_by(paper, spot[1])
		await use(paper.get_node(^"Document") as Interactable, spot[0])
		check(game.player.station is Document, "%s was not picked up" % spot[0])
		await press(&"leave")


func test_penthouse_bedroom_bath_fills_and_drains() -> void:
	var tub := await _find("BathroomTub")
	await _stand_by(tub, Vector3(0, 0, 1.6))
	_handle(tub, "Run a hot").use(game.player)
	var mirror := game.floors.floor_root.get_node(^"Generated/Props/BathroomMirror")
	Engine.time_scale = 8.0
	await wait_until(func() -> bool: return float(tub.get(&"level")) >= 1.0, 20.0, "the bath to fill")
	await physics_frames(3)
	check(not tub.get(&"running"), "the tap ran on past the line")
	check(float(mirror.get(&"fog")) > 0.4, "the mirror stayed clear")
	_handle(tub, "Pour in").use(game.player)
	await wait_until(func() -> bool: return float(tub.get(&"bubbles")) >= 0.5, 5.0, "bubbles")
	var state: Variant = tub.call(&"capture")
	_handle(tub, "Pull the plug").use(game.player)
	await wait_until(func() -> bool: return float(tub.get(&"level")) <= 0.0, 10.0, "the bath to drain")
	Engine.time_scale = 1.0
	tub.call(&"restore", state)
	check(is_equal_approx(float(tub.get(&"level")), 1.0), "the bath forgot its water")
	(tub.get_node(^"Seat1") as Seat).use(game.player)
	check(game.player.seat != null, "no room in the bath")
	game.player.stand()


func test_penthouse_bedroom_puzzle_can_be_finished() -> void:
	var wardrobe := await _find("BedroomWardrobe")
	await _stand_by(wardrobe, Vector3(0.3, 0, 1.3))
	await use(_handle(wardrobe, "Open"), "the wardrobe")
	await get_tree().create_timer(0.8).timeout
	await use(wardrobe.get_node(^"Station") as Interactable, "the clothes")
	for i: int in 3:
		await press(&"right")
	await press(&"fire")
	check(Hands.has(wardrobe, "puzzle_piece"), "no piece in the camel coat")
	await press(&"leave")
	var table := await _find("GuestPuzzle") as PenthouseJigsaw
	await _stand_by(table, Vector3(0.9, 0, 0.75))
	var station := table.get_node(^"Station") as PropStation
	station.use(game.player)
	check(table.has_last and not Hands.has(table, "puzzle_piece"), "the piece was not put on the table")
	for i: int in 24:
		if table.fitted[i]:
			continue
		table._move_to(table.places[i])
		table._act()
		check(table._held >= 0, "piece %d cannot be picked up" % i)
		var piece := table._held
		table._move_to(PenthouseJigsaw.MIDDLE + PenthouseJigsaw.home(piece) + Vector2(0.01, 0.0))
		await physics_frames(2)
		table._act()
		check(table.fitted[piece], "piece %d does not fit" % piece)
	for i: int in 24: # Any that lay under another.
		if not table.fitted[i]:
			table._move_to(table.places[i])
			table._act()
			var under := table._held
			table._move_to(PenthouseJigsaw.MIDDLE + PenthouseJigsaw.home(under))
			await physics_frames(2)
			table._act()
	check(table.done(), "the puzzle is not done")
	var state: Variant = table.call(&"capture")
	table.call(&"restore", JSON.parse_string(JSON.stringify(state)))
	check(table.done(), "the puzzle was forgotten")
	await press(&"leave")


func test_penthouse_bedroom_dream_ends_where_it_began() -> void:
	var bed := await _find("BedroomBed")
	var lamp := await _find("BedroomLamp")
	await _stand_by(bed, Vector3(1.6, 0, 0.5))
	Engine.time_scale = 6.0
	(bed.get_node(^"Station") as PropStation).use(game.player)
	await wait_until(func() -> bool: return int(bed.get(&"nights")) == 1, 12.0, "waking up")
	await get_tree().create_timer(4.0).timeout
	Engine.time_scale = 1.0
	check(bool(lamp.get(&"is_on")) and (lamp.get(&"light") as OmniLight3D).light_energy > 0.5, "the lamp stayed down")
	await press(&"leave")
	check(game.player.station == null, "still in bed")
	# Getting up in the middle of a dream clears it away.
	(bed.get_node(^"Station") as PropStation).use(game.player)
	Engine.time_scale = 6.0
	await get_tree().create_timer(5.0).timeout
	Engine.time_scale = 1.0
	await press(&"leave")
	await physics_frames(3)
	check(bed.find_children("*", "CanvasLayer", true, false).is_empty(), "the dream stayed on screen")


func test_penthouse_bedroom_scale_and_stereoscope() -> void:
	var weighs := await _find("BathroomScale")
	for time: int in 3:
		await _stand_by(weighs, Vector3.ZERO)
		await get_tree().create_timer(0.4).timeout
		await _stand_by(weighs, Vector3(1, 0, 1))
		await get_tree().create_timer(0.3).timeout
	equal(int(weighs.get(&"times")), 3, "times weighed")
	var scope := await _find("GuestStereoscope")
	await _stand_by(scope, Vector3(0, 0, 0.9))
	await use(scope.get_node(^"Station") as Interactable, "the stereoscope")
	await get_tree().create_timer(0.7).timeout
	await press(&"right")
	await get_tree().create_timer(0.7).timeout
	equal(int(scope.get(&"_card")), 1, "card")
	await press(&"leave")
	await physics_frames(3)
	check(scope.find_children("*", "CanvasLayer", true, false).is_empty(), "the view stayed on screen")
