extends MoonSuite
## The laboratory of the moon base: rocks from the ground to the case, its machines, and golf.


func _handle_with(prop: Node, words: String) -> Interactable:
	for node: Node in prop.find_children("*", "Area3D", true, false):
		var thing := node as Interactable
		if thing != null and thing.enabled and thing.prompt.contains(words):
			return thing
	check(false, "nothing says \"%s\" on %s" % [words, prop.name])
	return null


func test_moon_lab_rock_goes_from_the_ground_to_the_case() -> void:
	var rocks := await enter("LabRocks") as MoonLabRocks
	equal(rocks.ids.size(), 14, "kinds of rock")
	var lying := rocks.get_node(^"Anorthosite") as Node3D
	var at := lying.global_position - MoonBase.middle
	await stand_outside(at.x - 1.0, at.z + 0.4)
	await use(_handle_with(lying, "Pick up"), "the white rock")
	check(Hands.has(rocks, "moon_rock"), "no rock in hand")
	equal(rocks.where["anorthosite"], MoonLabRocks.HAND, "where the rock is")
	check(not lying.visible, "it is still out there")
	# Cut it.
	base().set_suited(false)
	var saw := await enter("LabSaw")
	await stand_on(2.95, -10.6)
	await use(_handle_with(saw, "Cut a slice"), "the saw")
	await wait_until(func() -> bool: return rocks.is_cut["anorthosite"], 12.0, "the cut")
	await wait_until(func() -> bool: return not bool(saw.get(&"_is_busy")), 6.0, "the saw to stop")
	await use(_handle_with(saw, "Take the rock"), "the rock in the saw")
	check(Hands.has(rocks, "moon_rock:anorthosite"), "did not get it back")
	check("anorthosite" in rocks.slides, "no slide")
	# The wrong place, then the right one.
	var case := await enter("LabCase")
	await stand_on(1.2, -5.5)
	await use(_handle_with(case, "Breccia"), "the wrong place")
	check(Hands.has(rocks, "moon_rock"), "the case took it in the wrong place")
	await stand_on(1.75 + 0.0, -5.5)
	await use(_handle_with(case, ": Anorthosite"), "the right place")
	equal(rocks.where["anorthosite"], MoonLabRocks.CASE, "where the rock is now")
	check("sample" in base().entries, "nothing in the log")
	var kept: Variant = JSON.parse_string(JSON.stringify(rocks.capture()))
	rocks.restore({})
	equal(rocks.in_case(), 0, "rocks in an empty case")
	rocks.restore(kept)
	equal(rocks.in_case(), 1, "rocks in the case after loading")
	check(rocks.is_cut["anorthosite"], "it grew back together")


func test_moon_lab_bag_holds_six_and_the_case_can_be_filled() -> void:
	var rocks := await enter("LabRocks") as MoonLabRocks
	var player := game.player
	var bags := await enter("LabBags")
	await stand_on(-3.9, -5.2)
	await use(_handle_with(bags, "Take a sample bag"), "the bags")
	check(Hands.has(rocks, "moon_sample_bag"), "no bag")
	for i: int in 6:
		check(rocks.give(player, rocks.ids[i]), "the bag would not take rock %d" % i)
	check(not rocks.give(player, rocks.ids[6]), "the bag took seven")
	var table := await enter("LabTable")
	await stand_on(-2.35, -5.7)
	await use(_handle_with(table, "Empty the bag"), "the table")
	equal(rocks.where[rocks.ids[3]], MoonLabRocks.TABLE, "where a rock went")
	equal(rocks.carried().size(), 0, "rocks left in the bag")
	Hands.of(player).discard()
	# Left lying about, a rock is on the table the next time.
	rocks.give(player, rocks.ids[8])
	Hands.of(player).discard()
	rocks.restore(rocks.capture())
	equal(rocks.where[rocks.ids[8]], MoonLabRocks.TABLE, "a rock that was left about")
	var case := await enter("LabCase") as MoonLabCase
	for id: String in rocks.ids:
		rocks.give(player, id)
		case.call(&"_use", player, id)
	equal(rocks.in_case(), 14, "rocks in the case")
	check("case_full" in base().entries, "nobody noticed")


func test_moon_lab_every_rock_can_be_reached() -> void:
	var rocks := await enter("LabRocks") as MoonLabRocks
	for id: String in rocks.ids:
		var lying := rocks.get_node(NodePath(id.to_pascal_case())) as Node3D
		var pick := lying.get_node(^"Handle") as Interactable
		var at := lying.global_position - MoonBase.middle
		await stand_outside(at.x + 0.9, at.z + 0.5)
		await look_at_point(pick.global_position)
		equal(game.player.target, pick, "looking at " + id)


func test_moon_lab_hammer_and_feather() -> void:
	var bell := await enter("LabBell")
	await stand_on(1.3, -5.6)
	await use(_handle_with(bell, "Drop the hammer"), "the release")
	await wait_until(func() -> bool: return not bool(bell.get(&"_is_moving")), 12.0, "the feather in air")
	var fell: Vector2 = bell.get(&"_landed_at")
	check(fell.y > fell.x + 1.0, "the feather fell like a stone in air: %s" % fell)
	check("feather_drop" not in base().entries, "a tie in air")
	await use(_handle_with(bell, "Raise the hammer"), "the lift")
	await wait_until(func() -> bool: return bool(bell.get(&"is_up")), 5.0, "the lift")
	await use(_handle_with(bell, "Pump"), "the pump")
	await wait_until(func() -> bool: return float(bell.get(&"air")) == 0.0, 8.0, "the pump")
	await use(_handle_with(bell, "Drop the hammer"), "the release")
	await wait_until(func() -> bool: return not bool(bell.get(&"_is_moving")), 4.0, "both")
	fell = bell.get(&"_landed_at")
	check(absf(fell.y - fell.x) < 0.03, "not together: %s" % fell)
	check(absf(fell.x - sqrt(2.0 * 1.02 / MoonBase.GRAVITY)) < 0.05, "the wrong gravity: %.2f s" % fell.x)
	check("feather_drop" in base().entries, "nothing in the log")


func test_moon_lab_drum_hears_jumps_and_the_thumper() -> void:
	var drum := await enter("LabSeismograph") as MoonLabSeismograph
	await stand_on(-4.5, -6.85)
	await wait_until(game.player.is_on_floor, 3.0, "standing")
	await physics_frames(30)
	var before := drum.swing()
	Input.action_press(&"hop")
	await physics_frames(3)
	Input.action_release(&"hop")
	await physics_frames(20)
	await wait_until(game.player.is_on_floor, 6.0, "landing")
	await physics_frames(12)
	check(drum.swing() > before + 2.0, "the drum did not hear a landing: %.1f" % drum.swing())
	var kept: Variant = JSON.parse_string(JSON.stringify(drum.capture()))
	drum.restore(kept)
	check(drum.swing() > 1.0, "the trace was lost")
	var thumper := await enter("LabThumper")
	await stand_outside(-10.25, 66.3)
	await use(_handle_with(thumper, "Raise"), "the winch")
	await wait_until(func() -> bool: return bool(thumper.get(&"is_up")), 5.0, "the weight")
	await use(_handle_with(thumper, "Release"), "the release")
	await wait_until(func() -> bool: return "thumper" in base().entries, 5.0, "the weight to land")
	await physics_frames(12)
	check(drum.swing() > 20.0, "the thumper was too quiet: %.1f" % drum.swing())


func test_moon_lab_golf_flies_far_and_stays() -> void:
	var golf := await enter("LabGolf") as MoonLabGolf
	await stand_outside(30.2, -22.7)
	await use(golf.get_node(^"Station") as Interactable, "the tee")
	check(game.player.station != null, "not playing")
	check((golf.get_node(^"FlagLamps") as Node3D).visible, "the flags have no lamps to be seen by")
	await physics_frames(10)
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return golf.power > 0.9, 4.0, "the backswing")
	Input.action_release(&"fire")
	await wait_until(func() -> bool: return golf.state == MoonLabGolf.AWAY, 2.0, "the hit")
	await wait_until(func() -> bool: return golf.best > 0.0, 60.0, "the ball to stop")
	check(golf.closest < 1000.0, "how near the flag it lies was not kept")
	check(golf.best > 120.0 and golf.best < 300.0, "it went %.0f m" % golf.best)
	check("golf" in base().entries, "nothing in the log")
	var count := golf.lying.size()
	var kept: Variant = JSON.parse_string(JSON.stringify(golf.capture()))
	golf.restore({})
	golf.restore(kept)
	equal(golf.lying.size(), count, "balls after loading")
	game.player.station.leave()
	if count > 0:
		var at := golf.lying[0]
		check(absf(at.y + MoonBase.middle.y - MoonGround.height(at + MoonBase.middle)) < 0.2, "the ball does not lie on the ground")


func test_moon_lab_golf_tells_how_far_and_where_it_missed() -> void:
	var golf := await enter("LabGolf") as MoonLabGolf
	for flag: int in MoonLabGolf.PINS.size():
		var way := golf.global_basis.inverse() * (MoonBase.middle + Vector3(MoonLabGolf.PINS[flag].x, 0, MoonLabGolf.PINS[flag].y) - golf.to_global(MoonLabGolf.TEE))
		golf._aim = atan2(-way.x, -way.z)
		equal(golf.flag_ahead(), flag, "the flag straight ahead")
		check(golf.distance_to(flag) < golf.carry(1.0) * 1.05, "flag %d is out of reach at %.0f m" % [flag + 1, golf.distance_to(flag)])
	var tee := golf.to_global(MoonLabGolf.TEE) - MoonBase.middle
	var pin := MoonLabGolf.PINS[0]
	var ahead := (pin - Vector2(tee.x, tee.z)).normalized()
	var short := pin - ahead * 10.0
	equal(golf._missed_by(0, Vector3(short.x, 0, short.y)), "It is 10 meters short of flag 1.", "a short ball")
	var right := pin + Vector2(-ahead.y, ahead.x) * 8.0 + ahead * 5.0
	equal(golf._missed_by(0, Vector3(right.x, 0, right.y)), "It is 5 meters past and 8 meters to the right of flag 1.", "a wide ball")


func test_moon_lab_probe_sends_pictures() -> void:
	var receiver := await enter("LabReceiver") as MoonLabReceiver
	var probe := await enter("LabProbe") as MoonLabProbe
	await stand_outside(93.6, 40.4)
	await physics_frames(200)
	await use(_handle_with(probe, "Wipe"), "the lens")
	check(base().memory.has(MoonLabProbe.CLEAN), "still dusty")
	base().set_suited(false)
	await stand_on(-4.3, -7.6)
	var counted: Array[int] = []
	for i: int in 3:
		if i == 0:
			await use(_handle_with(receiver, "Request"), "the receiver")
		else:
			receiver.ask()
		await wait_until(func() -> bool: return not receiver.is_busy, 20.0, "a picture")
		counted.append(receiver.subjects())
	equal(counted, [0, 6, 0] as Array[int], "people in the pictures")
	check("probe" in base().entries, "nothing in the log")
	await use(_handle_with(receiver, "Take the picture"), "the print")
	check(Hands.has(receiver, "probe_picture"), "no picture in hand")


func test_moon_lab_microscope_and_the_rest() -> void:
	var scope := await enter("LabMicroscope")
	var rocks := await enter("LabRocks") as MoonLabRocks
	rocks.cut("olivine")
	await stand_on(-1.75, -10.5)
	await use(scope.get_node(^"Station") as Interactable, "the microscope")
	equal(scope.call(&"showing"), "olivine", "the newest slide")
	await press(&"forward")
	equal(scope.call(&"showing"), "cut", "the slide that was there first")
	await physics_frames(5)
	await press(&"fire")
	check(not bool(scope.get(&"is_crossed")), "the filters stayed in")
	game.player.station.leave()
	await physics_frames(40)
	var drawers := await enter("LabDrawers")
	await stand_on(4.4, -6.45)
	await use(_handle_with(drawers, "1967  m"), "a drawer")
	equal(int(drawers.call(&"capture")), 3, "the open drawer")
	var spinner := await enter("LabCentrifuge")
	await stand_on(4.6, -9.05)
	await use(_handle_with(spinner, "Start"), "the centrifuge")
	await wait_until(func() -> bool: return float(spinner.get(&"speed")) > 10.0, 4.0, "the rotor")
	await use(_handle_with(spinner, "Open the lid"), "the lid")
	check(not bool(spinner.get(&"is_open")), "the lid opened at speed")
	var gloves := await enter("LabGloveBox")
	await stand_on(-1.15, -8.1)
	await use(gloves.get_node(^"Station") as Interactable, "the gloves")
	await press(&"fire")
	game.player.station.leave()


func test_moon_lab_doors_open_and_the_machines_turn() -> void:
	for at: Array in [["LabChamber", "Open the vacuum", 2.5, -5.4], ["LabOven", "Open the drying", 4.5, -10.0], ["LabLocker", "Open Dr. Calloway", 4.6, -7.55], ["LabHood", "Raise the glass", 5.0, -10.5]]:
		var prop := await enter(at[0])
		await stand_on(at[2], at[3])
		await use(_handle_with(prop, at[1]), at[0])
		check(bool(prop.get(&"is_open")), "%s stayed shut" % at[0])
		prop.call(&"restore", JSON.parse_string(JSON.stringify(prop.call(&"capture"))))
		check(bool(prop.get(&"is_open")), "%s shut again after loading" % at[0])
	var carousel := await enter("LabCarousel")
	await stand_on(3.35, -7.9)
	await use(_handle_with(carousel, "Turn"), "the carousel")
	check(float(carousel.get(&"turned")) > 1.0, "the carousel did not turn")
	var racks := await enter("LabRacks")
	await stand_on(-4.5, -9.2)
	await use(_handle_with(racks, "Stop"), "the tape recorder")
	check(not bool(racks.get(&"is_running")), "the tape still runs")
	var cabinet := await enter("LabCabinet")
	await stand_on(-2.2, -7.9)
	await use(cabinet.get_node(^"Station") as Interactable, "the gloves of the cabinet")
	cabinet.set(&"_at", Vector2(0.1, 0.05))
	var goal: float = cabinet.get(&"_goal")
	await press(&"fire")
	check(float(cabinet.get(&"_goal")) > goal, "the rock did not turn")
	game.player.station.leave()


func test_moon_lab_spectrometer_reads_the_rock_in_hand() -> void:
	var rocks := await enter("LabRocks") as MoonLabRocks
	var machine := await enter("LabSpectrometer")
	rocks.give(game.player, "iron")
	await stand_on(1.55, -7.9)
	await use(_handle_with(machine, "Measure"), "the spectrometer")
	check(bool(machine.get(&"_is_busy")), "nothing was measured")
	await wait_until(func() -> bool: return not bool(machine.get(&"_is_busy")), 6.0, "the reading")
	for id: String in rocks.ids:
		check(rocks.kinds[id].has("made_of"), "nothing to read for " + id)
