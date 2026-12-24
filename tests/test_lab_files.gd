extends LabSuite
## The secret lab's crate store, briefing room and colonel's office.

const CRATES: Dictionary[String, Array] = { ## Each crate, by what is in it, and what to use in there.
	"weather": ["Knob", "Hand"], "cans": ["Applause"], "compasses": ["Tray/Glass"], "bulb": [], "nested": [], "empty": [], "window": ["Sash"], "tune": ["MusicBox"],
	"saucer": ["Toy"], "rations": ["Tin1"], "explanations": ["Balloon", "Gas", "Venus"], "practice": ["Hand", "Head"], "list": ["Stamp"], "egg": ["Shell", "Warm"], "chair": ["Cord"], "hole": ["Mouth"],
}


func crates() -> Array[LabFilesCrate]:
	var found: Array[LabFilesCrate] = []
	for node: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
		if node is LabFilesCrate:
			found.append(node)
	return found


func take_crowbar() -> void:
	Hands.of(game.player).take(Held.new(LabFilesCrowbar.ID, "Crowbar"))


func test_a_crate_wants_a_crowbar() -> void:
	var bar := await enter("FilesCrowbarDoor")
	Hands.of(game.player).discard()
	var crate := crates().filter(func(one: LabFilesCrate) -> bool: return one.inside == "chair")[0] as LabFilesCrate
	await stand(crate, Vector3(0, 0, 1.6))
	await use(crate.find_child("Panel", true, false) as Interactable, "the big crate")
	check(not crate.is_open, "the crate opened without a crowbar")
	await stand(bar, Vector3(0, -1.42, 0.8))
	await use(bar.find_children("*", "Interactable", true, false)[0] as Interactable, "the crowbar")
	check(Hands.has(bar, LabFilesCrowbar.ID), "the crowbar was not taken")
	await stand(crate, Vector3(0, 0, 1.6))
	await use(crate.find_child("Panel", true, false) as Interactable, "the big crate")
	await wait_until(func() -> bool: return crate.contents != null and crate.contents.visible and not crate._is_moving, 6.0, "the crate to open")
	check(crate.is_open, "the crowbar did not open the crate")
	var seat := crate.find_children("*", "Seat", true, false)[0] as Seat
	await use(seat, "the chair in the crate")
	equal(game.player.seat, seat, "the seat taken")
	await press(&"interact")
	seat.sitter.stand() if seat.sitter != null else null
	Hands.of(game.player).discard()


func test_every_crate_opens_and_holds_something() -> void:
	await enter("FilesBench")
	var seen: Array[String] = []
	for crate: LabFilesCrate in crates():
		seen.append(crate.inside)
		check(CRATES.has(crate.inside), "no crate should hold " + crate.inside)
		take_crowbar()
		var up := crate.position.y
		var from := Vector3(0, -up, crate.deep / 2 + (1.0 if crate.inside == "chair" else 0.75))
		await stand(crate, from)
		await use(crate.find_child("Panel", true, false) as Interactable, "crate " + crate.inside)
		check(crate.is_pried, "the crowbar did nothing to " + crate.inside)
		if not crate.is_pried:
			continue
		await wait_until(func() -> bool: return not crate._is_moving, 6.0, "crate %s to open" % crate.inside)
		check(crate.contents.visible, crate.inside + " can't be seen")
		await physics_frames(2)
		for what: String in CRATES[crate.inside]:
			await use(crate.contents.get_node(NodePath(what)) as Interactable, "%s in the crate of %s" % [what, crate.inside])
		Hands.of(game.player).discard()
		# What it holds outlives a trip upstairs
		var state: Variant = JSON.parse_string(JSON.stringify(crate.capture()))
		crate.restore(state)
		equal(JSON.stringify(crate.capture()), JSON.stringify(state).replace(".0", ""), "what was saved of " + crate.inside)
		check(crate.is_open, "%s shut when it came back" % crate.inside)
	seen.sort()
	var wanted: Array[String] = []
	wanted.assign(CRATES.keys())
	wanted.sort()
	equal(seen, wanted, "the crates")


func test_a_crate_holds_a_crate() -> void:
	await enter("FilesBench")
	var crate := crates().filter(func(one: LabFilesCrate) -> bool: return one.inside == "nested")[0] as LabFilesCrate
	crate.open_now()
	take_crowbar()
	await stand(crate, Vector3(0, -crate.position.y, crate.deep / 2 + 0.6))
	var next := crate.contents.get_node(^"Next") as Interactable
	for i: int in 4:
		await use(next, "crate %d" % (i + 2))
		await physics_frames(50)
	equal(crate.contents.capture(), 4, "crates opened")
	await use(next, "the last crate")
	check(Hands.has(crate, "lab_files_tiny_crate"), "the last crate can't be taken")
	Hands.of(game.player).discard()


func test_canned_silence_ends() -> void:
	await enter("FilesBench")
	var crate := crates().filter(func(one: LabFilesCrate) -> bool: return one.inside == "cans")[0] as LabFilesCrate
	crate.open_now()
	await stand(crate, Vector3(0, -crate.position.y, crate.deep / 2 + 0.7))
	await use(crate.contents.get_node(^"Silence") as Interactable, "a can of silence")
	await press(&"use_held")
	var room := AudioServer.get_bus_index(Sounds.ROOM_BUS)
	await wait_until(func() -> bool: return AudioServer.is_bus_mute(room), 3.0, "the silence")
	await wait_until(func() -> bool: return not AudioServer.is_bus_mute(room), 9.0, "the silence to end")
	Hands.of(game.player).discard()


func test_the_gate_and_the_stencils() -> void:
	var gate := await enter("FilesGate")
	await stand(gate, Vector3(0, 0, 0.9))
	await use(gate.get_node(^"Gate") as Interactable, "the gate")
	check(gate._busy, "nothing happened behind the gate")
	var bench := await enter("FilesBench")
	await stand(bench, Vector3(0.1, 0, 0.75))
	await use(bench.get_node(^"Stencils") as Interactable, "the stencils")
	await use(bench.get_node(^"Paints") as Interactable, "the paint")
	await use(bench.get_node(^"Board") as Interactable, "the board")
	equal((bench.capture().marks as Array).size(), 1, "words on the board")


func test_the_film_from_the_rack_to_the_stamp() -> void:
	var projector := await enter("FilesProjector") as LabFilesProjector
	var rack := await enter("FilesFilmRack")
	var screen := LabFilesScreen.of(projector)
	await stand(rack, Vector3(0, 0, 0.9))
	for thing: Interactable in rack._uses:
		if Hands.has(projector, LabFilesProjector.FILM):
			break
		await use(thing, thing.prompt)
		await physics_frames(40)
		if not Hands.has(projector, LabFilesProjector.FILM) and "ilm" in thing.prompt:
			await use(thing, thing.prompt)
	check(Hands.has(projector, LabFilesProjector.FILM), "no film was found in the rack")
	await stand(projector, Vector3(0.75, -projector.position.y, -0.55))
	await use(projector._place, "the empty arm")
	check(projector.is_loaded, "the film is not on")
	await use(projector._station, "the film path")
	for i: int in LabFilesProjector.STEPS.size():
		await press(&"fire")
		await physics_frames(3)
	equal(projector.threaded, LabFilesProjector.STEPS.size(), "steps threaded")
	await wait_until(func() -> bool: return not projector._station.in_use(), 4.0, "the film to be threaded")
	await physics_frames(40)
	await stand(projector, Vector3(-0.1, -projector.position.y, -0.9))
	await use(projector.get_node(^"Dimmer") as Interactable, "the dimmer")
	check(screen.is_dim, "the room is still light")
	await use(projector._motor_switch, "the motor")
	await use(projector._lamp_switch, "the lamp")
	equal(screen.showing, "film", "on the screen")
	await use(projector._focus_ring, "the focus")
	# Sit down for it
	var chair := await enter("FilesChair6")
	await stand(chair, Vector3(0, 0, 0.7))
	await use(chair.find_children("*", "Seat", true, false)[0] as Seat, "a chair")
	check(game.player.seat != null, "nobody is sitting")
	var before := projector.at
	await physics_frames(60)
	check(projector.at > before + 0.5, "the film is not running")
	check(not lab().has_stamp("film"), "stamped too soon")
	projector._seen = LabFilesFilm.length()
	projector.at = LabFilesFilm.length() - 0.5
	await wait_until(func() -> bool: return lab().has_stamp("film"), 4.0, "the stamp")
	game.player.seat.sitter.stand()
	projector.light(false)
	projector.run(false)
	screen.dim(false)
	var state: Variant = JSON.parse_string(JSON.stringify(projector.capture()))
	projector.restore(state)
	check(projector.is_over() and projector.is_loaded, "the film was forgotten")


func test_every_shot_and_slide_draws() -> void:
	var projector := await enter("FilesProjector") as LabFilesProjector
	await stand_on(-5.5, 10.6)
	for shot: Dictionary in LabFilesFilm.shots():
		projector.jump((float(shot.from) + float(shot.until)) / 2)
		await physics_frames(3)
	check(LabFilesFilm.length() > 90.0 and LabFilesFilm.length() < 130.0, "the film is %.0f seconds" % LabFilesFilm.length())
	projector.light(false)
	projector.run(false)
	var slides := await enter("FilesSlides") as LabFilesSlideProjector
	await stand(slides, Vector3(0.1, -slides.position.y, -0.8))
	await use(slides.get_node(^"Lamp") as Interactable, "the slide lamp")
	for i: int in LabFilesSlide.COUNT:
		await use(slides.get_node(^"Next") as Interactable, "the next slide")
		await physics_frames(24)
	equal(slides.number, 0, "round to the first slide")
	slides.light(false)
	LabFilesScreen.of(slides).dim(false)


func test_the_map_has_a_pin_for_every_floor() -> void:
	var map := await enter("FilesMap") as LabFilesMap
	for stop: Dictionary in Building.stops():
		if int(stop.get("storey", 0)) == 0 and stop.floor != "secret_lab":
			check(not map.report_for(int(stop.level)).is_empty(), "no report from level %d" % int(stop.level))
	await stand(map, Vector3(0, -map.position.y, 1.1))
	await use(map.get_node(^"Station") as Interactable, "the map")
	var picked := map.picked
	await press(&"right")
	check(map.picked != picked, "the next pin was not picked")
	(map.get_node(^"Station") as PropStation).leave()
	await physics_frames(10)


func test_the_safe_opens_from_what_the_room_says() -> void:
	var safe := await enter("FilesSafe") as LabFilesSafe
	await stand(safe, Vector3(0, 0, 0.95))
	await use(safe.get_node(^"Station") as Interactable, "the dial")
	await _dial_in([5, 5, 5], safe)
	check(safe.is_locked, "any number opens the safe")
	await wait_until(func() -> bool: return safe.entered.is_empty(), 4.0, "the safe to let go")
	await _dial_in(LabFilesSafe.ANSWER, safe)
	check(not safe.is_locked, "the right numbers don't open the safe")
	await physics_frames(20)
	await use(safe.find_child("Handle", true, false) as Interactable, "the handle")
	await physics_frames(100)
	check(safe.is_open, "the door is shut")
	await use(safe.find_child("Porch", true, false) as Interactable, "the porch switch")
	check(not LabFilesPorch.of(safe).is_on, "the porch light is on")
	await use(safe.find_child("Porch", true, false) as Interactable, "the porch switch")
	check(LabFilesPorch.of(safe).is_on, "the porch light is off")
	equal(int(Document.find("lab_files/roster").pages[0][2].text.replace("\n", " · ").split("·").size()), LabFilesSafe.ANSWER[2], "names of those who stayed")
	check(str(LabFilesSafe.ANSWER[1]) in String(Document.find("lab_files/model_plate").pages[0][0].text), "the model's plate has another width")


func _dial_in(numbers: Array, safe: LabFilesSafe) -> void:
	for number: int in numbers:
		while safe.pointing != number:
			await press(&"right" if posmod(number - safe.pointing, 60) < 30 else &"left")
		await press(&"interact")


func test_the_desk() -> void:
	var desk := await enter("FilesDesk") as LabFilesDesk
	await stand(desk, Vector3(0.2, 0, -1.05))
	desk.calls = 0
	desk._has_rung = false
	await wait_until(func() -> bool: return desk.is_ringing, 8.0, "the red telephone to ring")
	await use(desk.get_node(^"Telephone") as Interactable, "the telephone")
	check(not desk.is_ringing, "it rings on")
	await wait_until(func() -> bool: return desk._voice.is_speaking(), 3.0, "somebody to speak")
	await use(desk.get_node(^"Telephone") as Interactable, "the telephone")
	check(not desk._is_up, "it was not hung up")
	await use(desk.get_node(^"Lamp") as Interactable, "the lamp")
	check(not desk.lamp_on, "the lamp is on")
	await use(desk.get_node(^"Lamp") as Interactable, "the lamp")
	await use(desk.get_node(^"Dictation") as Interactable, "the dictation")
	check(desk._tape.is_speaking(), "the tape is silent")
	desk._tape.quiet()
	for i: int in [0, 1, 3, 4, 5]:
		await stand(desk, Vector3(0.575 if i < 3 else -0.575, 0, -1.3))
		var pull := desk.find_child("Drawer%d" % (i + 1), true, false) as Interactable
		await use(pull, "drawer %d" % (i + 1))
		await physics_frames(50)
		check(desk._open[i], "drawer %d is shut" % (i + 1))
		for thing: Interactable in desk._inside[i]:
			await use(thing, "%s in drawer %d" % [thing.name, i + 1])
			if thing is Document:
				await physics_frames(20)
				(thing as Document).leave()
				await physics_frames(20)
		await use(pull, "drawer %d" % (i + 1))
		await physics_frames(50)
	Hands.of(game.player).discard()


func test_the_last_drawer() -> void:
	var desk := await enter("FilesDesk") as LabFilesDesk
	await stand(desk, Vector3(0.575, 0, -1.3))
	var pull := desk.find_child("Drawer3", true, false) as Interactable
	await use(pull, "the last drawer")
	check(not desk._open[LabFilesDesk.LAST], "it opened too soon")
	for id: String in SecretLab.STAMPS:
		SecretLab.stamp(desk, id)
	check(desk.is_unlocked, "eight stamps don't open it")
	await physics_frames(60)
	check(desk._open[LabFilesDesk.LAST], "it did not slide out")
	Facts.announce(&"device_used", "ate:pie")
	for i: int in 9:
		game.floors.announce()
	desk._file.write()
	var words := JSON.stringify(desk._file.data.pages)
	check("Fed Specimen 9" in words and "Last. " in words, "the file leaves out what was done")
	check(String(Building.stop_at(51).name) in words, "the file does not know this floor")
	for page: Array in desk._file.data.pages:
		var drawn := DocumentPage.new(desk._file.data, desk._file.data.pages.find(page))
		add_child(drawn)
		await get_tree().process_frame
		await get_tree().process_frame
		check(drawn.column.get_combined_minimum_size().y + 2 * DocumentPage.MARGIN <= DocumentPage.pixels(desk._file.data).y, "page %s of the file is too long" % page[0])
		drawn.queue_free()
	await use(desk._file, "the file")
	await physics_frames(20)
	desk._file.leave()
	await physics_frames(20)
	await use(desk._key_use, "the key")
	check(Hands.has(desk, "lab_files_key"), "the key was not taken")
	Hands.of(game.player).discard()
	await wait_until(func() -> bool: return desk.is_ringing, 9.0, "the colonel to ring")
	desk._ring(false)


func test_the_rest_of_the_office_and_briefing_room() -> void:
	await enter("FilesDesk")
	for one: Array in [["FilesLiquor", "Bottle1", 0.8], ["FilesLiquor", "Siphon", 0.8], ["FilesModel", "Craft", 0.8], ["FilesGlobe", "Globe", 0.8], ["FilesWatch", "Watch", 0.75], ["FilesBarometer", "Dial", 0.8], ["FilesPorch", "Lantern", 0.8],
			["FilesCoat", "Pocket", 0.9], ["FilesCoat", "Hat", 0.9], ["FilesOfficeFlag", "Cloth", 0.8], ["FilesCabinetLeft", "Drawer2", 1.0], ["FilesCabinetLeft", "Drawer1", 1.0], ["FilesCabinetRight", "Drawer3", 1.0], ["FilesCabinetRight", "Drawer1", 1.0],
			["FilesCounter", "Cards", 0.9], ["FilesLectern", "Microphone", 0.8], ["FilesLectern", "Lamp", 0.8]]:
		var prop := await enter(one[0])
		await stand(prop, Vector3(0, -prop.position.y, one[2]))
		await physics_frames(60)
		await use(prop.find_child(one[1], true, false) as Interactable, "%s of %s" % [one[1], one[0]])
		await physics_frames(10)
	Hands.of(game.player).discard()


func test_the_model_follows_the_article() -> void:
	var model := await enter("FilesModel")
	lab().tell(&"flight", {"away": true})
	check(not model._craft.visible, "the model stayed when the Article left")
	lab().tell(&"flight", {"away": false})
	check(model._craft.visible, "the model did not come back")
	lab().tell(&"field", {"on": true})
	await physics_frames(90)
	check(model._craft.position.y > model.HOME.y + 0.03, "the model stayed down")
	lab().tell(&"field", {"on": false})


func test_things_are_remembered() -> void:
	await enter("FilesDesk")
	for node: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
		if String(node.name).begins_with("Files") and node.is_in_group(FloorManager.PERSIST):
			var state: Variant = JSON.parse_string(JSON.stringify(node.call(&"capture")))
			node.call(&"restore", state)
			equal(JSON.stringify(node.call(&"capture")).replace(".0", ""), JSON.stringify(state).replace(".0", ""), "what was saved of " + String(node.name))
