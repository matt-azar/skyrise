extends TestSuite
## The ward at Hale Memorial: beds, the night round, what is brought to the bedsides,
## bed 7's rest and bed 9.


## Loads the floor once and returns the prop with this node name, such as "WardTable".
func enter(prop: String) -> Node3D:
	if game == null:
		await start_game()
	if game.floors.level != 39:
		await game.floors.load_floor(39)
		game.elevator.place_at(39)
		await physics_frames(4)
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + prop) as Node3D
	check(found != null, "no prop called " + prop)
	return found


func ward() -> HospitalWard:
	return get_tree().get_first_node_in_group(HospitalWard.GROUP) as HospitalWard


func hospital() -> Hospital:
	return get_tree().get_first_node_in_group(Hospital.GROUP) as Hospital


func stand(prop: Node3D, at: Vector3) -> void:
	game.player.place(prop.to_global(Vector3(at.x, 0, at.z)) * Vector3(1, 0, 1) + Vector3.UP * (Building.elevation(39) + 0.02))
	await physics_frames(3)


func find(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Area3D", true, false):
		if node is Interactable and (node as Interactable).prompt == prompt and (node as Interactable).collision_layer != 0:
			return node as Interactable
	check(false, "nothing to '%s' on %s" % [prompt, prop.name])
	return null


func stand_of(bed: int) -> HospitalWardStand:
	return await enter("WardStand%d" % bed) as HospitalWardStand


func pause(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


func leave(station: ActivityStation) -> void:
	station.leave()
	await pause(0.8) # The camera comes back.


func test_hospital_ward_night_round() -> void:
	var table := await enter("WardTable") as HospitalWard
	await stand(table, Vector3(0.45, 0, 0.95))
	await use(find(table, "Begin the night round"), "the round tray")
	check(table.on and Hands.has(self, "ward_lamp"), "the round should begin with the night lamp in hand")
	# 1. The clock
	var quill := await stand_of(1)
	await stand(quill, Vector3(-0.3, 0, 0.75))
	for i: int in 4:
		await use(find(quill, "Wind the clock"), "the clock")
		await pause(0.5)
	equal(table.done, [1] as Array[int], "the clock counts")
	# 2. The carafe
	var renner := await stand_of(2)
	await stand(renner, Vector3(-0.3, 0, 0.8))
	await use(find(renner, "Take the empty carafe"), "the carafe")
	check(Hands.has(self, "ward_carafe"), "the carafe should be in hand")
	var sink := await enter("WardSink")
	await stand(sink, Vector3(0, 0, 0.8))
	await physics_frames(3)
	await use(find(sink, "Fill carafe"), "the tap")
	check(float(Hands.of(game.player).item.data.water) > 0.5, "the tap should fill it")
	await stand(renner, Vector3(-0.3, 0, 0.8))
	await pause(0.4)
	await use(find(renner, "Set down the carafe"), "the bedside table")
	check(table.done.has(2) and Hands.of(game.player).item == null, "the full carafe counts")
	# 3. The radio
	var tull := await stand_of(3)
	await stand(tull, Vector3(-0.2, 0, 0.8))
	for i: int in 3:
		await use(find(tull, "Turn the radio down"), "the radio")
	# 4. The page
	var moss := await stand_of(4)
	await stand(moss, Vector3(-0.1, 0, 0.8))
	await use(find(moss, "Turn the page"), "the book")
	await wait_until(func() -> bool: return table.done.has(4), 3.0, "the page to turn")
	# 5. The pillow
	var dray := await enter("WardBed5")
	await stand(dray, Vector3(0.8, 0, -0.1))
	await use(find(dray, "Turn the pillow over"), "the pillow")
	# 6. The metronome
	var abbott := await stand_of(6)
	await stand(abbott, Vector3(0.1, 0, 0.8))
	for i: int in 3:
		await use(find(abbott, "Slow the metronome"), "the metronome")
	# 7. The visitor's own bed
	var mine := await enter("WardBed7") as HospitalWardBed
	check(mine.is_made, "bed 7 is made up when a round begins")
	await stand(mine, Vector3(0.95, 0, 0.6))
	await use(find(mine, "Turn down the blanket"), "the blanket")
	# 8. The smear
	var window := await enter("WardBlindW3") as HospitalWardBlind
	await stand(window, Vector3(0.1, 0, 0.75))
	for i: int in 3:
		await use(find(window, "Wipe the smear"), "the smear")
		await pause(0.6)
	# 9. Company
	var chair := await enter("WardChairIvy")
	await stand(chair, Vector3(-0.7, 0, 0.6))
	(chair.get_node("Seat1") as Seat).use(game.player)
	await wait_until(func() -> bool: return table.done.has(9), 9.0, "sitting with Ivy")
	game.player.stand()
	# 10. The glasses
	var crane := await stand_of(10)
	await stand(crane, Vector3(-0.1, 0, 0.75))
	await use(find(crane, "Put the glasses in their case"), "the glasses")
	await wait_until(func() -> bool: return table.done.size() == 10, 4.0, "all ten beds")
	await wait_until(func() -> bool: return table.stars, 6.0, "the stars")
	equal(table.rounds, 1, "rounds done")
	check(not table.on, "the round should be over")
	var state: Variant = JSON.parse_string(JSON.stringify(table.capture()))
	table.begin()
	check(table.done.is_empty() and not table.stars, "another round starts over")
	check(bool((await stand_of(1)).need), "the clock runs down again")
	table.restore(state)
	check(table.stars and table.rounds == 1 and table.done.size() == 10, "the round should be remembered")


func test_hospital_ward_medicine_and_flowers() -> void:
	var quill := await stand_of(1)
	var told: Array[Dictionary] = []
	hospital().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"given":
			told.append(about))
	await stand(quill, Vector3(-0.3, 0, 0.75))
	Hands.of(game.player).take(HospitalThings.make("hospital_medicine:iron"))
	await pause(0.4)
	await use(find(quill, "Set the medicine down here"), "the table")
	check(quill.given.is_empty() and Hands.has(self, "hospital_medicine:iron"), "the wrong medicine stays in hand")
	check(Captions.showing(self).contains("bed 6"), "it should say whose it is")
	Hands.of(game.player).take(HospitalThings.make("hospital_medicine:charcoal"))
	await pause(0.4)
	await use(find(quill, "Set the medicine down here"), "the table")
	equal(quill.given, "charcoal", "the right medicine")
	equal(told.size(), 1, "others are told")
	var bouquet := Held.new(&"hospital_front_bouquet", "Bouquet", Vector3(0.2, 0.4, 0.2))
	Hands.of(game.player).take(bouquet)
	await pause(0.4)
	await use(find(quill, "Put the flowers in the vase"), "the vase")
	check(quill.has_flowers, "flowers in the vase")
	var state: Variant = JSON.parse_string(JSON.stringify(quill.capture()))
	var moss := await stand_of(4)
	moss.restore({"given": "peppermint", "flowers": true, "steps": 1.0, "need": false})
	check(moss.has_flowers and moss.given == "peppermint", "a table should be restored")
	equal((state as Dictionary).given, "charcoal", "kept medicine")
	# Bed 9 wants nothing
	var ivy := await stand_of(9)
	await stand(ivy, Vector3(-0.1, 0, 0.6))
	Hands.of(game.player).take(HospitalThings.make("hospital_medicine:tolu"))
	await pause(0.4)
	await use(find(ivy, "Set the medicine down here"), "bed 9's table")
	check(ivy.given.is_empty(), "nothing is written for bed 9")


func test_hospital_ward_beds_work() -> void:
	var bed := await enter("WardBed2") as HospitalWardBed
	await stand(bed, Vector3(0, 0, 1.75))
	await use(find(bed, "Crank the bed up"), "the crank")
	await pause(1.4)
	equal(bed.raised, 1, "the backrest")
	await use(find(bed, "Read the chart for bed 2"), "the chart")
	check(game.player.station is Document, "the chart should be held up")
	await leave(game.player.station)
	await stand(bed, Vector3(-0.85, 0, 0.55))
	await use(find(bed, "Straighten the blanket"), "the blanket")
	check(bed.is_made, "the bed should be made")
	await pause(0.8)
	# The pulse
	var pulse := bed.find_children("*", "HospitalWardPulse", true, false)[0] as HospitalWardPulse
	await stand(bed, Vector3(0.85, 0, 0.1))
	var station := find(pulse, "Feel for a pulse") as PropStation
	await use(station, "the pulse")
	await wait_until(func() -> bool: return pulse.felt >= 1, 5.0, "the first beat")
	while pulse.felt < HospitalWardPulse.BEATS:
		var now := pulse.felt
		pulse.count()
		await wait_until(func() -> bool: return pulse.felt > now, 4.0, "a beat")
	await wait_until(func() -> bool: return not pulse.last.is_empty(), 4.0, "the result")
	check(pulse.last.begins_with("Seventy"), "a well counted pulse, not: " + pulse.last)
	await leave(station)
	# The call light is answered when nobody looks
	await stand(bed, Vector3(-0.2, 0, 1.6))
	ward().call_light(2, true)
	check(ward().calls.has(2), "the light is on")
	game.player.yaw += PI
	await wait_until(func() -> bool: return not ward().calls.has(2), 25.0, "somebody to answer")
	check(bool(((await stand_of(2)).capture() as Dictionary).mint), "a peppermint is left")
	# Headphones, and a hot-water bottle
	ward().listen(2)
	check(bed.has_music(), "music on the pillow")
	game.player.place(ward().global_position + Vector3(2.5, 0.02, 0))
	await wait_until(func() -> bool: return ward().listening == 0, 2.0, "the headphones to be left behind")
	var state: Variant = JSON.parse_string(JSON.stringify(bed.capture()))
	bed.restore({})
	equal(bed.raised, 0, "a new bed is flat")
	bed.restore(state)
	equal(bed.raised, 1, "the crank is remembered")


func test_hospital_ward_rest_in_bed_seven() -> void:
	var bed := await enter("WardBed7") as HospitalWardBed
	await stand(bed, Vector3(0.9, 0, 0.0))
	(bed.get_node("Pillow") as Seat).use(game.player)
	await pause(0.8)
	equal(bed.sleeper(), game.player, "lying down")
	var rest := bed.find_children("*", "HospitalWardRest", true, false)[0] as HospitalWardRest
	var eyes := find(rest, "Close your eyes")
	await physics_frames(3)
	equal(game.player.target, eyes, "looking up from the pillow")
	await press(&"interact")
	check(rest.asleep and game.player.frozen, "asleep")
	await wait_until(func() -> bool: return not rest.last.is_empty(), 32.0, "waking")
	check(hospital().result("rest").contains("eight hours"), "a whole night on the chart, not: " + hospital().result("rest"))
	await wait_until(func() -> bool: return not game.player.frozen, 4.0, "eyes open")
	for seconds: float in [4.0, 14.0, 40.0]:
		for raised: int in 4:
			for music: bool in [false, true]:
				check(HospitalWardRest.result(seconds, raised, music).length() <= 60, "a result too long for the chart")
	game.player.stand()
	await wait_until(func() -> bool: return bed.find_children("*", "HospitalWardRest", true, false).is_empty(), 2.0, "getting up")


func test_hospital_ward_ivy_counts_the_floors() -> void:
	var ivy := await enter("WardIvy") as HospitalWardIvy
	var bed := await enter("WardBed9") as HospitalWardBed
	var first := ivy.count
	await stand(ivy, Vector3(0, 0, 2.6))
	await look_at_point(ivy.global_position)
	await pause(1.5)
	equal(ivy.count, first, "nothing changes while watched")
	var made := bed.is_made
	game.player.yaw += PI
	await wait_until(func() -> bool: return ivy.count > first, 8.0, "the count to go up")
	check(bed.is_made != made, "the bed is the other way")
	var state: Variant = JSON.parse_string(JSON.stringify(ivy.capture()))
	while not ivy.is_asleep():
		ivy.step()
	check(bed.is_made and ivy.count == Building.stops().size(), "she counts every floor and sleeps")
	ivy.restore(state)
	check(not ivy.is_asleep(), "the count is remembered")


func test_hospital_ward_jigsaw_and_the_rest() -> void:
	var jigsaw := await enter("WardJigsaw") as HospitalWardJigsaw
	await stand(jigsaw, Vector3(-0.9, 0, 0.1))
	var station := jigsaw.get_node("Station") as PropStation
	await use(station, "the jigsaw")
	while not jigsaw.is_done():
		var piece: int = (jigsaw.get("_loose") as Array)[0]
		jigsaw.cursor = Vector2i(piece % HospitalWardJigsaw.COLUMNS, piece / HospitalWardJigsaw.COLUMNS)
		jigsaw.attempt()
	await leave(station)
	var state: Variant = JSON.parse_string(JSON.stringify(jigsaw.capture()))
	jigsaw.restore(state)
	check(jigsaw.is_done(), "the jigsaw stays whole")
	var cupboard := await enter("WardCupboard")
	await stand(cupboard, Vector3(-0.1, 0, 1.0))
	await use(find(cupboard, "Open the linen cupboard"), "the cupboard")
	await pause(0.9)
	await use(find(cupboard, "Take a hot-water bottle"), "the bottles")
	check(Hands.has(self, "ward_bottle"), "a bottle in hand")
	Hands.of(game.player).discard()
	var box := await enter("WardLightBox")
	Hands.of(game.player).take(HospitalThings.make("hospital_film:quill"))
	await stand(box, Vector3(0, 0, 0.9))
	await pause(0.4)
	await use(find(box, "Hang the X-ray"), "the light box")
	equal(String(box.get("film")), "quill", "the film")
	await use(find(box, "Take down the X-ray"), "the light box")
	check(Hands.has(self, "hospital_film:quill"), "the film comes down again")
	Hands.of(game.player).discard()
	var trolley := await enter("WardTrolley")
	var was := trolley.position
	await stand(trolley, Vector3(0.1, 0, 0.9))
	await use(find(trolley, "Push the medicine trolley"), "the trolley")
	await pause(1.6)
	check(trolley.position.distance_to(was) > 0.4, "the trolley should roll")
	var curtain := await enter("WardCurtain10")
	await stand(curtain, Vector3(-1.45, 0, 0.1))
	await use(find(curtain, "Draw the curtains"), "the curtains")
	check(bool(curtain.get("is_drawn")), "the curtains are drawn")


func test_hospital_ward_is_light_enough() -> void:
	await enter("WardTable")
	var total := 0
	var sizes: Array[Array] = []
	for prop: Node in game.floors.floor_root.get_node("Generated/Props").get_children():
		if not String(prop.name).begins_with("Ward"):
			continue
		var here := 0
		for node: Node in prop.find_children("*", "MeshInstance3D", true, false):
			var mesh := (node as MeshInstance3D).mesh
			if mesh == null or not (node as MeshInstance3D).is_visible_in_tree():
				continue
			for surface: int in mesh.get_surface_count():
				var arrays := mesh.surface_get_arrays(surface)
				var index: Variant = arrays[Mesh.ARRAY_INDEX]
				here += (index as PackedInt32Array).size() / 3 if index != null and not (index as PackedInt32Array).is_empty() else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		total += here
		sizes.append([here, prop.name])
	sizes.sort()
	sizes.reverse()
	check(total < 170000, "too many triangles on the ward: %d %s" % [total, sizes.slice(0, 8)])
