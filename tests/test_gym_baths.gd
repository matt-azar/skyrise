extends TestSuite
## The locker room and the baths on level 18, used the way a player would.


func _go() -> Node3D:
	await start_game()
	await game.floors.load_floor(18)
	game.elevator.place_at(18)
	await physics_frames(3)
	return game.floors.floor_root.get_node(^"Generated/Props") as Node3D


func _prop(id: String) -> Node3D:
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + id) as Node3D
	check(found != null, "no prop called " + id)
	return found


## Puts the player's feet at a place given from a prop's origin.
func _stand(prop: Node3D, at: Vector3) -> void:
	game.player.stand()
	game.player.place(prop.to_global(at) + Vector3.UP * 0.02)
	await get_tree().create_timer(0.6).timeout


func _find(prop: Node, prompt: String) -> Interactable:
	for thing: Node in prop.find_children("*", "Interactable", true, false):
		if (thing as Interactable).prompt.begins_with(prompt) and (thing as Interactable).enabled:
			return thing as Interactable
	check(false, "nothing says '%s' on %s" % [prompt, prop.name])
	return null


func _held() -> Held:
	return Hands.of(game.player).item


func test_gym_baths_lockers() -> void:
	await _go()
	var data := GymBaths.data()
	var opened := 0
	var banks := 0
	for first: int in range(1, 97, 8):
		var bank := _prop("BathsLockers%d" % first) as GymBathsLockers
		if bank == null:
			continue
		banks += 1
		for i: int in 8:
			var things: Array = bank.contents(i).get("things", [])
			bank.open(i, true)
			check(bank.is_open[i], "locker %d stayed shut" % bank.number(i))
			opened += 1
			if not things.is_empty():
				check(bank._insides[i].get_child_count() == things.size(), "locker %d is missing something" % bank.number(i))
				for thing: Dictionary in things:
					check(thing.has("read") or thing.has("say") or thing.has("title") or thing.look in ["radio", "fish_tank", "hanger"], "nothing to do with %s in %d" % [thing.get("look", ""), bank.number(i)])
					if thing.has("read"):
						check(not Document.find(thing.read).is_empty(), "no document " + String(thing.read))
		for i: int in 8:
			bank.open(i, false)
	equal(opened, 96, "lockers")
	equal(banks, 12, "banks")
	for id: String in data.lockers:
		check(id.to_int() >= 1 and id.to_int() <= 96, "no locker " + id)
	await get_tree().create_timer(0.8).timeout
	for bank: Node in game.floors.floor_root.find_children("*", "GymBathsLockers", true, false):
		for inside: Node3D in (bank as GymBathsLockers)._insides:
			check(not is_instance_valid(inside), "a shut locker keeps its things")
	# By hand: number 5's sandwich, eaten.
	var low := _prop("BathsLockers1") as GymBathsLockers
	await _stand(low, Vector3(-0.5, 0, 1.2))
	await use(low._handles[4], "locker 5")
	await get_tree().create_timer(0.7).timeout
	var sandwich := _find(low, "Take sandwich")
	await use(sandwich, "the sandwich")
	check(_held() != null and _held().title == "Sandwich", "no sandwich in hand")
	for bite: int in 3:
		_held().on_use.call(game.player)
	check(_held() == null, "the sandwich should be eaten")
	low.open(4, false)
	await get_tree().create_timer(0.6).timeout
	low.open(4, true)
	check(low.capture().taken.has("5:0"), "the sandwich came back")
	low.restore(low.capture())
	check(low.is_open[4], "an open locker should be remembered")


func test_gym_baths_combinations() -> void:
	await _go()
	for number: int in [9, 40, 88]:
		var bank := _prop("BathsLockers%d" % (number - (number - 1) % 8)) as GymBathsLockers
		var i := (number - 1) % 8
		var dial := bank._dials[i]
		check(not bank._handles[i].enabled, "%d should be locked" % number)
		await _stand(bank, Vector3(bank.corner(i).x + 0.1, 0, 1.1))
		dial.station.use(game.player)
		await get_tree().process_frame
		dial.pull()
		check(not bank.is_open[i], "%d opened by itself" % number)
		for leg: int in 3:
			var way := 1 if leg != 1 else -1
			for turn: int in 80:
				dial.turn(way)
				if dial.shown == dial.code[leg]:
					break
		dial.pull()
		check(bank.is_open[i] and bank.solved[i], "%d stayed locked with the right numbers" % number)
		check(game.player.station == null, "still at the lock")
	# The numbers can be found.
	var old := String(GymBaths.data().mirror.old)
	for part: int in GymBaths.data().lockers["9"].combination:
		check(old.contains(str(part)), "the mirror does not give %d" % part)


func test_gym_baths_plunges() -> void:
	await _go()
	for case: Array in [["BathsHot", Vector3(4.6, 0, 0), PI / 2.0, Vector3(0, 0, 0)], ["BathsCold", Vector3(0, 0, 2.0), 0.0, Vector3(0, 0, -1.9)]]:
		var tub := _prop(case[0]) as GymBathsPlunge
		await _stand(tub, case[1])
		game.player.yaw = tub.global_rotation.y + float(case[2])
		Input.action_press(&"forward")
		await wait_until(func() -> bool: return tub._water.swimmer != null and game.player.global_position.y < tub.global_position.y + 0.25, 9.0, "wading into " + String(case[0]))
		Input.action_release(&"forward")
		await physics_frames(20)
		check(not game.player.swimming, "the plunge should be shallow enough to stand in")
		check(not game.player.is_under_water(), "eyes should stay above the water")
		var seat := _find(tub, "Sit in the") as Seat
		check(seat != null and seat.eye().y > tub.global_position.y + tub.surface, "sitting would drown them")
		game.player.yaw += PI
		Input.action_press(&"forward")
		await wait_until(func() -> bool: return is_inf(game.player.water) and game.player.global_position.y < tub.global_position.y + 0.05, 9.0, "walking out of " + String(case[0]))
		Input.action_release(&"forward")
		await physics_frames(5)
	var hot := _prop("BathsHot") as GymBathsPlunge
	await _stand(hot, Vector3(3.05, 0.7, 0.4))
	await use(hot._button, "the jets' button")
	check(hot.jets, "no jets")
	hot.run(false)
	await get_tree().create_timer(2.5).timeout
	check(not hot.is_processing(), "a still tub is doing work")


func test_gym_baths_heat() -> void:
	await _go()
	var sauna := _prop("BathsSauna")
	await _stand(sauna, Vector3(-0.4, 0, 0.6))
	await get_tree().create_timer(0.6).timeout
	check(sauna.inside and sauna.stayed > 0.0, "the clock should start inside")
	var before: float = sauna.heat
	await use(_find(sauna, "Ladle"), "the ladle")
	await wait_until(func() -> bool: return sauna.heat > before, 4.0, "the stones to hiss")
	sauna.stayed = 61.0
	await _stand(sauna, Vector3(-1.0, 0, 3.4))
	await get_tree().create_timer(0.4).timeout
	check(GymClub.best("sauna") >= 60.0, "the stay was not handed in")
	var steam := _prop("BathsSteamRoom")
	await _stand(steam, Vector3(0.9, 0, 1.0))
	await use(_find(steam, "Turn the steam valve"), "the valve")
	equal(steam.valve, 2, "valve")
	for id: String in ["BathsSaunaDoor", "BathsSteamDoor", "BathsStallDoor2"]:
		var door := _prop(id) as Door
		door.open()
		check(door.is_open, id + " stays shut")


func test_gym_baths_mirror() -> void:
	await _go()
	var mirror := _prop("BathsMirror")
	var shower := _prop("BathsShower2")
	await _stand(shower, Vector3(0, 0, 1.0))
	for i: int in 4:
		var tap := _find(_prop("BathsShower%d" % (i + 1)), "Turn on")
		tap.use(game.player)
	await _stand(mirror, Vector3(0, -1.62, 1.2))
	await wait_until(func() -> bool: return mirror.fog > 0.9, 9.0, "the mirror to fog")
	var station := _find(mirror, "Write on") as PropStation
	station.use(game.player)
	for i: int in 30:
		mirror.touch(Vector2(60 + i * 4, 70 + (i % 5) * 6))
	check(mirror.ink > 12, "nothing written")
	station.leave()
	game.player.yaw += PI
	game.player.place(Vector3(-10, game.player.global_position.y, -4), 0.0)
	await wait_until(func() -> bool: return not mirror._word.text.is_empty(), 9.0, "an answer")
	for i: int in 4:
		_find(_prop("BathsShower%d" % (i + 1)), "Turn off").use(game.player)


func test_gym_baths_unseen() -> void:
	await _go()
	var prints := _prop("BathsFootprints")
	prints._next = 0.0
	prints._watch.wait_time = 0.02
	prints._watch.start()
	await wait_until(func() -> bool: return prints.made > 10, 5.0, "footprints")
	# Watched, they stop.
	prints._watch.stop()
	var ahead: Vector3 = prints.to_global(prints._spots[prints.made].origin)
	game.player.place(ahead + Vector3(0, 0.02, -0.9))
	await look_at_point(ahead)
	var made: int = prints.made
	prints._watch.start()
	await get_tree().create_timer(0.2).timeout
	check(prints.made == made, "footprints made in front of the player")
	# The puddle can be mopped, and comes back.
	var puddle := _prop("BathsPuddle")
	game.player.place(puddle.global_position + Vector3(1.2, 0.02, 0))
	await look_at_point(puddle.global_position)
	get_tree().call_group(GymBaths.WET, &"mopped", puddle.global_position)
	check(not puddle.fresh, "not mopped")
	await get_tree().create_timer(2.6).timeout
	check(not puddle.fresh, "it came back while watched")
	game.player.yaw += PI
	await wait_until(func() -> bool: return puddle.fresh, 6.0, "the puddle to return")


func test_gym_baths_small_things() -> void:
	await _go()
	var player := game.player
	for case: Array in [
		["BathsTowelsA", "Take a towel", Vector3(0, 0, 1.0)], ["BathsCombs", "Take a comb", Vector3(0, -0.85, 0.95)],
		["BathsVending", "Turn the knob: mints", Vector3(0, 0, 1.0)], ["BathsLostBox", "Look through the box", Vector3(0, 0, 1.0)],
		["BathsHairDryerB", "Take the hair dryer", Vector3(0, -0.85, 0.95)], ["BathsMop", "Use mop", Vector3(0.9, 0, 0.3)],
	]:
		var prop := _prop(case[0])
		await _stand(prop, case[2])
		await use(_find(prop, case[1]), case[1])
		await get_tree().create_timer(1.0).timeout
		check(_held() != null, "%s gave nothing" % case[0])
		if _held() != null:
			_held().on_use.call(player)
			await get_tree().process_frame
			Hands.of(player).discard()
	# A towel thrown from across the aisle.
	var hamper := _prop("BathsHamper")
	await _stand(hamper, Vector3(-1.8, 0, 2.1))
	await look_at_point(hamper.global_position + Vector3.UP * 0.95)
	Hands.of(player).take((_prop("BathsTowelsA") as Node).call(&"towel"))
	await get_tree().process_frame
	await get_tree().process_frame
	_held().on_use.call(player)
	await get_tree().create_timer(1.2).timeout
	equal(hamper.baskets, 1, "towels landed")
	for case: Array in [["BathsScale", "Step on"], ["BathsPhone", "Pick up"], ["BathsTable", "Lie down"]]:
		var station := _find(_prop(case[0]), case[1]) as PropStation
		station.use(player)
		check(player.station == station, "cannot use " + String(case[0]))
		if case[0] == "BathsPhone":
			_prop("BathsPhone").call(&"ring", 0)
			await wait_until(func() -> bool: return Captions.showing(self).contains("Otis"), 5.0, "the front desk")
		await get_tree().create_timer(0.6).timeout
		station.leave()
	var fountain := _prop("BathsFountain")
	await _stand(fountain, Vector3(0, 0, 1.0))
	await use(_find(fountain, "Drink"), "the fountain")
