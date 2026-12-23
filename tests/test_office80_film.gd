extends TestSuite
## Microfilm, its cabinet and reader, and the slide show.

const KINDS := "res://game/props/generated/office80_%s.tscn"

var _player: Player


func test_office80_film_pages_fit() -> void:
	var labels := (Office80NewsPage.data().drawers as Array).map(func(drawer: Dictionary) -> String: return drawer.label)
	var pages := 0
	for reel: String in Office80NewsPage.reels():
		check(Office80NewsPage.reels()[reel].drawer in labels, "no drawer for reel " + reel)
		for frame: int in Office80NewsPage.frames(reel):
			var page := Office80NewsPage.new(reel, frame)
			check(page.overflow <= 0.0, "%s page %d is %d pixels too tall" % [reel, frame, page.overflow])
			check(page.hole < 220.0, "%s page %d has a hole of %d" % [reel, frame, page.hole])
			for item: Array in page.printed:
				if (item[1] as Dictionary).has("art"):
					var art := Office80NewsArt.new(item[1])
					check(art.has_method("_draw_" + String(item[1].art)), "no picture called " + String(item[1].art))
					art.free()
			pages += 1
			page.free()
	check(pages >= 40, "only %d pages" % pages)


func test_office80_film_copies_fit() -> void:
	var reader := load("res://game/props/office80/microfilm_reader.gd") as GDScript
	var copies := []
	for reel: String in Office80NewsPage.reels():
		var page := Office80NewsPage.new(reel, 1 + reel.length() % 3)
		for item: Array in page.printed:
			var sheet: Dictionary = reader.make_sheet(reel, 1, page.copy_of((item[0] as Rect2).get_center()))
			for number: int in (sheet.pages as Array).size():
				var copy := DocumentPage.new(sheet, number)
				add_child(copy)
				copies.append([copy, "copy of %s at %s" % [reel, item[0]]])
		page.free()
	await get_tree().process_frame
	await get_tree().process_frame
	for item: Array in copies:
		var copy: DocumentPage = item[0]
		var room := copy.size - Vector2.ONE * DocumentPage.MARGIN * 1.4
		var used := copy.column.get_combined_minimum_size() + Vector2(0, DocumentPage.MARGIN)
		check(used.y <= room.y and used.x <= room.x, "%s needs %s of %s" % [item[1], used, room])
		copy.queue_free()


func test_office80_film_reader_takes_a_reel_and_keeps_its_place() -> void:
	_add_player()
	Facts.restore({})
	var cabinet := _add("film_cabinet")
	var reader := _add("microfilm_reader")
	var drawers: Array = Office80NewsPage.data().drawers
	for i: int in drawers.size():
		if drawers[i].label == Office80NewsPage.reels()["1931"].drawer:
			cabinet.call(&"pull", i)
	(cabinet.get(&"_spots")["1931"] as Interactable).use(_player)
	equal(Office80Microfilm.reel_of(Hands.of(_player).item), "1931", "reel in hand")
	var station := reader.get_node(^"Station") as PropStation
	station.use(_player)
	equal(Hands.of(_player).item, null, "hands after loading")
	equal(reader.get(&"reel"), "1931", "reel in the machine")
	await wait_until(func() -> bool: return reader.get(&"state") == 2, 6.0, "the film to be threaded")
	reader.set(&"frame", 3.0)
	reader.call(&"magnify", 2.0)
	reader.call(&"copy_page")
	await get_tree().process_frame
	station.leave()
	var saved: Dictionary = reader.call(&"capture")
	reader.free()
	reader = _add("microfilm_reader")
	reader.call(&"restore", saved)
	equal(reader.get(&"reel"), "1931", "reel after loading a save")
	check(absf(float(reader.get(&"frame")) - 3.0) < 0.1, "the reel lost its place")
	check(not cabinet.call(&"_is_out", "1947"), "a reel went missing")
	check(cabinet.call(&"_is_out", "1931"), "one reel is in two places")
	_clean([cabinet, reader])


func test_office80_film_slide_show() -> void:
	_add_player()
	var projector := _add("slide_projector")
	var screen := _add("projector_screen")
	screen.position = Vector3(-0.12, 0, 0.2 + 3.45)
	screen.rotation.y = PI
	await get_tree().process_frame
	check(projector.call(&"aim_report").good, "the projector misses its screen: %s" % projector.call(&"aim_report"))
	projector.call(&"switch", true)
	await wait_until(func() -> bool: return projector.get(&"slide") == 0 and not projector.get(&"_changing"), 4.0, "the first slide")
	check(Captions.showing(projector).begins_with("Hello"), "the narrator is silent")
	projector.call(&"step", 1)
	await wait_until(func() -> bool: return projector.get(&"slide") == 1, 2.0, "the next slide")
	# When the narrator is done it goes on by itself, and after the last slide it stops and can start over.
	Engine.time_scale = 6.0
	projector.call(&"_on_said", "")
	await wait_until(func() -> bool: return projector.get(&"slide") == 2, 3.0, "the slide after the beep")
	await wait_until(func() -> bool: return not projector.get(&"_changing"), 2.0, "the slide to drop")
	projector.set(&"slide", Office80Slide.slides().size() - 1)
	projector.call(&"step", 1)
	await wait_until(func() -> bool: return not projector.get(&"on"), 4.0, "the end of the show")
	Engine.time_scale = 1.0
	check(Facts.has("office80.slides_seen"), "nobody saw the slides")
	projector.call(&"switch", true)
	equal(projector.get(&"slide"), -1, "slide after starting over")
	projector.call(&"switch", false)
	for i: int in Office80Slide.slides().size():
		var page := Office80Slide.new(i)
		check(page.has_method("_draw_" + String(Office80Slide.slides()[i].art)), "slide %d has no picture" % (i + 1))
		check(not Voice.text_of("office80_film/" + String(Office80Slide.slides()[i].voice)).is_empty(), "slide %d has no words" % (i + 1))
		page.free()
	_clean([projector, screen])


func _add_player() -> void:
	_player = (load("res://game/core/player.tscn") as PackedScene).instantiate() as Player
	add_child(_player)
	_player.set_physics_process(false)


func _add(kind: String) -> Node3D:
	var made := (load(KINDS % kind) as PackedScene).instantiate() as Node3D
	add_child(made)
	return made


func _clean(things: Array) -> void:
	for thing: Node in things:
		thing.queue_free()
	_player.queue_free()
	await get_tree().process_frame
