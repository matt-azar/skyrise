extends TestSuite
## What the whole Merrow House shares: its spirits, lanterns, veils, pictures,
## hauntings and the wake.


func test_haunted_house_spirits_rest() -> void:
	var house := await _enter()
	var heard: Array[String] = []
	house.news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"rested": # A table bell may ring by itself at any moment.
			heard.append("%s %s" % [what, about.get("spirit", "")]))
	house.rest("pip")
	house.rest("pip")
	house.rest("nobody")
	equal(heard, ["rested pip"] as Array[String], "news of a rest")
	equal([house.rested_count(), house.is_rested("pip"), house.is_rested("finch")], [1, true, false], "who rests")
	check(house.is_restless(), "the house went quiet too soon")
	await wait_until(func() -> bool: return Captions.showing(house).contains("looking for me"), 4.0, "Pip's goodbye")
	var saved: Variant = house.capture()
	house.memory = {}
	house.restore(JSON.parse_string(JSON.stringify(saved)))
	check(house.is_rested("pip"), "Pip was forgotten")
	house.memory["wake"] = true
	check(house.is_at_peace() and not house.is_restless(), "no peace after the wake")


func test_haunted_house_lantern_and_veil() -> void:
	var house := await _enter()
	var hook := _prop("HouseLanternYard") as HauntedLanternHook
	var handle := hook.find_children("*", "Interactable", true, false)[0] as Interactable
	handle.use(game.player)
	check(Hands.has(house, HauntedLantern.ID), "no lantern in hand")
	check(not hook._shown.visible, "the lantern still hangs there")
	var hidden := Node3D.new()
	var mark := MeshInstance3D.new()
	mark.mesh = BoxMesh.new()
	hidden.add_child(mark)
	var latch := Interactable.new()
	hidden.add_child(latch)
	var ghost := HauntedGhost.new()
	ghost.who = "pip"
	hidden.add_child(ghost)
	house.get_parent().add_child(hidden)
	hidden.global_position = game.player.global_position + Vector3(0, 1, 1.5)
	ghost.appear(0.0, 1.0)
	var veil := HauntedVeil.over(hidden)
	await settle()
	check(not mark.visible and not latch.enabled and not ghost.visible, "veiled things show without spirit light")
	var lantern := Hands.carried(house) as HauntedLantern
	lantern.on_use.call(game.player)
	check(lantern.is_spirit, "the shutter did not turn")
	await wait_until(func() -> bool: return veil.amount > 0.95, 3.0, "the veil to lift")
	check(mark.visible and latch.enabled and ghost.visible, "still veiled in spirit light")
	lantern.on_use.call(game.player)
	await wait_until(func() -> bool: return veil.amount < 0.05, 3.0, "the veil to fall")
	handle.use(game.player)
	check(not Hands.has(house, HauntedLantern.ID), "the lantern was not hung back")
	check(hook._shown.visible, "the hook is empty")
	handle.use(game.player)
	check(Hands.has(house, HauntedLantern.ID), "the lantern cannot be taken again")


func test_haunted_house_ghosts() -> void:
	var house := await _enter()
	for id: String in (HauntedHouse.data().spirits as Dictionary).keys() + ["stranger"]:
		var ghost := HauntedGhost.add_to(house.get_parent() as Node3D, id)
		check(not ghost.visible and not ghost.is_here(), id + " is here before appearing")
		for pose: StringName in [&"sitting", &"reaching", &"dancing", &"bowing", &"standing"]:
			ghost.pose = pose
			var mesh := ghost._figure.mesh as ArrayMesh
			var triangles: int = mesh.surface_get_array_index_len(0) / 3
			check(triangles > 8000 and triangles < 14000, "%s %s has %d triangles" % [id, pose, triangles])
		ghost.watches = true
		ghost.appear(0.0)
		check(ghost.is_here(), id + " did not appear")
		await get_tree().process_frame
		ghost.fade(0.0)
		check(not ghost.visible, id + " did not fade")
		ghost.queue_free()


func test_haunted_house_hauntings() -> void:
	var house := await _enter()
	var director := house.get_parent().get_node(^"Hauntings") as HauntedDirector
	var ran := 0
	for at: Vector3 in [Vector3(-8, 4, 11), Vector3(0, 4, 8.6), Vector3(-19, 8, -6.2), Vector3(0, 0, 4), Vector3(0, 12, 5)]:
		for yaw: float in [PI / 2.0, -PI / 2.0]:
			game.player.place(_floor().to_global(at + Vector3.UP * 0.03), yaw, 0.0)
			await physics_frames(3)
			for id: String in director.events:
				if director.play(id):
					ran += 1
			await get_tree().create_timer(0.4).timeout
	check(ran > 44, "only %d hauntings found a place" % ran)
	game.player.place(_floor().to_global(Vector3(14, 8.03, -6.2)), PI / 2.0, 0.0) # Every door is in a side wall.
	await physics_frames(3)
	check(director.play("figure"), "no figure in the upstairs corridor")
	for id: String in director.events:
		director.lately.clear()
		var event := director.events[id]
		house.memory = {"quiet": true}
		check(not event.sudden or not director.may(id), id + " is sudden on a quiet night")
		house.memory = {"wake": true}
		equal(director.may(id), event.after != "no", id + " after the wake")
	house.memory = {}
	director.lately.assign(["steps", "door"])
	for i: int in 12:
		var before := director.lately.slice(-2)
		if director.happen():
			check(not director.lately[-1] in before, director.lately[-1] + " happened twice in a row")
	house.tell(&"knock", {"at": game.player.global_position, "count": 3})
	await get_tree().create_timer(3.5).timeout


func test_haunted_house_ball() -> void:
	var house := await _enter()
	var ball := HauntedBall.drop(house.get_parent().get_node(^"Hauntings") as Node3D)
	await wait_until(func() -> bool: return ball.is_still, 16.0, "the ball to come down")
	check(absf(ball.global_position.y - Building.elevation(66)) < 0.1, "the ball did not reach the hall floor")
	(ball.find_children("*", "Interactable", true, false)[0] as Interactable).use(game.player)
	check(Hands.has(house, HauntedBall.ID), "no ball in hand")
	Hands.carried(house).on_use.call(game.player)
	await get_tree().create_timer(0.7).timeout


func test_haunted_house_pictures() -> void:
	await _enter()
	var labels := Building.read_json(HauntedPicture.LABELS)
	var sources := FileAccess.get_file_as_string("res://docs/assets.csv")
	for work: String in labels:
		check(sources.contains("art/pictures/haunted/%s.jpg," % work), work + " is not in docs/assets.csv")
	var hung := _props().get_children().filter(func(prop: Node) -> bool: return prop is HauntedPicture)
	check(hung.size() >= 45, "only %d pictures" % hung.size())
	for picture: HauntedPicture in hung:
		check(labels.has(picture.work), picture.work + " has no label")
		check(not picture.follows or picture._watching != null, picture.work + " has no eyes to follow with")
	var crooked := _prop("HousePictureAmazone") as HauntedPicture
	(crooked.get_node(^"Station") as PropStation).use(game.player)
	check(crooked.straight, "it still hangs crooked")
	await press(&"leave")
	var watcher := _prop("HousePicturePhoenix") as HauntedPicture
	game.player.place(watcher.to_global(Vector3(1.2, -1.68, 1.2)), PI)
	await wait_until(func() -> bool: return watcher.gaze.x > 0.4, 4.0, "the eyes to follow")


func test_haunted_house_wake() -> void:
	var house := await _enter()
	var wake := house.get_parent().get_node(^"Wake") as HauntedWake
	var news: Array[StringName] = []
	house.news.connect(func(what: StringName, _about: Dictionary) -> void: news.append(what))
	house.tell(&"wake")
	house.tell(&"wake")
	check(wake.is_running and HauntedWake.is_on(house), "no wake")
	equal(wake._dancers.size(), 7, "ghosts at the wake")
	check(house.is_at_peace(), "no peace after the wake began")
	check(not (house.get_parent().get_node(^"Hauntings") as HauntedDirector).happen(), "a haunting during the wake")
	wake.time = HauntedWake.GATHER - 0.1
	await wait_until(func() -> bool: return wake._music.playing, 2.0, "the music")
	for moment: float in [12.0, 40.0, 70.0]:
		wake.time = moment
		await physics_frames(4)
		for id: String in wake._dancers:
			var at := _floor().to_local(wake._dancers[id].global_position)
			check(at.x > -3.6 and at.x < 3.6 and at.z > 7.6 and at.z < 14.9, "%s left the hall at %s" % [id, at])
	wake.time = HauntedWake.GATHER + HauntedWake.LAST_TURN
	await get_tree().create_timer(3.0).timeout
	check(wake._dancers["josiah"].bowed > 0.3, "Josiah did not bow")
	await wait_until(func() -> bool: return not wake.is_running, 10.0, "the wake to end")
	check(&"wake_over" in news, "nobody was told it is over")
	house.tell(&"wake") # It can be held again.
	check(wake.is_running, "no second wake")
	wake.finish(true)
	await settle()


## Loads the floor and stands the player in the hall.
func _enter() -> HauntedHouse:
	await start_game()
	await game.floors.load_floor(66)
	game.player.place(_floor().to_global(Vector3(0, 4.03, 8.6)), PI, 0.0)
	await physics_frames(3)
	return HauntedHouse.of(_floor())


func _floor() -> Node3D:
	return game.floors.floor_root as Node3D


func _props() -> Node:
	return _floor().get_node(^"Generated/Props")


func _prop(id: String) -> Node:
	var found := _props().get_node_or_null(NodePath(id))
	check(found != null, "no " + id)
	return found
