extends TestSuite
## The collector's things in the arcade do what their prompts say.


func test_arcade_decor_television_plays_every_cartridge() -> void:
	var set_up := await _place("memo_tv")
	equal(set_up.get(&"inside"), "night_watch", "cartridge left in the slot")
	for id: String in ArcadeMemories.PLAYABLE:
		set_up.call(&"eject")
		await get_tree().process_frame
		equal(set_up.get(&"screen"), null, "picture with nothing in the slot")
		set_up.call(&"insert", id)
		await get_tree().process_frame
		var screen := set_up.get(&"screen") as TVScreen
		check(screen != null, id + " did not start")
		equal(screen.machine, id, "game on the television")
		check(screen.screen_size.x <= 0.441 and screen.screen_size.y <= 0.331, id + " is larger than the tube")
	set_up.call(&"_use_power", null)
	equal(set_up.get(&"screen"), null, "picture with the power off")


func test_arcade_decor_television_remembers_and_refuses_old_cartridges() -> void:
	var set_up := await _place("memo_tv")
	set_up.call(&"eject")
	set_up.call(&"insert", "laundromat")
	equal(set_up.get(&"screen"), null, "a shelf cartridge played")
	var state: Dictionary = set_up.call(&"capture")
	set_up.free()
	set_up = await _place("memo_tv")
	set_up.call(&"restore", state)
	equal(set_up.get(&"inside"), "laundromat", "restored cartridge")
	set_up.call(&"restore", {"inside": "no_such_game", "on": false})
	equal(set_up.get(&"inside"), "", "cartridge from a bad save")
	check(not bool(set_up.get(&"is_on")), "restored power")


## With a player: sit down, take a cartridge, swap it and play.
func test_arcade_decor_cartridges_go_from_rack_to_screen() -> void:
	await start_game()
	await ride_to(12)
	var player := game.player
	var set_up := _prop("MemoTv") as ArcadeStock
	var cushion := _prop("MemoCushion")
	player.place(cushion.global_position + Vector3(0.95, 0.02, 0), PI / 2.0, -0.6)
	await physics_frames(3)
	(cushion.get_node(^"Seat1") as Seat).use(player)
	await get_tree().create_timer(0.7).timeout
	check(player.seat != null, "could not sit on the cushion")
	var piece := set_up.find_piece(&"cartridge:moth_hour")
	await _look_and_use(piece.handle, "the cartridge from the cushion")
	check(Hands.has(self, "cartridge:moth_hour"), "the cartridge is not in the hand")
	check(piece.out, "the cartridge is still in the rack")
	await _look_and_use(set_up.get(&"_slot") as Interactable, "the console from the cushion")
	equal(set_up.get(&"inside"), "moth_hour", "cartridge in the slot")
	equal(Hands.of(player).item, null, "in hand after pushing it in")
	check(not set_up.find_piece(&"cartridge:night_watch").out, "the old cartridge did not go back")
	var screen := set_up.get(&"screen") as TVScreen
	await _look_and_use(screen, "the television from the cushion")
	equal(player.station, screen, "station in use")
	screen.game.begin()
	screen.game.score = 555
	screen.game.finish_game()
	await press(&"leave")
	equal(player.station, null, "station after leaving")
	check(player.seat != null, "leaving the game stood the player up")
	equal(Save.section("stations").get(screen.station_key()), [555], "saved score")
	check(screen.station_key() != "12/Generated/Props/MothHour/Screen", "the television shares the cabinet's scores")
	game.floors.capture()
	await game.floors.load_floor(1)
	await game.floors.load_floor(12)
	set_up = _prop("MemoTv") as ArcadeStock
	equal(set_up.get(&"inside"), "moth_hour", "cartridge after coming back")
	equal((set_up.get(&"screen") as TVScreen).game.scores, [555], "scores after coming back")
	check(set_up.find_piece(&"cartridge:moth_hour").out, "there are two of the same cartridge")


func test_arcade_decor_pocket_plays_in_the_hand() -> void:
	await start_game()
	await ride_to(12)
	var player := game.player
	var stand := _prop("MemoPocket")
	stand.call(&"_use", player)
	var pocket := Hands.of(player).item as PocketHeld
	check(pocket != null, "the Pocket was not taken")
	await settle()
	await press(Hands.USE)
	equal(player.station, pocket.screen, "station after F")
	await get_tree().create_timer(0.6).timeout
	check((pocket.get(&"_body") as Node3D).is_visible_in_tree(), "the Pocket is hidden while it is played")
	var away := pocket.screen.to_local(player.camera.global_position)
	check(away.z > 0.02 and away.z < 0.3 and absf(away.x) < 0.01, "the eyes are at %s from the screen" % away)
	pocket.screen.game.begin()
	pocket.screen.game.score = 1230
	pocket.screen.game.finish_game()
	await press(&"leave")
	equal(player.station, null, "station after leaving")
	equal(Save.section("stations").get(PocketScreen.KEY), [1230], "saved score")
	var dropped := Hands.of(player).put_down()
	await physics_frames(5)
	check(dropped != null and pocket.is_inside_tree(), "the Pocket was lost when put down")
	Hands.of(player).take(pocket)
	dropped.queue_free()
	await settle()
	stand.call(&"_use", player)
	equal(Hands.of(player).item, null, "in hand after putting it back")
	check((stand.get(&"_shown") as Node3D).visible, "the stand is empty")


func test_arcade_decor_shelves_lend_everything() -> void:
	await start_game()
	await ride_to(12)
	var player := game.player
	for id: String in ["MemoGameShelves", "PrizeWall"]:
		var shelf := _prop(id) as ArcadeStock
		check(shelf.pieces.size() >= 24, id + " is nearly empty")
		var last: ArcadeStock.Piece
		for piece: ArcadeStock.Piece in shelf.pieces:
			piece.handle.use(player)
			check(Hands.has(self, piece.id), "%s was not taken" % piece.title)
			Hands.of(player).item.on_use.call(player)
			check(last == null or not last.out, "taking another did not put the first back")
			last = piece
		last.handle.use(player)
		equal(Hands.of(player).item, null, "in hand after putting it back")
		check(shelf.pieces.all(func(piece: ArcadeStock.Piece) -> bool: return not piece.out), id + " has gaps")


func test_arcade_decor_figures_do_their_tricks() -> void:
	var stand := await _place("memo_figures")
	for id: String in Characters.ALL:
		stand.call(&"touch", id)
		check((stand.get(&"_busy") as Dictionary).has(id), id + " did nothing")


func test_arcade_decor_switches_are_remembered() -> void:
	for kind: String in ["memo_marquees", "memo_repairs"]:
		var prop := await _place(kind)
		check(bool(prop.get(&"is_on")), kind + " starts dark")
		prop.call(&"_flip", null)
		var state: Variant = prop.call(&"capture")
		prop.free()
		prop = await _place(kind)
		prop.call(&"restore", state)
		check(not bool(prop.get(&"is_on")), kind + " forgot it was off")


func test_arcade_decor_records_match_the_machines() -> void:
	var rows: Array = []
	for block: Dictionary in Document.find("arcade_decor/scores").pages[0]:
		rows.append_array(block.get("columns", []))
	check(rows.size() > 8, "the board is short")
	var titles := {}
	for row: Array in rows:
		equal(row[2], ArcadeGame.STRANGER, "best player of " + String(row[0]))
		titles[row[0]] = int(String(row[1]).replace(",", ""))
	for id: String in ArcadeMemories.PLAYABLE:
		var machine := ArcadeMachines.make_game(id)
		machine._setup()
		equal(titles.get(machine.title), machine.par, "record of " + machine.title)
		machine.free()


func test_arcade_decor_knows_every_game() -> void:
	equal(ArcadeMemories.games().size(), 18, "home games")
	for id: String in ArcadeMemories.PLAYABLE:
		check(not ArcadeMachines.machine(id).is_empty(), id + " is no machine")
	if not FileAccess.file_exists(ArcadeArt.LIST):
		return
	for id: String in ArcadeMemories.games():
		equal(ArcadeMemories.game(id).year, int(ArcadeArt.find("box/" + id).year), "year on the box of " + id)
		for kind: String in ["box/", "label/", "marquee/"]:
			check(ModelKit.has_art(kind + id), "no art for " + kind + id)

func test_arcade_decor_posters_hang_clear_of_each_other() -> void:
	await start_game()
	await ride_to(12)
	var hung: Dictionary[String, bool] = {}
	var seen: Array[Dictionary] = []
	for prop: Dictionary in Building.read_json("res://data/floors/arcade.json").props:
		if prop.kind != "arcade_poster":
			continue
		var picture := String(prop.set.picture)
		check(not ArcadeArt.find("poster/" + picture).is_empty(), "no poster art for " + picture)
		hung[picture] = true
		var here := Vector2(prop.at[0], prop.at[1])
		for other: Dictionary in seen:
			check(here.distance_to(other.at) > 1.0, "%s overlaps %s" % [prop.id, other.id])
		seen.append({"id": prop.id, "at": here})
	equal(hung.size(), 19, "different posters on the walls")
	var station := _prop("PosterMothHour").get_node(^"Station") as PropStation
	station.use(game.player)
	equal(game.player.station, station, "station in use")


func _look_and_use(thing: Interactable, what: String) -> void:
	var player := game.player
	var way := (thing.global_position - player.camera.global_position).normalized()
	player.yaw = atan2(-way.x, -way.z)
	player.pitch = asin(way.y)
	await settle()
	equal(player.target, thing, "looking at " + what)
	await press(&"interact")
	await settle()


func _prop(id: String) -> Node3D:
	return game.floors.floor_root.get_node("Generated/Props/" + id) as Node3D


func _place(prop: String) -> Node3D:
	var made := (load("res://game/props/generated/%s.tscn" % prop) as PackedScene).instantiate() as Node3D
	add_child(made)
	await get_tree().process_frame
	return made
