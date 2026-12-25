extends TestSuite
## The old operating theater of Hale Memorial, used the way a player would.

const LEVEL := 39


func test_hospital_theater_lecture() -> void:
	var player := await _go_to("TheaterPhonograph", Vector3(0, 0, 0.95)) as HospitalTheaterPhonograph
	if player == null:
		return
	var house := HospitalTheater.of(player)
	var lantern := _prop("TheaterLantern") as HospitalTheaterLantern
	check(house != null and lantern != null, "the theater or its lantern is missing")
	equal(house.lantern, lantern, "the lantern the theater knows")
	await use(_find(player, "Play"), "the needle")
	check(not player.is_playing, "it plays without being wound")
	for i: int in 3:
		await use(_find(player, "Wind"), "the crank")
	equal(player.wound, 3, "turns of the spring")
	await use(_find(player, "Play"), "the needle")
	equal(house.step, "gas", "the lecture after the needle goes down")
	var wheel := _prop("TheaterWheel")
	await _stand(wheel, Vector3(0, 0, 0.8))
	await use(_find(wheel, "Turn down"), "the gas wheel")
	await wait_until(func() -> bool: return house.step == "lime", 30.0, "him to see the gas go down")
	await _stand(lantern, Vector3(0, 0, 1.0))
	var station := lantern.get_node(^"Station") as PropStation
	await use(station, "the lantern")
	equal(game.player.station, station, "the station in use")
	await press(&"interact")
	equal(lantern.state, "gas", "the lantern after lighting it")
	Input.action_press(&"forward")
	await wait_until(lantern.is_white, 6.0, "the lime to glow white")
	Input.action_release(&"forward")
	await wait_until(func() -> bool: return house.step == "plates", 30.0, "the plates")
	for i: int in HospitalTheater.PLATES.size():
		if i > 0:
			lantern.next_plate(1)
			await wait_until(func() -> bool: return lantern.plate == i, 3.0, "plate %d" % i)
		if i == 1:
			await physics_frames(200)
			equal(house.plate_due, 1, "plates shown while it is out of focus")
		lantern.focus = HospitalTheaterLantern.PLATES[i][2]
		await wait_until(func() -> bool: return house.plate_due == i + 1, 40.0, "words for " + HospitalTheater.PLATES[i])
	equal(house.step, "mirror", "the lecture after the plates")
	await press(&"interact")
	check(lantern.is_mirror_up, "the mirror is down")
	await wait_until(func() -> bool: return not house.is_speaking(), 30.0, "him to finish")
	check(not house.is_lit, "the glass lit too early")
	# Steer until the beam finds the moon, as the keys do.
	var best := Vector2.ZERO
	var nearest := INF
	for x: int in 61:
		for z: int in 57:
			var place := Vector2(-3.0 + x * 0.1, -2.7 + z * 0.1)
			lantern._aim = place
			var off := lantern._way().angle_to(house.moon_from(lantern.to_global(HospitalTheaterLantern.MIRROR)))
			if off < nearest:
				nearest = off
				best = place
	check(nearest < 0.05, "the mirror cannot reach the moon")
	lantern.aim_at(best)
	await wait_until(func() -> bool: return house.step == "end", 6.0, "the moon to be found")
	check(house.is_lit, "the glass is dark")
	await wait_until(func() -> bool: return house.has_ended, 60.0, "the ending")
	equal(house.given, 1, "lectures given")
	check(Hospital.of(player).remarks().size() > 0, "nothing on the visitor's chart")
	await wait_until(func() -> bool: return not player.is_playing, 60.0, "the needle to lift")
	station.leave()
	await _saves_and_loads([house, lantern])
	check(house.is_lit, "the glass is dark after loading")
	check(lantern.is_mirror_up and lantern.is_white(), "the lantern after loading")
	house.turn_gas(1.0)
	await physics_frames(240)
	check(not house.is_lit, "the glass still shines in the gaslight")
	equal(house.step, "", "the lecture after turning up the gas")


func test_hospital_theater_pit_things() -> void:
	var basin := await _go_to("TheaterWashstand", Vector3(0, 0, 0.8))
	if basin == null:
		return
	await use(_find(basin, "Pour"), "the jug")
	await wait_until(func() -> bool: return basin.water > 0.4 and not basin._busy, 6.0, "the water")
	await use(_find(basin, "Wash"), "the basin")
	var board := _prop("TheaterBoard")
	await _stand(board, Vector3(0, 0, 1.0))
	await use(_find(board, "Wipe"), "the slate")
	await wait_until(func() -> bool: return board.is_blank and not board._busy, 5.0, "a clean slate")
	await use(_find(board, "Take the chalk"), "the chalk")
	await wait_until(func() -> bool: return not board.is_blank and not board._busy, 5.0, "a drawing")
	equal(board.drawing, 1, "the drawing")
	var case := _prop("TheaterTools")
	await _stand(case, Vector3(0, 0, 0.75))
	await use(_find(case, "Open Dr."), "the instrument case")
	await physics_frames(60)
	await use(_find(case, "Lift out"), "the tray")
	check(case.is_tray_out, "the tray is in")
	var table := _prop("TheaterTable")
	await _stand(table, Vector3(0, 0, 1.15))
	await use(_find(table, "Pull out"), "the sawdust box")
	await physics_frames(80)
	await use(_find(table, "Rake"), "the sawdust")
	equal(table.rakes, 1, "times raked")
	var coat := _prop("TheaterCoat")
	await _stand(coat, Vector3(0, -1.75, 0.8))
	await use(_find(coat, "Look in"), "the pockets")
	equal(coat.found, 1, "pockets searched")
	var bones := _prop("TheaterBones")
	await _stand(bones, Vector3(0, 0, 1.0))
	await use(_find(bones, "Open the case"), "the skeleton's door")
	await physics_frames(80)
	await use(_find(bones, "Shake"), "the skeleton's hand")
	var screen := _prop("TheaterScreen")
	(screen as HospitalTheaterScreen).lower(false)
	check(not (screen as HospitalTheaterScreen).is_down, "the screen is down")
	await _saves_and_loads([basin, board, case, table, coat, bones, screen])
	equal(board.drawing, 1, "the drawing after loading")
	check(case.is_tray_out, "the tray after loading")
	check(basin.water > 0.4, "the water after loading")


func test_hospital_theater_museum() -> void:
	var case := await _go_to("TheaterCaseListening", Vector3(0, 0, 0.9))
	if case == null:
		return
	for id: String in ["Listening", "Looking", "Sleeping"]:
		var cabinet := _prop("TheaterCase" + id)
		await _stand(cabinet, Vector3(0, 0, 1.0))
		await use(_find(cabinet, "Open"), "the cabinet " + id)
		await physics_frames(60)
		check(cabinet.is_open, id + " is shut")
		await use(_find(cabinet, "Read about"), "a card in " + id)
	var chest := _prop("TheaterChest")
	await _stand(chest, Vector3(0, 0, 0.95))
	for i: int in 12:
		await physics_frames(30)
		await use(chest._handles[i], "drawer %d" % i)
		check(chest._open[i], "drawer %d is shut" % i)
		await physics_frames(30)
		await use(chest._handles[i], "drawer %d again" % i)
	for kind: String in ["Eye", "Flower", "Heart"]:
		var model := _prop("TheaterModel" + kind)
		await _stand(model, Vector3(0, -0.85, 1.1))
		var station := model.get_node(^"Station") as PropStation
		await use(station, "the paper " + kind)
		for i: int in model._leaves.size():
			await press(&"interact")
			equal(model.opened, i + 1, "leaves open in the " + kind)
			await physics_frames(20)
		await physics_frames(60)
		await press(&"interact")
		await wait_until(func() -> bool: return model.opened == 0, 6.0, "the paper %s to be put back" % kind)
		station.leave()
		await physics_frames(40)
	var moving := _prop("TheaterMoving")
	await _stand(moving, Vector3(0, 0, 0.95))
	var before: String = JSON.stringify(moving.capture())
	await use(_find(moving, "") , "the moving model")
	await physics_frames(200)
	check(JSON.stringify(moving.capture()) != before or game.player.station != null, "the moving model does nothing")
	if game.player.station != null:
		game.player.station.leave()
	await physics_frames(40)
	var box := _prop("TheaterDonate")
	await _stand(box, Vector3(0, 0, 0.9))
	await use(_find(box, "Give"), "the donation box")
	await wait_until(func() -> bool: return box.is_asleep and not box._busy, 10.0, "the tin patient to lie down")
	var book := _prop("TheaterBook")
	await _stand(book, Vector3(0, 0, 0.75))
	await use(_find(book, ""), "the guest book")
	var rope := _prop("TheaterRope")
	await _stand(rope, Vector3(0.7, -3.46, 0.3))
	await use(_find(rope, "Ring"), "the bell rope")
	check(rope._busy, "the bell is silent")
	var painting := _prop("TheaterPortrait")
	await _stand(painting, Vector3(0, -1.62, 1.1))
	await use(_find(painting, "Look at"), "the portrait")
	await _saves_and_loads([case, chest, box, book, moving])
	equal(box.coins, 1, "coins after loading")
	check(case.is_open, "the cabinet after loading")


func test_hospital_theater_gas_and_records() -> void:
	var player := await _go_to("TheaterPhonograph", Vector3(0, 0, 0.95)) as HospitalTheaterPhonograph
	if player == null:
		return
	var house := HospitalTheater.of(player)
	for i: int in [1, 2]:
		player.put_on(i)
		player.wind()
		player.start_playing()
		check(player.is_playing, "record %d does not play" % i)
		if i == 1:
			await wait_until(func() -> bool: return not player.is_playing, 60.0, "Mrs. Hale to finish")
		else:
			player.stop_playing()
	var jet := _prop("TheaterBracketS")
	await _stand(jet, Vector3(0, -1.72, 0.9))
	await use(_find(jet, "Turn off"), "a gas jet")
	check(not jet.burning, "the jet burns")
	house.turn_gas(HospitalTheater.LOW)
	await physics_frames(150)
	check(house.flame < 0.15, "the gas is still up")
	var lantern := _prop("TheaterLantern") as HospitalTheaterLantern
	lantern.light_gas()
	lantern.put_out()
	equal(lantern.state, "cold", "the lantern after putting it out")
	check(house.stir() != Vector3.INF, "nobody coughs")


func test_hospital_theater_rows_and_steps() -> void:
	var rows := await _go_to("TheaterStandings", Vector3(0, 1.36, 6.2))
	if rows == null:
		return
	for side: float in [-1.0, 1.0]:
		var out := Vector3(side, 0, 1).normalized()
		var foot := Vector3(side * 0.7, 0, 0)
		await _stand(rows, foot + out * 5.6 + Vector3.UP * 1.36)
		await _walk(rows, foot + out * 1.6)
		var at := rows.to_local(game.player.global_position)
		check(at.y < 0.15, "the steps do not lead down to the pit, but to %s" % at)
		await _walk(rows, foot + out * 5.6)
		at = rows.to_local(game.player.global_position)
		check(at.y > 1.2, "the steps do not lead up to the gallery, but to %s" % at)
		for row: int in [1, 2, 3]:
			var far := 2.7 + 0.75 * (row - 0.5)
			for turn: float in [-0.5, 0.45]:
				await _stand(rows, foot + out * far + Vector3.UP * (0.3375 * row + 0.05))
				var way := atan2(out.x, out.z) + turn
				await _walk(rows, foot + Vector3(sin(way), 0, cos(way)) * (far + 0.04))
				at = rows.to_local(game.player.global_position)
				check(absf(at.y - 0.3375 * row) < 0.1, "row %d cannot be entered from the steps: %s" % [row, at])
				check(absf(angle_difference(atan2(at.x - foot.x, at.z), way)) < 0.2, "the way into row %d is shut: %s" % [row, at])


## Walks straight toward a point until close to it, or for four seconds.
func _walk(prop: Node3D, to: Vector3) -> void:
	var goal := prop.to_global(to)
	await look_at_point(Vector3(goal.x, game.player.global_position.y + 1.6, goal.z))
	Input.action_press(&"forward")
	for i: int in 240:
		await get_tree().physics_frame
		var left := goal - game.player.global_position
		if Vector2(left.x, left.z).length() < 0.2:
			break
	Input.action_release(&"forward")
	await physics_frames(15)


func _saves_and_loads(props: Array) -> void:
	for prop: Node in props:
		var state: Variant = JSON.parse_string(JSON.stringify(prop.call(&"capture")))
		prop.call(&"restore", state)
		equal(JSON.parse_string(JSON.stringify(prop.call(&"capture"))), state, "%s after loading" % prop.name)
	await physics_frames(2)


## The first thing on a prop whose prompt starts so.
func _find(prop: Node, start: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		var thing := node as Interactable
		if thing.collision_layer != 0 and thing.prompt.begins_with(start):
			return thing
	check(false, "%s has nothing to \"%s\"" % [prop.name, start])
	return null


func _stand(prop: Node3D, at: Vector3) -> void:
	game.player.place(prop.to_global(at) + Vector3.UP * 0.02)
	await settle()


func _go_to(id: String, from: Vector3) -> Node3D:
	await start_game()
	await game.floors.load_floor(LEVEL)
	game.elevator.place_at(LEVEL)
	var found := _prop(id)
	check(found != null, id + " is missing")
	if found == null:
		return null
	await _stand(found, from)
	return found


func _prop(id: String) -> Node3D:
	return game.floors.floor_root.get_node_or_null("Generated/Props/" + id) as Node3D
