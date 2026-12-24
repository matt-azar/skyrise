extends TestSuite
## The study tables of the greenhouse: microscope, sand, bonsai, glass case and
## plant press.


func test_greenhouse_study_microscope_shows_every_slide() -> void:
	await start_game()
	var scope := _place("greenhouse_microscope")
	var station := scope.get_node(^"Station") as PropStation
	station.use(game.player)
	equal(game.player.station, station, "station in use")
	for i: int in 8:
		equal(scope.get(&"slide"), i, "slide on the stage")
		check(float(scope.call(&"softness")) > 0.005, "a new slide was already sharp")
		scope.call(&"sharpen")
		equal(scope.call(&"softness"), 0.0, "softness once focused")
		await press(&"right")
	equal(scope.get(&"slide"), 0, "slide after going round")
	await press(&"extra")
	equal(scope.get(&"power"), 0, "power cannot go below the lowest")
	await press(&"interact")
	await press(&"interact")
	equal(scope.get(&"power"), 2, "power after two turns")
	await press(&"leave")
	equal(game.player.station, null, "station after leaving")
	var saved: Variant = _through_json(scope.call(&"capture"))
	var other := _place("greenhouse_microscope")
	other.call(&"restore", saved)
	equal(other.get(&"power"), 2, "power after loading")


func test_greenhouse_study_microscope_windows_go_out() -> void:
	var scope := _place("greenhouse_microscope", self)
	var dark: PackedVector3Array = scope.get(&"_dark")
	check(scope.call(&"is_lit", Vector2(1, 1)), "the first window is dark")
	dark[0] = Vector3(1, 1, 1)
	scope.set(&"_dark", dark)
	check(not scope.call(&"is_lit", Vector2(1, 1)), "the window stayed lit")
	scope.queue_free()


func test_greenhouse_study_sand_keeps_what_is_drawn() -> void:
	var tray := _place("greenhouse_sand_garden", self)
	await get_tree().process_frame
	tray.call(&"smooth")
	await wait_until(func() -> bool: return not tray.get(&"smoothing"), 4.0, "the sand to lie flat")
	equal(tray.call(&"height_at", Vector2(0.0, 0.1)), 0.0, "height of smooth sand")
	tray.call(&"draw_path", PackedVector2Array([Vector2(-0.2, 0.1), Vector2(0.2, 0.1)]), 2)
	check(float(tray.call(&"height_at", Vector2(0.0, 0.1))) < -0.6, "the stick left no groove")
	# As busy as sand can be.
	for i: int in 30:
		tray.call(&"draw_path", PackedVector2Array([Vector2(-1, -0.5 + i * 0.033), Vector2(0, 0.5 - i * 0.033), Vector2(1, -0.5 + i * 0.033)]), i % 3)
	tray.call(&"draw_path", PackedVector2Array([Vector2(-0.2, 0.1), Vector2(0.2, 0.1)]), 2)
	var saved := _through_json(tray.call(&"capture"))
	check(JSON.stringify(saved).length() < 60000, "the sand takes %d bytes" % JSON.stringify(saved).length())
	var other := _place("greenhouse_sand_garden", self)
	other.call(&"restore", saved)
	check(float(other.call(&"height_at", Vector2(0.0, 0.1))) < -0.3, "the groove was not saved")
	# A rake pushed into a stone goes round it.
	var clear: Vector2 = tray.call(&"_keep_clear", Vector2(-0.46, -0.08), 0.05)
	check(clear.distance_to(Vector2(-0.46, -0.1)) > 0.15, "the rake went through a stone")
	for prop: Prop in [tray, other]:
		prop.queue_free()


func test_greenhouse_study_sand_changes_between_visits() -> void:
	Save.reset()
	var changed := 0
	for visit: int in range(2, 10):
		Garden.of(self).visits = visit
		var tray := _place("greenhouse_sand_garden", self)
		var before := (tray.get(&"_heights") as PackedByteArray).duplicate()
		tray.set(&"_visit", visit - 1)
		await get_tree().process_frame
		changed += int(before != tray.get(&"_heights"))
		tray.queue_free()
	check(changed >= 2 and changed < 8, "%d of 8 visits left a mark" % changed)


func test_greenhouse_study_bonsai_is_clipped_and_grows_back() -> void:
	Save.reset()
	for style: String in BonsaiTree.STYLES:
		var tree := BonsaiTree.new(style, 2)
		var leaves := floori(tree.tuft.surface_get_array_index_len(0) / 3.0) * tree.tufts.size()
		var wood := floori(tree.wood.surface_get_array_len(0) / 3.0)
		if tree.wood.surface_get_array_index_len(0) > 0:
			wood = floori(tree.wood.surface_get_array_index_len(0) / 3.0)
		check(leaves + wood < 17000, "%s has %d triangles of leaves and %d of wood" % [style, leaves, wood])
	var bonsai := _place("greenhouse_bonsai", self)
	var cut: int = bonsai.call(&"clip", 0)
	check(cut > 0, "nothing was clipped")
	check((bonsai.get(&"growth") as PackedFloat32Array)[0] < 0.5, "the tuft is as long as before")
	bonsai.call(&"set_process", true)
	await wait_until(func() -> bool: return int(bonsai.get(&"fallen")) == cut * 2, 6.0, "the leaves to land")
	var saved := _through_json(bonsai.call(&"capture"))
	var other := _place("greenhouse_bonsai", self)
	other.call(&"restore", saved)
	check((other.get(&"growth") as PackedFloat32Array)[0] < 0.5, "the clipping was forgotten")
	equal(other.get(&"fallen"), cut * 2, "leaves on the slab after loading")
	other.call(&"grow", 12.0)
	equal((other.get(&"growth") as PackedFloat32Array)[0], 1.0, "growth after a long while")
	other.call(&"sweep")
	equal(other.get(&"fallen"), 0, "leaves after sweeping")
	for prop: Prop in [bonsai, other]:
		prop.queue_free()


func test_greenhouse_study_glass_case_weather() -> void:
	Save.reset()
	var case := _place("greenhouse_terrarium", self)
	for wanted: int in [1, 2, 3, 4, 0]:
		case.call(&"turn_crank")
		equal(case.get(&"weather"), wanted, "weather after a turn")
	case.call(&"turn_crank")
	var other := _place("greenhouse_terrarium", self)
	other.call(&"restore", _through_json(case.call(&"capture")))
	equal(other.get(&"weather"), 1, "weather after loading")
	equal(case.call(&"place_of_coat", 1), 0, "where the coat hangs at first")
	equal(case.call(&"place_of_coat", 3), 0, "where the coat hangs on the third visit")
	equal(case.call(&"place_of_coat", 4), 1, "where the coat hangs on the fourth visit")
	equal(case.call(&"place_of_coat", 500), 5, "where the coat ends up")
	for prop: Prop in [case, other]:
		prop.queue_free()


func test_greenhouse_study_press_fills_the_album() -> void:
	await start_game()
	var press_table := _place("greenhouse_plant_press")
	var album := press_table.get_node(^"Album") as PressedAlbum
	equal(album.pages.size(), 6, "old pressings")
	Hands.of(game.player).take(Held.new(&"greenhouse_flower:poppy:cup", "Field poppy"))
	press_table.call(&"_use_press", game.player)
	equal(Hands.of(game.player).item, null, "in hand while pressing")
	await wait_until(func() -> bool: return album.pages.size() == 7, 6.0, "the flower to be pressed")
	equal(album.pages[6].kind, "poppy", "kind on the new page")
	equal(album.spread, 3, "the album lies open at the new page")
	album.use(game.player)
	check(album.turn(-1), "the page would not turn")
	album.leave()
	var saved := _through_json(press_table.call(&"capture"))
	var other := _place("greenhouse_plant_press")
	other.call(&"restore", saved)
	equal((other.get_node(^"Album") as PressedAlbum).pages.size(), 7, "pressings after loading")
	# Any kind and form somebody thinks of can be drawn.
	for kind: String in ["poppy:cup", "zzz:unheard_of", "blue_bell:open", "orchid", "fern:frond", ""]:
		var flower := Held.new(StringName("greenhouse_flower:" + kind), "Flower")
		press_table.call(&"add_flower", flower)
		flower.free()
	await get_tree().process_frame


func _place(kind: String, parent: Node = null) -> Prop:
	var prop := (load("res://game/props/generated/%s.tscn" % kind) as PackedScene).instantiate() as Prop
	(parent if parent != null else game.floors.floor_root).add_child(prop)
	return prop


## What a value looks like after it has been in the save.
func _through_json(value: Variant) -> Dictionary:
	return JSON.parse_string(JSON.stringify(value))
