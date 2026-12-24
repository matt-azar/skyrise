extends TestSuite
## The makeup room, the star's dressing room and the sound effects stage.


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node("Generated/Props/" + id) as Prop


func _arrive(level: int) -> void:
	await start_game()
	await game.floors.load_floor(level)
	game.elevator.place_at(level)
	await physics_frames(2)


func test_mirrors_show_the_room_one_at_a_time() -> void:
	await _arrive(45)
	var ground := Building.elevation(45)
	var mirrors := TvMirrors.of(_prop("MirrorDesk1"))
	var second := _prop("MirrorDesk2").get(&"mirror") as TvMirror
	game.player.place(Vector3(11.4, ground + 0.02, -11.95), PI / 2.0, 0.0) # Three metres off and more.
	await physics_frames(20)
	equal(mirrors.chosen, null, "a mirror drawn for someone far away")
	game.player.place(Vector3(9.9, ground + 0.02, -11.95), PI / 2.0, 0.0)
	await wait_until(func() -> bool: return mirrors.chosen == second and second.live > 0.9, 3.0, "the middle mirror")
	var camera := mirrors.get_node(^"Glass").get_child(0) as Camera3D
	equal(camera.cull_mask & (TvNet.OUTDOORS | TvMirror.LAYER), 0, "the city or a mirror in a mirror")
	check(second.to_local(camera.global_position).z < -1.0, "the mirror looks from the wrong side")
	game.player.place(Vector3(9.9, ground + 0.02, -11.95), -PI / 2.0, 0.0)
	await wait_until(func() -> bool: return mirrors.chosen == null, 3.0, "the mirror to rest behind the player")
	equal((mirrors.get_node(^"Glass") as SubViewport).render_target_update_mode, SubViewport.UPDATE_DISABLED, "drawing with nobody looking")


func test_lipstick_and_wigs_are_remembered() -> void:
	await _arrive(45)
	var desk := _prop("MirrorDesk1")
	var mirror := desk.get(&"mirror") as TvMirror
	mirror.start_stroke(1, Vector2(100, 100))
	for i: int in 10:
		mirror.add_to_stroke(Vector2(100 + i * 12, 100 + i * 5))
	var ink := mirror.get(&"_ink") as Image
	check(ink.get_pixel(150, 121).a > 0.5, "the lipstick left no mark")
	# A hat goes from one head to another.
	var stands := _prop("Wigs")
	var heads: Array = stands.get(&"_handles")
	(heads[4] as Interactable).use(game.player)
	check(Hands.has(stands, "worn:felt"), "the felt hat is not in hand")
	(heads[0] as Interactable).use(game.player)
	equal(Hands.of(game.player).item, null, "in hand after hanging up the hat")
	(heads[1] as Interactable).use(game.player) # The sun hat goes astray.
	check(Hands.has(stands, "worn:sun"), "the sun hat is not in hand")
	Hands.of(game.player).discard()
	await game.floors.load_floor(1)
	await game.floors.load_floor(45)
	await physics_frames(2)
	mirror = _prop("MirrorDesk1").get(&"mirror") as TvMirror
	equal(mirror.strokes.size(), 1, "lines on the mirror after coming back")
	check((mirror.get(&"_ink") as Image).get_pixel(150, 121).a > 0.5, "the mark is gone")
	var worn: Array = _prop("Wigs").get(&"worn")
	equal([worn[0].get("hat"), worn[4].has("hat"), worn[1].get("hat")], ["felt", false, "sun"], "the hats after coming back")
	(_prop("MirrorDesk1").get(&"mirror") as TvMirror).wipe()
	check((_prop("MirrorDesk1").get(&"mirror") as TvMirror).strokes.is_empty(), "the mirror will not wipe clean")
	await physics_frames(3)


func test_every_dressing_thing_answers() -> void:
	await _arrive(45)
	for node: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
		for each: Node in node.find_children("*", "Area3D", true, false):
			var thing := each as Interactable
			if thing is Seat or thing is ActivityStation or not is_instance_valid(thing) or not thing.enabled:
				continue
			check(not thing.prompt.is_empty() and thing.prompt != "Use", "%s has no prompt" % thing.get_path())
			thing.use(game.player)
	await get_tree().create_timer(1.5).timeout
	Hands.of(game.player).discard()
	var star := _prop("DoorStar")
	equal(star.get_child_count(), 0, "parts of the star not on the door")


func test_a_take_is_recorded_and_played_back() -> void:
	await _arrive(46)
	var stage := _prop("FoleyTable")
	var station := stage.get_node(^"Station") as PropStation
	game.player.place(stage.to_global(Vector3(0, 0.02, 0.9)), PI)
	station.use(game.player)
	await press(&"fire")
	equal(stage.get(&"state"), 1, "rolling")
	var cues: Array = NightPorter.REELS[0].cues
	for cue: Array in cues:
		stage.set(&"time", float(cue[0]) + 0.1)
		stage.call(&"hit", int(cue[1]) - 1)
	var takes: Array = stage.get(&"takes")
	equal((takes[0] as Array).size(), cues.size(), "sounds on the tape")
	stage.set(&"time", 40.0)
	await get_tree().process_frame
	await get_tree().process_frame
	equal(stage.get(&"state"), 2, "playing back")
	equal(stage.get(&"landed"), 1.0, "marks met")
	var props: Array = stage.get(&"_props")
	var before: int = (props[2] as TvFoleyProp).struck
	stage.set(&"time", 9.0)
	await get_tree().process_frame
	check((props[2] as TvFoleyProp).struck > before, "the bell did not play back")
	stage.set(&"time", 40.0)
	await get_tree().process_frame
	await get_tree().process_frame
	equal(stage.get(&"state"), 0, "at rest")
	check(not Captions.showing(stage).is_empty(), "no kind word")
	station.leave()
	var recorder := _prop("FoleyConsole")
	(recorder.get(&"_button") as Interactable).use(game.player)
	equal(stage.get(&"state"), 2, "the recorder plays the take")
	var saved: Variant = stage.call(&"capture")
	stage.call(&"stop")
	stage.set(&"takes", [[], [], []])
	stage.call(&"restore", saved)
	equal(((stage.get(&"takes") as Array)[0] as Array).size(), cues.size(), "the take after coming back")


func test_foley_props_and_trays_sound() -> void:
	await _arrive(46)
	for reel: Dictionary in NightPorter.REELS:
		var last := 0.0
		for cue: Array in reel.cues:
			check(float(cue[0]) > last and float(cue[0]) < float(reel.length) - 1.0 and int(cue[1]) in range(1, 7), "%s: a bad mark at %s" % [reel.title, cue])
			last = cue[0]
	for node: Node in game.floors.floor_root.find_children("*", "TvFoleyProp", true, false):
		(node as TvFoleyProp).strike()
	for id: String in ["DoorWall", "FoleyConsole"]:
		for each: Node in _prop(id).find_children("*", "Interactable", true, false):
			if not each is ActivityStation:
				(each as Interactable).use(game.player)
	await get_tree().create_timer(1.3).timeout
	var trays := _prop("FoleyTrays")
	game.player.place(trays.global_position + Vector3(-1.47, 0.02, 0.3), 0.0)
	await physics_frames(2)
	game.player.stepped.emit(2.6)
	equal(trays.get(&"stepped_in"), "gravel", "the tray underfoot")
	var wind := _prop("WindMachine")
	var crank := wind.get_node(^"Station") as PropStation
	crank.use(game.player)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_press(&"fire")
	await get_tree().create_timer(1.2).timeout
	check(float(wind.get(&"speed")) > 2.0, "the wind machine is stiff")
	Input.action_release(&"fire")
	crank.leave()
