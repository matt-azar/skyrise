extends MobySuite
## The Pequod: her helm and compass, bell, log, lamps, sails, and the way over her rail.


func _prop(id: String) -> Prop:
	return await enter(id, 2) as Prop


func test_moby_ship_nobody_falls_in() -> void:
	await _prop("ShipHull")
	# Walk hard at every part of the rail, from inside, and see that it holds.
	for at: Vector2 in [Vector2(-16.2, 7.6), Vector2(-16.2, 11.2), Vector2(-12, 12.4), Vector2(9.0, 12.0), Vector2(11.6, 11.2), Vector2(12.8, 9.4), Vector2(11.6, 7.6), Vector2(9.0, 6.8), Vector2(-5.2, 6.2)]:
		await stand_on(2, at.x, at.y)
		for way: Vector2 in [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)]:
			for i: int in 20:
				game.player.velocity = Vector3(way.x, 0, way.y) * 4.0
				game.player.move_and_slide()
			var y := game.player.global_position.y - Building.elevation(53) - HEIGHTS[2]
			check(absf(y) < 0.12, "at %.2f after walking %s from %s" % [y, way, at])
	await stand_on(2, -8.2, 3.6)
	for i: int in 50: # Over the gangway
		game.player.velocity = Vector3(0, 0, 4.0)
		game.player.move_and_slide()
	check(game.player.global_position.z > 6.0, "the gangway is blocked at z %.1f" % game.player.global_position.z)


func test_moby_ship_helm_and_needle() -> void:
	var helm := await _prop("ShipHelm") as MobyShipHelm
	var card := helm.point_name(helm.reading())
	equal(card, "West", "the turned compass")
	# Make a new needle, as Ahab did.
	await stand(helm, Vector3(2.1, 0, 0.6))
	var look := helm.get_node(^"Binnacle") as PropStation
	await use(look, "the binnacle")
	check(look.in_use(), "the binnacle does not open")
	for i: int in 30:
		if helm.needle_right:
			break
		await get_tree().create_timer(0.7).timeout
		await press(&"fire")
	await wait_until(func() -> bool: return helm.needle_right, 8.0, "the needle to settle")
	equal(helm.point_name(helm.reading()), "East", "the new needle")
	equal(ship().memory.get("ship_needle"), true, "kept in the ship's memory")
	await press(&"leave")
	await get_tree().create_timer(1.0).timeout
	check(game.player.station == null, "still at the binnacle")
	# Then steer.
	await stand(helm, Vector3(1.3, 0, 0.75))
	var steer := helm.get_node(^"Station") as PropStation
	await use(steer, "the tiller")
	check(steer.in_use(), "nobody has the helm")
	# The peg in the card comes to the lubber's line, over the bow, once she is on her course.
	var berth := helm.heading
	helm.heading = helm.wanted()
	helm._turn_card()
	var peg := helm._bowl.global_basis.inverse() * (helm._peg.global_basis * Vector3.FORWARD)
	check(peg.x > 0.98, "on course the peg points %s, and not over the bow" % peg)
	helm.heading = berth
	for i: int in 3000:
		var off := rad_to_deg(angle_difference(deg_to_rad(helm.heading), deg_to_rad(helm.wanted())))
		var action := &"right" if off > 1.0 else &"left"
		if absf(off) > 1.0:
			Input.action_press(action)
		helm._process(1.0 / 30.0)
		Input.action_release(action)
		if ship().has_logged("helm"):
			break
	check(ship().has_logged("helm"), "never held her course: %.0f for %.0f" % [helm.heading, helm.wanted()])
	equal(helm.course, 1, "the next course")
	check(absf(angle_difference(helm._peg.rotation.y, -deg_to_rad(helm.wanted()))) < 0.01, "the peg was not moved to the next course")
	await press(&"leave")
	for i: int in 900:
		helm._process(1.0 / 30.0)
	equal(helm.heading, MobyShipHelm.HEAD, "she comes back to her berth")
	var kept: Dictionary = helm.capture()
	helm.course = 5
	helm.restore(kept)
	equal(helm.course, 1, "the course after restoring")


func test_moby_ship_bell() -> void:
	equal(MobyShipBell.bells_at(0, 5), 8, "midnight")
	equal(MobyShipBell.bells_at(12, 0), 8, "noon")
	equal(MobyShipBell.bells_at(4, 31), 1, "half past four")
	equal(MobyShipBell.bells_at(18, 0), 4, "six in the evening")
	equal(MobyShipBell.bells_at(23, 45), 7, "a quarter to midnight")
	var bell := await _prop("ShipBell") as MobyShipBell
	var heard: Array = []
	ship().news.connect(func(what: StringName, about: Dictionary) -> void: heard.append([what, about.get("bell")]))
	await stand(bell, Vector3(1.2, 0, 0.3))
	await use(bell.find_children("*", "Interactable", true, false)[0] as Interactable, "the bell")
	check(bell.ringing, "the bell does not ring")
	await wait_until(func() -> bool: return not bell.ringing, 12.0, "the last stroke")
	check(bell.struck >= 1 and bell.struck <= 8, "%d strokes" % bell.struck)
	equal(heard, [[&"rang", "ship"]], "the news")


func test_moby_ship_log_and_line() -> void:
	var log := await _prop("ShipLog") as MobyShipLog
	await stand(log, Vector3(0, 0, -1.0))
	var station := log.get_node(^"Station") as PropStation
	await use(station, "the log")
	await get_tree().create_timer(0.3).timeout
	await press(&"fire")
	equal(log.stage, MobyShipLog.Stage.RUNNING, "the log is not out")
	while log.sand < MobyShipLog.GLASS:
		log._process(1.0 / 30.0)
	await press(&"fire")
	equal(log.stage, MobyShipLog.Stage.HAULING, "the line was not nipped")
	check(absf(log.knots - log.speed) < 0.3, "counted %.1f knots of %.1f" % [log.knots, log.speed])
	for i: int in 200:
		log._process(1.0 / 30.0)
	equal(log.stage, MobyShipLog.Stage.STOWED, "hauled in")
	log.heaves = 2 # The third time, it parts.
	log.heave()
	for i: int in 600:
		log._process(1.0 / 30.0)
	equal(log.stage, MobyShipLog.Stage.PARTED, "the old line held")
	await press(&"leave")
	equal(log.stage, MobyShipLog.Stage.STOWED, "the carpenter made no new log")


func test_moby_ship_lamps_pins_and_peleg() -> void:
	var lamp := await _prop("ShipLampRail1") as MobyShipLamp
	await stand_on(2, -6.7, 6.9)
	await use(lamp.find_children("*", "Interactable", true, false)[0] as Interactable, "the gangway lamp")
	check(not lamp.on, "the lamp still burns")
	var kept: Dictionary = lamp.capture()
	lamp.restore({})
	lamp._show(true)
	lamp.restore(kept)
	check(not lamp.on, "the lamp forgot")
	lamp.sway(0.1)
	for i: int in 200:
		lamp._process(1.0 / 30.0)
	check(absf(lamp._swing.rotation.x) > 0.05, "the lamp does not swing")
	var pins := await _prop("ShipPins1")
	await stand_on(2, 7.0, 6.8)
	await use(pins.find_children("*", "Interactable", true, false)[0] as Interactable, "the teeth")
	check("halyard" in Captions.showing(self), "nothing said of the line")
	var wigwam := await enter("ShipWigwam", 2)
	await stand(wigwam, Vector3(1.0, 0, 0))
	await use(wigwam.get_node(^"Seat1") as Interactable, "Captain Peleg's chair")
	check(game.player.seat != null, "not in the chair")
	game.player.stand()


func test_moby_ship_sails_boat_and_something_white() -> void:
	var sails := await _prop("ShipSails") as MobyShipSails
	check(not sails.is_set, "she has sail on at the wharf")
	ship().tell(&"sails", {"set": true})
	await get_tree().create_timer(6.0).timeout
	check(sails._sails.all(func(one: Node3D) -> bool: return one.visible and one.scale.y > 0.98), "a sail did not fall")
	check(not sails._furled[0].visible, "furled and set at once")
	equal(ship().memory.get("sails"), true, "remembered")
	ship().restore({"sails": false})
	check(not sails._sails[0].visible, "still set after restoring")
	var boats := await _prop("ShipDavits") as MobyShipBoats
	ship().tell(&"lowered")
	check(not boats.boats["South2"].visible and boats.boats["South1"].visible, "the wrong boat is away")
	ship().tell(&"returned")
	check(boats.boats["South2"].visible, "the boat did not come back")
	var water := await _prop("ShipWater") as MobyShipWater
	await stand_on(2, 0, 3.0)
	await look_at_point(water.global_position + Vector3(-19, 0, -7.5))
	check(water.pass_by(0), "nothing passed the bow")
	check(not water.pass_by(1), "two at once")


func test_moby_ship_boat_parts() -> void:
	await start_game()
	for rowing: bool in [false, true]:
		var boat := MobyShipBoat.make(rowing)
		game.add_child(boat)
		for id: String in ["Hull", "Line", "TubLarge", "TubSmall", "Harpoon1", "Harpoon2", "Lance1", "Lance2", "Mast", "Keg", "Piggin", "Compass", "SteeringOar", "Oar1", "Oar5"]:
			check(boat.has_node(id), "the whaleboat has no " + id)
		boat.free()
	var still := MobyShipBoat.still()
	check(still.get_aabb().size.z > 7.0, "the boat is %.1f m long" % still.get_aabb().size.z)
	still.free()


## The companionway goes down through her at the height of the water outside.
func test_moby_ship_hold_is_dry() -> void:
	var water := await _prop("ShipWater") as MobyShipWater
	var sea := Building.elevation(53) + HEIGHTS[2] - 1.2
	var inside := Rect2(-14.0, 5.8, 24.0, 7.2) # Well within her planks
	var seen := 0
	for prop: Node3D in [water, await enter("ShipQuay", 2), await enter("ShipHull", 2)]:
		for node: Node in prop.find_children("*", "MeshInstance3D", true, false):
			var drawn := node as MeshInstance3D
			if drawn.mesh == null or not drawn.is_visible_in_tree():
				continue
			var faces := drawn.mesh.get_faces()
			for i: int in range(0, faces.size(), 3):
				var middle := drawn.global_transform * ((faces[i] + faces[i + 1] + faces[i + 2]) / 3.0)
				if absf(middle.y - sea) > 0.5:
					continue
				seen += 1
				if inside.has_point(Vector2(middle.x, middle.z)):
					var place := "%s of %s at %s" % [drawn.name, prop.name, middle]
					check(not Rect2(-6.0, 8.7, 5.2, 1.4).grow(0.4).has_point(Vector2(middle.x, middle.z)), "something crosses the companionway: " + place)
					check(prop != water, "water in the hold: " + place)
	check(seen > 300, "no water at all")
