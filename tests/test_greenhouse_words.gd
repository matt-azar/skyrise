extends TestSuite
## The greenhouse's furniture, tools, signs and audio guide.

const KINDS := "res://data/props/greenhouse_words.json"


func test_greenhouse_words_every_prop_opens() -> void:
	for kind: String in (Building.read_json(KINDS).props as Dictionary):
		if not kind.begins_with("greenhouse_"):
			continue
		var prop := _make(kind)
		add_child(prop)
		check(prop.is_inside_tree(), kind + " did not open")
		if prop.has_method(&"capture"):
			var state: Variant = JSON.parse_string(JSON.stringify(prop.call(&"capture")))
			prop.call(&"restore", state)
		await get_tree().process_frame
		prop.queue_free()
	await get_tree().process_frame


func test_greenhouse_words_cabinets_type_and_signs() -> void:
	for kind: String in ["greenhouse_specimen_drawers", "greenhouse_seed_vault"]:
		var cabinet := _make(kind)
		add_child(cabinet)
		cabinet.call(&"open", 4)
		equal(cabinet.call(&"capture"), 4, kind + " open one")
		cabinet.call(&"open", 9, true)
		equal(cabinet.call(&"capture"), 9, kind + " open one after another")
		var open_things: Array = (cabinet.get(&"_inside") as Array).filter(func(thing: Variant) -> bool: return thing != null)
		check(open_things.size() <= 2, kind + " keeps things in shut drawers")
		cabinet.call(&"restore", -1.0)
		equal(cabinet.call(&"capture"), -1, kind + " shut")
		cabinet.queue_free()
	var machine := _make("greenhouse_typewriter")
	add_child(machine)
	for i: int in 400:
		machine.call(&"strike")
	check(int(machine.get(&"sheet")) > 0, "the typewriter never took a fresh sheet")
	machine.queue_free()
	var here := 0
	for spot: int in 4:
		var gnome := _make("greenhouse_gnome")
		gnome.set(&"spot", spot)
		gnome.set(&"spots", 4)
		add_child(gnome)
		here += 1 if gnome.call(&"is_here") else 0
		gnome.queue_free()
	equal(here, 1, "gnomes at once")
	var swing := _make("greenhouse_swing")
	add_child(swing)
	swing.set(&"_speed", 0.4)
	swing.set_process(true)
	for i: int in 20:
		await get_tree().process_frame
	check(absf(float(swing.call(&"swing_angle"))) > 0.0001, "the swing hangs still")
	swing.queue_free()
	Captions.hush(self)


func test_greenhouse_words_in_hand() -> void:
	await start_game()
	var player := game.player
	var place := game.floors.floor_root
	var spade := _make("greenhouse_spade")
	place.add_child(spade)
	_handle(spade).use(player)
	check(Hands.has(self, "greenhouse_spade"), "no spade in hand")
	check(not _handle(spade).enabled, "the spade can be taken twice")
	var bed := _make("greenhouse_planter_box")
	place.add_child(bed)
	check(spade.get_script().call(&"is_soft", bed), "the planter is not soft")
	check(not spade.get_script().call(&"is_soft", _make_on("greenhouse_plinth", place)), "the plinth is soft")
	bed.global_position = player.global_position + Vector3(0, 0, -0.75)
	await look_at_point(bed.global_position + Vector3(0, 0.38, 0))
	for i: int in 3:
		await get_tree().process_frame # The camera follows the player's turn.
	Hands.of(player).item.on_use.call(player)
	equal(int(Garden.of(bed).value(&"dug", 0)), 1, "things dug up")
	var hose := _make("greenhouse_hose")
	place.add_child(hose)
	hose.global_position = player.global_position + Vector3(0, 1.2, 1.0)
	_handle(hose).use(player)
	check(Hands.has(self, "greenhouse_hose"), "no hose in hand")
	Hands.of(player).item.on_use.call(player)
	check(hose.call(&"is_spraying"), "the hose is dry")
	hose.set(&"_since", 1.0)
	await get_tree().process_frame
	player.place(player.global_position + Vector3(0, 0, 30), 0.0, 0.0)
	await get_tree().process_frame
	await get_tree().process_frame
	check(not Hands.has(self, "greenhouse_hose"), "the hose is too long")
	var swing := _make_on("greenhouse_swing", place)
	swing.global_position = player.global_position + Vector3(0, 0, -1)
	var seat := swing.find_children("*", "Seat", false, false)[0] as Seat
	seat.use(player)
	equal(player.seat, seat, "sitting on the swing")
	player.stand()
	var post := _make("greenhouse_audio_post")
	post.set(&"stop", 3)
	place.add_child(post)
	post.global_position = player.global_position
	_handle(post).use(player)
	check(post.call(&"is_playing"), "the audio guide is silent")
	equal(Captions.showing(self), Voice.text_of("greenhouse/stop_3"), "subtitle")
	_handle(post).use(player)
	check(not post.call(&"is_playing"), "the audio guide will not stop")


func _make(kind: String) -> StaticBody3D:
	return (load("res://game/props/generated/%s.tscn" % kind) as PackedScene).instantiate() as StaticBody3D


func _make_on(kind: String, place: Node3D) -> StaticBody3D:
	var made := _make(kind)
	place.add_child(made)
	return made


func _handle(prop: Node) -> Interactable:
	return prop.find_children("*", "Interactable", true, false)[0] as Interactable


func test_greenhouse_words_every_picture_exists() -> void:
	var about: Dictionary = Building.read_json("res://data/greenhouse_pictures.json")
	for art: String in about:
		var entry: Dictionary = about[art]
		check(not (entry.lines as Array).is_empty(), art + " has nothing to say")
		for file: String in entry.get("files", [art]):
			check(ResourceLoader.exists("res://art/pictures/greenhouse/%s.jpg" % file), file + " has no picture")
	var hung := 0
	for prop: Dictionary in (Building.read_json("res://data/floors/greenhouse.json") as Dictionary).props:
		if prop.kind == "greenhouse_picture":
			hung += 1
			check(about.has((prop.set as Dictionary).art), "%s shows an unknown picture" % prop.id)
	check(hung >= about.size() - 1, "most of the pictures hang somewhere")
