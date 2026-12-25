extends CathedralSuite
## The painted glass, the glazier's workshop and the glass gallery.


func test_every_window_is_painted() -> void:
	await enter("GlassEast")
	var panes := 0
	for node: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
		var glass := node as CathedralGlass
		if glass != null:
			panes += 1
			check(ResourceLoader.exists(CathedralGlass.FOLDER + glass.picture + ".jpg"), "no picture for " + glass.picture)
	check(panes >= 40, "only %d windows" % panes)


func test_drawings_can_be_colored_cut_and_undone() -> void:
	await enter("GlassTable")
	var desk := (await enter("GlassTable") as CathedralGlassTable).desk
	for i: int in CathedralGlassDesign.count():
		desk.start(i)
		check(desk.design.pieces.size() >= 2, desk.design.title() + " has no pieces")
		desk.design.use_suggested()
		equal(desk.design.colored(), desk.design.pieces.size(), "pieces with glass in " + desk.design.title())
	desk.start(CathedralGlassDesign.count() - 1) # The blank one
	var design := desk.design
	var before := design.pieces.size()
	var middle := Vector2(0.45, 0.8)
	check(design.cut(middle - Vector2(0.2, 0.05), middle + Vector2(0.2, 0.05)), "a line across a light did not cut it")
	equal(design.pieces.size(), before + 1, "pieces after a cut")
	check(not design.cut(Vector2(-3, -3), Vector2(-2, -3)), "cut the air")
	var spot := design.position + Vector2(middle.x, CathedralGlassDesign.window_size().y - 0.5) * design.size.y / CathedralGlassDesign.window_size().y
	desk.glass = 3
	desk.press(spot)
	desk.release(spot)
	equal(design.colored(), 1, "pieces after one click")
	desk._press_button(&"undo")
	equal(design.colored(), 0, "pieces after undo")


func test_a_window_is_put_in_and_kept() -> void:
	var table := await enter("GlassTable") as CathedralGlassTable
	var pane := await enter("GlassGallery6") as CathedralGlass
	var heard: Array[StringName] = []
	cathedral().news.connect(func(what: StringName, _about: Dictionary) -> void: heard.append(what))
	table.desk.start(1)
	await stand(table, Vector3(0, 0, 1.0))
	(table.get_node(^"Table") as ScreenStation).use(game.player)
	table.set_in()
	check(table.made.is_empty(), "leaded a window with no glass in it")
	table.desk.design.use_suggested()
	await table.set_in()
	check(game.player.station == null, "still at the table")
	check(pane.is_players, "the window did not go in")
	check(&"window" in heard, "nobody was told")
	check(cathedral().has_kept("window"), "the duty was not ticked")
	var state: Dictionary = JSON.parse_string(JSON.stringify(table.capture()))
	var fills := (table.made.fills as Array).size()
	pane.is_players = false
	table.restore(state)
	await wait_until(func() -> bool: return pane.is_players, 5.0, "the saved window to go in again")
	equal((table.made.fills as Array).size(), fills, "pieces after a save")


func test_cuts_and_strokes_survive_a_save() -> void:
	await enter("GlassTable")
	var design := CathedralGlassDesign.new()
	design.start(CathedralGlassDesign.count() - 1)
	design.cut(Vector2(0.2, 0.6), Vector2(0.7, 0.9))
	design.cut(Vector2(0.45, 0.2), Vector2(0.46, 0.9))
	design.fill(Vector2(0.3, 0.3), 5)
	design.strokes.append(PackedVector2Array([Vector2(0.2, 0.2), Vector2(0.3, 0.4)]))
	var again := CathedralGlassDesign.new()
	again.restore(JSON.parse_string(JSON.stringify(design.capture())))
	equal(again.pieces.size(), design.pieces.size(), "pieces")
	equal(again.fills, design.fills, "glass")
	equal(again.strokes.size(), 1, "strokes")
	design.free()
	again.free()


func test_sheets_are_looked_through() -> void:
	var rack := await enter("GlassRackA")
	(rack.get_node(^"Sheet0") as Interactable).use(game.player)
	var held := Hands.of(game.player).item
	check(held != null and held.id == &"glass_sheet:0", "no sheet in hand")
	held.on_use.call(game.player)
	check(bool(held.data.up), "not held up")
	(rack.get_node(^"Sheet0") as Interactable).use(game.player)
	check(Hands.of(game.player).item == null, "the sheet did not go back")


func test_easel_takes_every_piece() -> void:
	var easel := await enter("GlassEasel") as CathedralGlassEasel
	easel.restore({})
	for i: int in CathedralGlassEasel.PIECES:
		(easel.get_node(^"Wax") as Interactable).use(game.player)
	equal(easel.on, CathedralGlassEasel.PIECES, "pieces on the easel")
	easel.restore(JSON.parse_string(JSON.stringify(easel.capture())))
	equal(easel.on, CathedralGlassEasel.PIECES, "pieces after a save")


func test_kiln_fires_a_roundel() -> void:
	var kiln := await enter("GlassKiln") as CathedralGlassKiln
	kiln.restore({})
	var door := kiln.get_node(^"Door") as Interactable
	door.use(game.player)
	door.use(game.player)
	equal(kiln.state, CathedralGlassKiln.FIRING, "the kiln's state")
	await wait_until(func() -> bool: return kiln.state == CathedralGlassKiln.DONE, 20.0, "the kiln to finish")
	door.use(game.player)
	door.use(game.player)
	var held := Hands.of(game.player).item
	check(held != null and held.id == &"glass_roundel", "no roundel in hand")
	Hands.of(game.player).discard()


func test_bench_scores_snaps_and_stretches() -> void:
	var bench := await enter("GlassBench") as CathedralGlassBench
	bench.restore({})
	var cut := bench.get_node(^"Cut") as Interactable
	cut.use(game.player)
	cut.use(game.player)
	equal(bench.step, 2, "snapped")
	cut.use(game.player)
	check(bench.glass != 0 and bench.step == 0, "no new sheet")
	(bench.get_node(^"Lead") as Interactable).use(game.player)
	check(bool(bench.capture().stretched), "the lead did not stretch")


func test_lens_finds_the_mouse() -> void:
	var lens := await enter("GlassLens") as CathedralGlassLens
	lens.found.clear()
	await stand(lens, Vector3(0, 0, 0.9))
	(lens.get_node(^"Station") as PropStation).use(game.player)
	lens.move(Vector2(-5, -5))
	lens.move(Vector2(0.345, 0.208))
	check("mouse" in lens.found, "no mouse under the lens")
	(lens.get_node(^"Station") as PropStation).leave()


func test_roundel_can_be_mended() -> void:
	var roundel := await enter("GlassRoundel") as CathedralGlassRoundel
	roundel.restore({"turned": [6, 7, 5]})
	for i: int in 3:
		for turn: int in [2, 1, 3][i]:
			(roundel.get_node("Knob%d" % i) as Interactable).use(game.player)
	check(roundel.is_whole, "still in the wrong order")
	equal(roundel.turned.count(0), 3, "rings are not home")


func test_daylight_turns() -> void:
	var cabinet := await enter("GlassDaylight") as CathedralGlassDaylight
	cabinet.restore({"hour": 4.0})
	(cabinet.get_node(^"Crank") as Interactable).use(game.player)
	equal(cabinet.hour, 0, "the hour after dawn")
