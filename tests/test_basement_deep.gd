extends TestSuite
## The waterworks and the footings: the boat, the lock, the engine, the lamps and
## everything else that can be used, and the way back out of it.

const STEP := 1.0 / 60.0

var waters: DeepWaters
var boat: DeepBoat


func test_basement_deep_rowing() -> void:
	await _arrive()
	await _board()
	var from := boat.at
	Input.action_press(&"forward")
	await physics_frames(300)
	Input.action_release(&"forward")
	check(boat.at.distance_to(from) > 3.0, "rowed only %.1f m" % boat.at.distance_to(from))
	check(boat.moored.is_empty(), "still tied up")
	check(game.player.global_position.distance_to(boat.global_position) < 1.0, "the player stayed behind")
	var heading := boat.heading
	Input.action_press(&"right")
	await physics_frames(120)
	Input.action_release(&"right")
	check(angle_difference(heading, boat.heading) < -0.3, "did not turn right")
	var before := boat.at
	await physics_frames(30)
	check(boat.at.distance_to(before) > 0.05, "no drift")
	await _leave()
	_check_ashore("the canal")
	# Saved in the middle of rowing, it goes on beside the boat.
	boat._moor_at("quay")
	await _board()
	Input.action_press(&"forward")
	await physics_frames(200)
	Input.action_release(&"forward")
	var where := boat.at
	await _again()
	check(boat.at.distance_to(where) < 1.5, "the boat went from %s to %s" % [where, boat.at])
	await physics_frames(20)
	equal(game.player.station, null, "still in the boat")
	_check_ashore("the save")


## Round every stretch of water, steering the way a person would.
func test_basement_deep_boat_goes_everywhere() -> void:
	await _arrive()
	boat.moored = ""
	waters.gates.sluice = true
	_sail([[12, 12], [30, 12], [41.8, 11.6], [41.8, 5], [41, -1.5], [34, -8], [25, -17.5], [24.6, -22.2], [15, -22.2], [-10, -22.2], [-18.2, -21.8], [-18.2, -14], [-18.2, 0], [-18.2, 11.5], [-30, 12.2], [-44, 12], [-45.2, 5], [-45.2, -16], [-44.5, -22], [-25, -22.2], [-18.2, -20], [-18.2, 11], [-10, 12]])
	# Under the low arch, which stops anyone sitting up.
	_sail([[-26, 12], [-30.5, 12.4]])
	waters.gates.low_arch = false
	waters.gates.low_arch_far = false
	check(not _try_sail([-30.5, 22], 12.0), "went through the arch sitting up")
	waters.gates.low_arch = true
	waters.gates.low_arch_far = true
	_sail([[-30.5, 14], [-30.5, 22], [-34, 26], [-28, 23], [-30.5, 21], [-30.5, 12.5], [-10, 12], [5, 12.4], [10.7, 14], [10.7, 18]])


func test_basement_deep_stepping_out_is_safe() -> void:
	await _arrive()
	var tried := 0
	for area: Dictionary in DeepWaters.data().waters:
		if area.id in ["spill", "lock_foot"]:
			continue
		var rect: Array = area.rect
		for i: int in 5:
			for j: int in 5:
				var at := Vector2(lerpf(rect[0] + 0.7, rect[2] - 0.7, i / 4.0), lerpf(rect[1] + 0.7, rect[3] - 0.7, j / 4.0))
				if waters.push(at, 0.55) != Vector2.ZERO:
					continue
				boat.moored = ""
				boat.at = at
				boat._high = waters.level_at(at)
				boat._place()
				game.player.place(waters.to_global(Vector3(0, 0, 4)))
				await physics_frames(2)
				boat.set_ashore(game.player)
				tried += 1
				await physics_frames(2)
				_check_ashore("%s of %s" % [at, area.id])
	check(tried > 100, "only %d places" % tried)


func test_basement_deep_mooring_and_calling() -> void:
	await _arrive()
	boat._moor_at("quay")
	await _board()
	boat.at = Vector2(39, -21.8)
	boat.speed = Vector2.ZERO
	await physics_frames(5)
	equal(boat.landing_near(), "far", "the landing near by")
	await press(&"interact")
	await wait_until(func() -> bool: return game.player.station == null, 5.0, "tying up")
	await physics_frames(5)
	await physics_frames(35)
	equal(boat.moored, "far", "tied up at")
	_check_ashore("the far landing")
	check(game.player.global_position.z < waters.global_position.z - 24.0, "not on the landing")
	for place: Dictionary in DeepWaters.data().landings:
		var post := game.floors.floor_root.get_node("Generated/Props/Mooring" + String(place.id).to_pascal_case()) as DeepMooring
		if boat.moored == place.id:
			continue
		var bell := _handle(post, "Ring")
		await _stand_by(bell)
		await use(bell, "the bell at " + String(place.id))
		game.player.yaw += PI
		if not await wait_until(func() -> bool:
			game.player.yaw = _away_from(boat.global_position, waters.to_global(Vector3(place.at[0], 0, place.at[1])))
			return boat.moored == place.id, 8.0, "the boat at " + String(place.id)):
			continue
		check(not is_nan(waters.level_at(boat.at)), "%s: the boat lies on dry land" % place.id)
		equal(waters.push(boat.at, 0.5).length() < 0.05, true, "%s: the boat is in the bank" % place.id)
		await _board()
		await _leave()
		_check_ashore("the landing " + String(place.id))


func test_basement_deep_wading_out() -> void:
	await _arrive()
	for spot: Array in [[0, 12, 0, 4], [-45, -5, -90, 4], [30, -5, 90, 14], [-18, 0, -90, 4], [30, 28, 180, 7], [-30, 24, 180, 7], [10.7, 19, -90, 4], [36.5, 20, 180, 14], [0, -22.5, 180, 5]]:
		var player := game.player
		var level := waters.level_at(Vector2(spot[0], spot[1]))
		player.place(waters.to_global(Vector3(spot[0], level - 0.55, spot[1])), deg_to_rad(spot[2]), 0.0)
		await physics_frames(4)
		Input.action_press(&"forward")
		var out: Callable = func() -> bool:
			return waters.to_local(player.global_position).y > level + 0.25 and not player.frozen
		await wait_until(out, spot[3] * 1.6 + 4.0, "climbing out at %s" % [spot])
		Input.action_release(&"forward")
		await physics_frames(3)
	check(not game.player.frozen, "the player is stuck")


func test_basement_deep_lock_carries_the_boat() -> void:
	await _arrive()
	var lock := _prop("Lock") as DeepLock
	boat.moored = ""
	_sail_from(Vector2(23.6, 12), [[23.6, 14.6], [23.6, 19.4]], 0.0)
	boat.at = Vector2(23.6, 19.4)
	boat.heading = PI
	boat.speed = Vector2.ZERO
	var handle := lock.find_children("*", "Interactable", true, false).filter(func(one: Node3D) -> bool: return one.position.x > 1.9)[0] as Interactable
	await _stand_by(handle)
	await use(handle, "the windlass")
	check(lock.busy, "the lock does nothing")
	await wait_until(func() -> bool: return not lock.busy, 25.0, "the lock to empty")
	check(absf(waters.lock_level - DeepWaters.LOW) < 0.01, "the water stands at %s" % waters.lock_level)
	await physics_frames(60)
	check(absf(boat._high - DeepWaters.LOW) < 0.1, "the boat hangs at %s" % boat._high)
	check(waters.gates.lock_low and not waters.gates.lock_top, "the wrong gates are open")
	_sail([[23.6, 26], [30, 28], [36.5, 26], [36.5, 20], [36.5, 27], [40, 27]])
	# Empty is remembered, and so is the boat below.
	await _again()
	lock = _prop("Lock") as DeepLock
	check(not lock.full, "the lock forgot")
	check(absf(boat._high - DeepWaters.LOW) < 0.1, "the boat came back at %s" % boat._high)


func test_basement_deep_sluice_opens_the_way() -> void:
	await _arrive()
	var sluice := _prop("Sluice") as DeepSluice
	boat.moored = ""
	boat.at = Vector2(-18.2, -3)
	check(not _try_sail([-18.2, -13], 12.0), "went through a closed sluice")
	var wheel := _handle(sluice, "Raise")
	await _stand_by(wheel)
	await use(wheel, "the wheel")
	await wait_until(func() -> bool: return waters.gates.sluice, 9.0, "the sluice")
	check(_try_sail([-18.2, -13], 25.0), "could not get through the open sluice")
	await _again()
	check((_prop("Sluice") as DeepSluice).open and waters.gates.sluice, "the sluice forgot")


func test_basement_deep_lamps_stay_lit() -> void:
	await _arrive()
	var lamp := _prop("LanternQuay") as DeepLantern
	var light := _handle(lamp, "Light")
	await _stand_by(light)
	await use(light, "a lamp")
	check(not lamp.lit, "lit without a match")
	await _take_matches()
	await _stand_by(light)
	await use(light, "a lamp")
	check(lamp.lit, "the lamp is out")
	# Oil doesn't mind.
	var burning := game.floors.floor_root.get_node(^"Generated/Lights").get_child(0) as Light3D
	var before := burning.light_energy
	Basement.of(game.floors.floor_root).set_power(false)
	await settle()
	equal(burning.light_energy, before, "an oil lamp in a power cut")
	Basement.of(game.floors.floor_root).set_power(true)
	await _again()
	check((_prop("LanternQuay") as DeepLantern).lit, "the lamp went out")


func test_basement_deep_engine() -> void:
	await _arrive()
	var engine := _prop("Engine") as DeepEngine
	var coal := _handle(engine, "Shovel")
	await _stand_by(coal)
	for i: int in 3:
		await use(coal, "the coal")
	equal(engine.coal, 3, "coal")
	await _take_matches()
	var fire := _handle(engine, "Light the fire")
	await _stand_by(fire)
	await use(fire, "the firebox")
	check(engine.burning, "no fire")
	await wait_until(func() -> bool: return engine.steam > 0.65, 12.0, "steam")
	var valve := _handle(engine, "Open the steam")
	await _stand_by(valve)
	await use(valve, "the valve")
	check(engine.open and waters.engine_running, "the valve is shut")
	var angle := engine._angle
	await physics_frames(180)
	check(engine.turning > 0.3 and engine._angle != angle, "the beam stands still")
	await _again()
	check((_prop("Engine") as DeepEngine).open and waters.engine_running, "the engine stopped")


func test_basement_deep_fishing_and_sounding() -> void:
	await _arrive()
	var fishing := _prop("Fishing") as DeepFishing
	await _stand_by(fishing.station_here)
	await use(fishing.station_here, "the rod")
	await physics_frames(35)
	await press(&"fire")
	equal(fishing.state_now, "waiting", "after a cast")
	fishing._until = 0.1
	await wait_until(func() -> bool: return fishing.state_now == "biting", 2.0, "a bite")
	await press(&"fire")
	equal(fishing.caught, 1, "catches")
	await _leave()
	var sounding := _prop("Sounding") as DeepSounding
	await _stand_by(sounding.station_here)
	await use(sounding.station_here, "the line")
	await physics_frames(35)
	for i: int in 2:
		sounding.bottom = 12.0 + i
		Input.action_press(&"fire")
		await wait_until(func() -> bool: return sounding._touched, 6.0, "the bottom")
		Input.action_release(&"fire")
		await wait_until(func() -> bool: return sounding.depth == 0.0, 6.0, "the line to come up")
	equal(sounding.readings.size(), 2, "soundings")
	for i: int in 30:
		var next := sounding._new_bottom()
		check(not sounding.readings.has(next), "the same depth twice")
	await _leave()
	await _again()
	equal((_prop("Fishing") as DeepFishing).caught, 1, "catches afterwards")
	equal((_prop("Sounding") as DeepSounding).readings.size(), 2, "soundings afterwards")


func test_basement_deep_cistern_things() -> void:
	await _arrive()
	var pebbles := _prop("Pebbles") as DeepPebbles
	var heap := _handle(pebbles, "Take a flat")
	await _stand_by(heap)
	await use(heap, "the stones")
	check(Hands.has(pebbles, DeepPebbles.ID), "no stone")
	game.player.yaw = -PI / 2.0
	game.player.pitch = -0.12
	await settle()
	await press(&"use_item") if InputMap.has_action(&"use_item") else pebbles._throw(game.player)
	if Hands.has(pebbles, DeepPebbles.ID):
		pebbles._throw(game.player)
	await wait_until(func() -> bool: return pebbles.best > 0, 8.0, "a skip")
	check(pebbles.best >= 2, "only %d skips from a good throw" % pebbles.best)
	pebbles.landed(0)
	check(Captions.showing(pebbles).contains("flatter"), "a stone that sank gives no advice: " + Captions.showing(pebbles))
	var echo := _prop("Echo") as DeepEcho
	var call_out := _handle(echo, "Call")
	await _stand_by(call_out)
	await use(call_out, "the echo")
	equal(echo.calls, 1, "calls")
	var bell := _prop("Bell") as DeepBell
	var chain := _handle(bell, "Ring")
	await _stand_by(chain)
	await use(chain, "the chain")
	equal(bell.rung, 1, "rings")
	var thing := _prop("Thing") as DeepThing
	await physics_frames(300)
	check(thing.passing <= 0.0, "the bell calls the fish")
	thing.pass_by()
	check(thing.passing > 0.0, "the fish never swims")
	await _again()
	equal((_prop("Bell") as DeepBell).rung, 1, "rings afterwards")
	check((_prop("Pebbles") as DeepPebbles).best > 0, "the best throw is forgotten")


func test_basement_deep_small_things() -> void:
	await _arrive()
	var well := _prop("CoinWell") as DeepCoinWell
	var rim := _handle(well, "Drop")
	await _stand_by(rim)
	await use(rim, "the well")
	equal(well.dropped, 1, "coins")
	var chalk := _prop("Chalk") as DeepChalk
	var stick := _handle(chalk, "Take some")
	await _stand_by(stick)
	await use(stick, "the chalk")
	check(Hands.has(chalk, DeepChalk.ID), "no chalk")
	for i: int in 4:
		chalk.mark(game.player)
	equal(chalk.marks.size(), 4, "marks")
	Hands.of(game.player).discard()
	var bottle := _prop("Bottle1") as DeepBottle
	var cork := _handle(bottle, "Fish out")
	await _stand_by(cork)
	await use(cork, "the bottle")
	check(bottle.taken, "the bottle still floats")
	var knock := _handle(_prop("Glass"), "Knock")
	await _stand_by(knock)
	await use(knock, "the glass")
	equal((_prop("Glass") as DeepPorthole).knocks, 1, "knocks")
	var map := _prop("Map") as DeepMap
	await _stand_by(map.station_here)
	await use(map.station_here, "the map")
	await physics_frames(35)
	await press(&"right")
	equal(map.page, 1, "the map's page")
	await _leave()
	check(waters.seen.size() > 1, "the map stays empty: %s" % [waters.seen])
	await _again()
	equal((_prop("Chalk") as DeepChalk).marks.size(), 4, "marks afterwards")
	check((_prop("Bottle1") as DeepBottle).taken, "the bottle came back")
	check(waters.seen.size() > 1, "the map was wiped")


func test_basement_deep_patching_the_boat() -> void:
	await _arrive()
	await _take_matches()
	var patch := _prop("Patch") as DeepPatch
	var hull := patch._handles[0]
	var pot := patch._handles[1]
	await _stand_by(hull)
	for i: int in 10:
		await use(hull, "the hull")
	equal(patch.step, 2, "after scraping and packing")
	await _stand_by(pot)
	await use(pot, "the pot")
	equal(patch.step, 3, "after lighting the fire")
	await wait_until(func() -> bool: return patch.hot >= 1.0, 8.0, "hot pitch")
	await _stand_by(hull)
	for i: int in 4:
		await use(hull, "the seam")
	equal(patch.step, DeepPatch.DONE, "at the end")
	await _again()
	equal((_prop("Patch") as DeepPatch).step, DeepPatch.DONE, "afterwards")


func test_basement_deep_digging() -> void:
	await _arrive(-9)
	var kit := _handle(_prop("Kit"), "Take")
	await _stand_by(kit)
	await use(kit, "the trowel")
	var table := _prop("Finds") as DeepTable
	var count := 0
	for find: String in DeepFinds.ALL:
		var dig := _prop("Dig" + find.to_pascal_case()) as DeepDig
		var square := _handle(dig, "")
		if not Hands.has(dig, DeepKit.ID):
			await wait_until(func() -> bool: return (_prop("Kit") as DeepKit)._shown.visible, 3.0, "another trowel")
			await _stand_by(kit)
			await use(kit, "the trowel again")
		await _stand_by(square)
		for i: int in 4:
			await use(square, "the square of the " + find)
		equal(dig.step, DeepDig.DONE, "the square of the " + find)
		var label := table._handles[find] as Interactable
		await _stand_by(label)
		await use(label, "the label of the " + find)
		count += 1
		equal(table.laid.size(), count, "finds on the table")
	await _again()
	equal((_prop("Finds") as DeepTable).laid.size(), 6, "finds afterwards")


func test_basement_deep_cornerstones_are_rubbed_clean() -> void:
	await _arrive(-9)
	equal(DeepCornerstone.YEARS.size(), DeepCornerstone.ALL, "letters cut")
	for year: String in DeepChamber.YEARS:
		check(year in DeepCornerstone.YEARS, "no letters for " + year)
	var stone := _prop("Stone2091") as DeepCornerstone
	check(stone._lime.visible and not stone._crumbs.visible, "the stone is clean at first")
	var face := _handle(stone, "Rub the stone clean")
	await _stand_by(face)
	await use(face, "the stone")
	check(stone.clean and stone._lime.visible, "the lime went at once")
	check(stone._rubbing.is_running(), "nothing is rubbed")
	equal(waters.count("stone:"), 1, "stones read")
	await wait_until(func() -> bool: return not stone._lime.visible, 6.0, "the lime to come off")
	check(stone._crumbs.visible, "no crumbs are left")
	equal(face.prompt, "Read the cornerstone", "the prompt")
	stone.restore({"clean": false})
	check(stone._lime.visible and not stone._crumbs.visible, "the lime didn't come back")


func test_basement_deep_cornerstones_open_the_chamber() -> void:
	await _arrive(-9)
	var chamber := _prop("ChamberDoorway") as DeepChamber
	for year: String in DeepChamber.YEARS:
		var stone := _prop("Stone" + year) as DeepCornerstone
		var face := _handle(stone, "")
		await _stand_by(face)
		await use(face, "the stone of " + year)
		check(stone.clean, "the stone of %s is dirty" % year)
	equal(waters.count("stone:"), 6, "stones read")
	# Down the last stair on foot, and in front of the doorway.
	var player := game.player
	var ground := chamber.global_position.y
	player.place(Vector3(13.6, ground + 6.03, 17.1), PI / 2.0, 0.0)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return player.global_position.x < 1.0, 12.0, "the foot of the stair")
	Input.action_release(&"forward")
	check(absf(player.global_position.y - ground) < 0.3, "fell past the chamber's floor")
	player.place(Vector3(0, ground + 0.05, 5.0), 0.0, 0.0)
	await wait_until(func() -> bool: return chamber.open, 3.0, "the doorway")
	await physics_frames(320)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return player.global_position.z < 0.35, 8.0, "walking in")
	Input.action_release(&"forward")
	await use(_handle(chamber, "Press the worn"), "the worn button")
	check(not chamber.riding, "it left for the day it is in")
	await _ride(chamber, "1609")
	equal(chamber.rides, 1, "rides")
	player.yaw = 0.0
	Input.action_press(&"back")
	await wait_until(func() -> bool: return player.global_position.z > 3.0, 8.0, "walking out")
	Input.action_release(&"back")
	# A save down there comes back to it.
	var where := player.global_position
	await _again()
	await physics_frames(20)
	check(game.player.global_position.distance_to(where) < 0.5, "came back at %s, not %s" % [game.player.global_position, where])
	chamber = _prop("ChamberDoorway") as DeepChamber
	check(chamber.open, "the doorway closed")
	equal(chamber.year, "1609", "the year in the windows")
	await wait_for_work(func() -> bool: return _view(chamber) != null, 30.0, "the pictures after a save")


func test_basement_deep_every_year_leaves_something() -> void:
	var chamber := await _open_chamber()
	var player := game.player
	for year: String in DeepChamber.YEARS:
		player.place(chamber.global_position + Vector3(0, 0.05, 0.1), -PI / 2.0, 0.0)
		await _ride(chamber, year)
		check(_view(chamber) != null and _view(chamber).resource_path.contains(year), "the windows don't show " + year)
		check(chamber._things.has(year), "%s left nothing" % year)
		equal(chamber._tower.visible, year == "2091", "the tower, after " + year)
	equal(chamber.been.size(), 6, "years visited")
	# The worn button is the way back to today.
	player.place(chamber.global_position + Vector3(0, 0.05, 0.1), -PI / 2.0, 0.0)
	await _ride(chamber, "")
	check(_view(chamber) == null, "a year's picture is still held")
	# Turned, the tower runs through them all and comes back.
	var tower := _handle(chamber, "Turn")
	await _stand_by(tower)
	await use(tower, "the tower")
	var seen: Array[String] = []
	await wait_until(func() -> bool:
		if chamber.year not in seen:
			seen.append(chamber.year)
		return not chamber.running, 90.0, "the years to pass")
	equal(seen.size(), 7, "years that passed")
	equal(chamber.year, "", "the year afterwards")
	await _again()
	chamber = _prop("ChamberDoorway") as DeepChamber
	equal(chamber.been.size(), 6, "years after a save")
	check(chamber._tower.visible, "the tower is gone")


func test_basement_deep_leaving_the_cab_stops_the_ride() -> void:
	var chamber := await _open_chamber()
	game.player.place(chamber.global_position + Vector3(0, 0.05, 0.1), -PI / 2.0, 0.0)
	await use(_handle(chamber, "Press 1791"), "a button")
	game.player.place(chamber.global_position + Vector3(0, 0.05, 4.0), 0.0, 0.0)
	await wait_until(func() -> bool: return not chamber.riding, 12.0, "the slab to open again")
	equal(chamber.rides, 0, "rides")
	equal(chamber.year, "", "the year")
	check(chamber._slab.position.y < 0.0, "the slab stayed shut")


func test_basement_deep_keepsakes_can_be_carried() -> void:
	var chamber := await _open_chamber()
	chamber.been.assign(DeepChamber.YEARS)
	chamber._show()
	for year: String in DeepChamber.YEARS:
		var place := chamber._places[year]
		await _stand_by(place)
		await use(place, "what %s left" % year)
		check(Hands.has(chamber, "deep_" + year), "%s left nothing to take" % year)
		var thing := Hands.carried(chamber) as DeepKeepsake
		if thing.on_use.is_valid():
			thing.on_use.call(game.player)
			await physics_frames(40)
			if year == "1791":
				check(game.player.camera.fov < 25.0, "the spyglass shows nothing larger")
				thing.on_use.call(game.player)
				await physics_frames(40)
				check(game.player.camera.fov > 50.0, "the spyglass stays at the eye")
		await use(place, "the place of " + year)
		check(chamber._things.has(year) and not Hands.has(chamber, "deep_" + year), "%s can't be put back" % year)


func test_basement_deep_an_old_save_of_the_chamber() -> void:
	var chamber := await _open_chamber()
	chamber.restore({"open": true, "dawn": true, "rides": 3.0})
	equal(chamber.rides, 3, "rides")
	equal(chamber.year, "", "the year")
	check(chamber.open and chamber.been.is_empty(), "an old save came back wrong")


# ---- Helpers

## The chamber with its slab down, and the stones read.
func _open_chamber() -> DeepChamber:
	await _arrive(-9)
	for year: String in DeepChamber.YEARS:
		waters.done["stone:" + year] = true
	var chamber := _prop("ChamberDoorway") as DeepChamber
	chamber.open = true
	chamber._show()
	game.player.place(chamber.global_position + Vector3(0, 0.05, 5.0), 0.0, 0.0)
	await physics_frames(5)
	return chamber


func _ride(chamber: DeepChamber, year: String) -> void:
	await use(_handle(chamber, "Press the worn" if year.is_empty() else "Press " + year), "the button of " + year)
	check(chamber.riding, "nothing moves")
	await wait_for_work(func() -> bool: return not chamber.riding, 90.0, "the ride to " + year)
	equal(chamber.year, year, "the year")


func _view(chamber: DeepChamber) -> Texture2D:
	return chamber._panes.get_shader_parameter(&"view_far") as Texture2D


func _arrive(level := -8) -> void:
	await start_on(level)
	_find()


func _find() -> void:
	waters = _prop("Waters") as DeepWaters
	boat = _prop("Boat") as DeepBoat


func _again() -> void:
	game.store()
	Save.reset()
	await start_game(false)
	await physics_frames(6)
	_find()


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node("Generated/Props/" + id) as Prop


func _handle(prop: Node, start: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if not node is ActivityStation and (node as Interactable).prompt.begins_with(start):
			return node as Interactable
	check(false, "%s has nothing to '%s'" % [prop.name, start])
	return null


## Stands wherever near a thing a person can stand and see it.
func _stand_by(thing: Interactable) -> void:
	var at := thing.global_position
	var space := game.get_world_3d().direct_space_state
	for far: float in [1.0, 1.3, 0.8, 1.6, 1.9]:
		for i: int in 16:
			var turn := thing.global_rotation.y + (i + 1) / 2 * TAU / 16.0 * (1 if i % 2 == 0 else -1)
			var spot := at + Vector3(sin(turn), 0, cos(turn)) * far
			for high: float in [0.4, 1.6]: # A lamp overhead leaves room for the ground below it.
				var down := PhysicsRayQueryParameters3D.create(spot + Vector3.UP * high, spot + Vector3.DOWN * 2.4, 1)
				var hit := space.intersect_ray(down)
				if hit.is_empty() or (hit.normal as Vector3).y < 0.9 or not waters.stands(hit.position):
					continue
				var eye: Vector3 = hit.position + Vector3.UP * (Player.STAND_HEIGHT - Player.EYE_BELOW_TOP)
				if eye.distance_to(at) > Player.REACH:
					continue
				var see := PhysicsRayQueryParameters3D.create(eye, eye + (at - eye) * 1.05, 1 | Interactable.LAYER)
				see.collide_with_areas = true
				if space.intersect_ray(see).get("collider") == thing:
					game.player.place(hit.position + Vector3.UP * 0.02)
					await physics_frames(3)
					return
	check(false, "nowhere to stand by %s of %s" % [thing.prompt, thing.get_parent().name])


func _take_matches() -> void:
	var tin := _handle(_prop("Matches0"), "Take")
	await _stand_by(tin)
	await use(tin, "the matches")
	check(Hands.has(tin, DeepMatches.ID), "no matches")


func _board() -> void:
	var out: Array = waters.landing(boat.moored).out
	var spot := boat._ground(Vector2(out[0], out[1]))
	check(spot.is_finite(), "nowhere to stand at " + boat.moored)
	game.player.place(spot + Vector3.UP * 0.02)
	await physics_frames(3)
	var middle := boat.helm.global_position
	var near := spot - middle
	near.y = 0.0
	await look_at_point(middle + near.normalized() * 0.55 + Vector3.UP * 0.2) # Its near side.
	equal(game.player.target, boat.helm, "looking at the boat at " + boat.moored)
	await press(&"interact")
	check(boat.in_use(), "not in the boat")
	await physics_frames(35)


func _leave() -> void:
	await press(&"leave")
	await wait_until(func() -> bool: return game.player.station == null, 3.0, "getting up")
	await physics_frames(30)


func _check_ashore(what: String) -> void:
	var player := game.player
	equal(player.collision_mask, 1, what + ": what the player bumps into")
	check(waters.stands(player.global_position + Vector3.UP * 0.03), "%s: the player is inside something at %s" % [what, waters.to_local(player.global_position)])
	var low := waters.to_local(player.global_position).y
	check(low > -3.8 and low < 1.6, "%s: the player is at height %.2f" % [what, low])


## A way to face with both points behind.
func _away_from(one: Vector3, other: Vector3) -> float:
	var eye := game.player.global_position
	var way := ((one - eye) * Vector3(1, 0, 1)).normalized() * 0.4 + ((other - eye) * Vector3(1, 0, 1)).normalized()
	return atan2(way.x, way.z)


func _sail_from(at: Vector2, points: Array, heading: float) -> void:
	boat.at = at
	boat.heading = heading
	boat.speed = Vector2.ZERO
	_sail(points)


func _sail(points: Array) -> void:
	for point: Array in points:
		if not _try_sail(point, 60.0):
			check(false, "the boat is stuck at %s on the way to %s" % [boat.at, point])
			return


## Rows at once, without waiting for the clock.
func _try_sail(point: Array, seconds: float) -> bool:
	var to := Vector2(point[0], point[1])
	for i: int in int(seconds / STEP):
		var way := to - boat.at
		if way.length() < 1.3:
			return true
		var off := angle_difference(boat.heading, atan2(-way.x, -way.y))
		boat._row(Vector2(clampf(-off * 1.6, -1, 1), -clampf(cos(off) * 1.2 - 0.2, 0, 1)), 1.0, STEP)
		boat._glide(STEP)
		if is_nan(waters.level_at(boat.at)):
			check(false, "the boat left the water at %s" % boat.at)
			return false
	return false


func test_basement_deep_openings_are_clear() -> void:
	# Pillars of the vaults once stood in the arches, one of them at the foot of a bridge.
	await _arrive()
	var space := game.player.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var body := CylinderShape3D.new()
	body.radius = 0.3
	body.height = 0.5
	query.shape = body
	query.collision_mask = 1
	var found := 0
	for portal: Node3D in game.floors.floor_root.get_node(^"Generated/Props").get_children():
		if not portal.scene_file_path.contains("/deep_portal_"):
			continue
		found += 1
		for lane: float in [-0.4, 0.0, 0.4]:
			for depth: float in [-0.45, 0.0, 0.45]:
				query.transform.origin = portal.to_global(Vector3(lane, 1.75, depth))
				for hit: Dictionary in space.intersect_shape(query, 8):
					var thing := hit.collider as Node
					check(not (thing.scene_file_path + thing.get_parent().scene_file_path).contains("/deep_vault_"), "%s stands in %s" % [thing.name, portal.name])
	check(found >= 25, "only %d arches found" % found)
