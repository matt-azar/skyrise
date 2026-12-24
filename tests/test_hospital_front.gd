extends TestSuite
## The hospital's lobby and passage, used the way a visitor would.


func _enter() -> void:
	await start_game()
	_keep(39)
	await game.floors.load_floor(39)
	game.elevator.place_at(39)
	await settle()


func _thing(id: String) -> Prop:
	return game.floors.floor_root.get_node("Generated/Props/" + ("front_" + id).to_pascal_case()) as Prop


func _hospital() -> Hospital:
	return Hospital.of(game)


func _prompted(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(prompt) and (node as Interactable).enabled:
			return node as Interactable
	check(false, "nothing says '%s' on %s" % [prompt, prop.name])
	return null


func _use(prop: Node, prompt: String) -> void:
	_prompted(prop, prompt).use(game.player)
	await get_tree().process_frame


func _held() -> Held:
	return Hands.of(game.player).item


func _held_id() -> String:
	return String(_held().id) if _held() != null else ""


func _stand(at: Vector3) -> void:
	game.player.place(game.floors.floor_root.global_position + at + Vector3(0, 0.02, 0), 0.0, 0.0)
	await settle()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _leave() -> void:
	if game.player.station != null:
		game.player.station.leave()
	await _wait(0.6)


func _local(node: Node3D) -> Vector3:
	return game.floors.floor_root.to_local(node.global_position)


func test_hospital_front_reach() -> void:
	await _enter()
	for spot: Array in [
		[Vector3(4.6, 0, 5.2), "form", "Fill in"], [Vector3(3.6, 0, 5.4), "bell", "Ring"], [Vector3(3.0, 0, 5.9), "ledger", "Read admissions"], [Vector3(5.4, 0, 5.4), "easel", "Read your"], [Vector3(5.4, 0, 5.4), "easel", "Take your chart"],
		[Vector3(6.4, 0, 5.7), "typewriter", "Ask"], [Vector3(6.2, 0, 8.4), "lost", "Look"], [Vector3(-5.6, 0, 3.4), "post", "Leave"], [Vector3(-5.6, 0, 4.7), "cards", "Choose"], [Vector3(-7.4, 0, 4.0), "flowers", "Take a rose"], [Vector3(-7.4, 0, 3.4), "flowers", "Take a fern"],
		[Vector3(-7.4, 0, 3.9), "flowers", "Tie"], [Vector3(6.3, 0, 2.6), "telephone", "Use"], [Vector3(4.5, 0, 2.5), "fountain", "Drink"], [Vector3(3.5, 0, 2.6), "umbrellas", "Take"], [Vector3(2.4, 0, 3.3), "wheelchair", "Sit"], [Vector3(-3.7, 0, 3.7), "vase", "Vase"],
		[Vector3(4.5, 0, -6.0), "chute", "Laundry"], [Vector3(7.0, 0, -6.4), "linen", "Take"], [Vector3(5.0, 0, -8.2), "hooks", "Take the white"], [Vector3(5.0, 0, -8.0), "hooks", "Take the hat"], [Vector3(6.6, 0, -8.0), "polisher", "Switch"], [Vector3(6.2, 0, -6.5), "gurney", "Lie"], [Vector3(4.7, 0, -5.9), "gurney", "Push"],
	]:
		await _stand(spot[0])
		var thing := _prompted(_thing(spot[1]), spot[2])
		if thing == null:
			continue
		var seen := false
		for lift: float in [0.0, 0.12, -0.12, 0.25]:
			await look_at_point(thing.global_position + Vector3.UP * lift)
			seen = seen or game.player.target == thing
		check(seen, "cannot point at '%s' on %s" % [spot[2], spot[1]])


func test_hospital_front_admission_and_discharge() -> void:
	await _enter()
	var form := _thing("form") as HospitalFrontForm
	var told: Array[StringName] = []
	_hospital().news.connect(func(what: StringName, _about: Dictionary) -> void: told.append(what))
	await _stand(Vector3(4.6, 0, 5.2))
	await use(form.get_node(^"Station") as Interactable, "the form")
	for i: int in 6:
		await wait_until(func() -> bool: return not form.is_busy and form.answers.size() == i, 6.0, "question %d" % i)
		var key := InputEventKey.new()
		key.physical_keycode = KEY_1
		key.pressed = true
		(form.get_node(^"Station") as PropStation).pressed.emit(key)
	await wait_until(func() -> bool: return _held_id() == "hospital_chart", 10.0, "the chart")
	check(form.is_admitted() and &"admitted" in told, "not admitted")
	check(game.player.station == null, "still at the form")
	# The chart shows what is recorded.
	_hospital().record("eyes", "20/20, and one letter nobody else can see")
	await press(&"use_held")
	check(game.player.station != null, "the chart cannot be read")
	check(JSON.stringify(HospitalFront.chart_doc(form)).contains("letter nobody else"), "the result is not on the chart")
	await _leave()
	# Discharge
	var machine := _thing("typewriter") as HospitalFrontTypewriter
	await _stand(Vector3(6.2, 0, 5.6))
	await _use(machine, "Ask")
	check(machine.is_typing, "it does not type")
	await wait_until(func() -> bool: return not machine.is_typing, 60.0, "the letter")
	await _leave()
	equal(_held_id(), "hospital_front_letter", "what is held")
	var letter := JSON.stringify(_held().data.sheet)
	check(letter.contains("letter nobody else can see") and letter.contains("could not sleep"), "the letter is not about this visitor")
	check(&"discharged" in told and not form.is_admitted(), "not discharged")
	# Admitted again, with an empty chart
	await _use(form, "Fill in")
	form.answer(0)
	equal(_hospital().tests_done(), 0, "tests on a new chart")
	await _leave()
	# Kept in a save
	var kept: Variant = JSON.parse_string(JSON.stringify(_hospital().capture()))
	_hospital().restore(kept)
	check(machine.get_node_or_null(^"Copy") != null, "no carbon copy")


func test_hospital_front_letters_fit_and_morning_comes() -> void:
	await _enter()
	var hospital := _hospital()
	var form := _thing("form")
	var long := "Sixty letters of careful findings, which is as long as it is"
	hospital.memory["front_form"] = {"name": 2, "reason": 0, "arrived": 0, "feeling": 0, "valuables": 0, "notify": 0}
	for i: int in 13:
		hospital.remark("Remark number %d, which is about as long as they are." % i)
	for test: Array in Hospital.data().tests:
		hospital.record(test[0], long)
		for turn: int in 4:
			await _fits(HospitalFront.letter_doc(form, turn))
	await _fits(HospitalFront.chart_doc(form))
	await _fits(HospitalFront.form_doc(hospital.memory.front_form))
	var glass := _thing("laylight") as HospitalFrontLaylight
	var machine := _thing("typewriter") as HospitalFrontTypewriter
	await _stand(Vector3(6.2, 0, 5.6))
	await _use(machine, "Ask")
	await _leave() # It finishes by itself.
	check(JSON.stringify(_held().data.sheet).contains("Look up."), "ten of ten is not special")
	await _wait(12.0)
	check(glass.morning > 0.2, "no morning")


func _fits(sheet: Dictionary) -> void:
	for page: int in (sheet.pages as Array).size():
		var drawn := DocumentPage.new(sheet, page)
		add_child(drawn)
		await get_tree().process_frame
		await get_tree().process_frame
		var end := drawn.column.position.y + drawn.column.get_combined_minimum_size().y
		check(end < DocumentPage.pixels(sheet).y - 10, "%s, page %d is %d too long" % [sheet.name, page, end - DocumentPage.pixels(sheet).y])
		check(drawn.column.get_combined_minimum_size().x <= DocumentPage.WIDTH - 2 * DocumentPage.MARGIN + 1, "%s, page %d is too wide: %d" % [sheet.name, page, drawn.column.get_combined_minimum_size().x])
		drawn.queue_free()


func test_hospital_front_flowers() -> void:
	await _enter()
	var shop := _thing("flowers") as HospitalFrontFlowers
	await _stand(Vector3(-7.4, 0, 4.0))
	for kind: String in HospitalFrontFlowers.ORDER:
		shop.pick(game.player, kind)
		shop.pick(game.player, kind)
	equal(_held_id(), "hospital_front_bouquet", "what is held")
	equal((_held().data.stems as Array).size(), 12, "stems")
	shop.pick(game.player, "rose")
	equal((_held().data.stems as Array).size(), 12, "stems, at the most")
	await _use(shop, "Tie")
	equal(int(_held().data.ribbon), 0, "ribbon")
	await _use(_thing("cards"), "Choose a card")
	check(Captions.is_asking(game.player), "no cards are offered")
	await _leave()
	check(not Captions.is_asking(game.player), "answers stay after leaving the cards")
	(_thing("cards") as HospitalFrontCards).write(game.player, "moss", 1, 2)
	equal(String(_held().data.card.to), "moss", "who the card is for")
	var vase := _thing("vase") as HospitalFrontVase
	await _use(vase, "Vase")
	equal(_held_id(), "", "after filling the vase")
	vase.restore(JSON.parse_string(JSON.stringify(vase.capture())))
	await _use(vase, "Take")
	equal(String(_held().data.card.to), "moss", "the card after the vase")
	await _use(_thing("post"), "Leave")
	await _stand(Vector3(0, 0, 8))
	await wait_until(func() -> bool: return _hospital().memory.get("front_thanks", "") == "moss", 40.0, "a thank-you note")
	# The cards, by their keys
	await _use(_thing("cards"), "Choose")
	for pick: int in [0, 3, 0, 1]:
		await _wait(0.1)
		(_thing("cards") as HospitalFrontCards).chosen.emit(pick)
	await wait_until(func() -> bool: return _held_id() == "hospital_front_card:moss", 5.0, "a card for the next page of patients")


func test_hospital_front_wheelchair() -> void:
	await _enter()
	var chair := _thing("wheelchair") as HospitalFrontWheelchair
	var floor_root := game.floors.floor_root
	var home := chair.global_position
	await _stand(Vector3(2.4, 0, 3.4))
	await use(chair.get_node(^"Station") as Interactable, "the wheelchair")
	Input.action_press(&"forward")
	await _wait(2.0)
	var went := chair.global_position.distance_to(home)
	check(went > 1.5, "it went only %.2f m" % went)
	Input.action_release(&"forward")
	var coasting := absf(chair.speed)
	check(coasting > 0.3, "it does not glide")
	Input.action_press(&"left")
	await _wait(0.6)
	Input.action_release(&"left")
	check(absf(wrapf(chair.global_rotation.y, -PI, PI)) > 0.3, "it does not turn")
	check(chair.meters() > 1.5, "the counter does not count")
	await _leave()
	check(_is_free(), "the player is inside something after getting out")
	# Through every door and gap round the lobby, both ways, and up to the elevator.
	for run: Array in [[Vector3(-6.6, 0, 6.2), -90.0, "ward"], [Vector3(-6.6, 0, 2.15), -90.0, "night"], [Vector3(6.6, 0, 3.8), 90.0, "consulting"], [Vector3(6.75, 0, 7.6), 90.0, "xray"], [Vector3(-5.8, 0, 7.6), 0.0, "pharmacy"]]:
		var spot: Vector3 = run[0]
		chair.global_transform = floor_root.global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(run[1])), spot)
		await _use(chair, "Sit")
		Input.action_press(&"forward")
		var way: Vector3 = Basis(Vector3.UP, deg_to_rad(run[1])).z
		await wait_until(func() -> bool: return (_local(chair) - spot).dot(way) > 2.1, 14.0, "the chair to pass the %s door" % run[2])
		Input.action_release(&"forward")
		await _leave()
		check(_is_free(), "the player is stuck after %s" % run[2])
	chair.global_transform = floor_root.global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 4.5))
	await _use(chair, "Sit")
	Input.action_press(&"forward")
	await _wait(4.0)
	Input.action_release(&"forward")
	check(_local(chair).z > 2.6, "it goes into the elevator")
	await _leave()


## The player's body touches nothing solid but the floor.
func _is_free() -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.28
	shape.height = 1.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	query.exclude = [game.player.get_rid()]
	query.transform.origin = game.player.global_position + Vector3.UP * 0.95
	return game.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func test_hospital_front_passage() -> void:
	await _enter()
	var gurney := _thing("gurney") as HospitalFrontGurney
	await _stand(Vector3(4.6, 0, -6.3))
	var before := _local(gurney)
	await _use(gurney, "Push")
	Input.action_press(&"left")
	Input.action_press(&"forward")
	await _wait(2.5)
	Input.action_release(&"forward")
	Input.action_release(&"left")
	check(_local(gurney).distance_to(before) > 0.25, "the gurney does not move")
	await _leave()
	check(_is_free(), "the player is stuck behind the gurney")
	await _use(gurney, "Lie")
	await _wait(1.0)
	check(game.player.camera.global_basis.z.y < -0.3, "not looking up")
	await _leave()
	# Down the chute and into lost property
	await _use(_thing("hooks"), "Take the hat")
	await _use(_thing("chute"), "Laundry")
	equal(_held_id(), "", "after the chute")
	await _use(_thing("lost"), "Look")
	equal(_held_id(), "hospital_front_coat:2", "in lost property")
	await _use(_thing("linen"), "Take")
	equal(_held_id(), "hospital_front_sheet", "a sheet")
	await _use(_thing("polisher"), "Switch on")
	await _wait(1.0)
	await _use(_thing("polisher"), "Switch off")


func test_hospital_front_book_bell_and_telephone() -> void:
	await _enter()
	var book := _thing("ledger") as HospitalFrontLedger
	var nights := book.nights()
	await _stand(Vector3(3.4, 0, 4.6))
	game.player.yaw = 0.0 # Facing away
	await wait_until(func() -> bool: return book.nights() > nights, 60.0, "another night in the book")
	await look_at_point(book.global_position)
	nights = book.nights()
	await _wait(80.0)
	equal(book.nights(), nights, "nights while somebody looks")
	var bell := _thing("bell")
	for i: int in 2:
		await _use(bell, "Ring")
	var telephone := _thing("telephone") as HospitalFrontTelephone
	await _use(telephone, "Use")
	telephone.dial(0)
	await wait_until(func() -> bool: return telephone._voice.is_speaking(), 8.0, "Peg")
	await _leave()
	check(not telephone.lifted and not telephone._voice.is_speaking(), "still on the line")
	await _use(_thing("fountain"), "Drink")
	await _wait(3.5)
	await _use(_thing("umbrellas"), "Take")
	await press(&"use_held")
