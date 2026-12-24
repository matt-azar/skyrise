extends JazzStudioSuite
## The arranger's room: writing a riff, hearing it from the band, and Vane's papers.


func test_jazz_desk_writes_a_riff() -> void:
	var table := await enter("DeskTable") as LullDeskTable
	table.riffs.all().clear()
	await start(table, Vector3(-0.2, 0, 0.75), ^"Sheet")
	var page := table.sheet.page
	page.notes = []
	page.title = ""
	await click(table.sheet, LullDeskPage.point_of(0, 5))
	await click(table.sheet, LullDeskPage.button_middle(&"length_1"))
	await click(table.sheet, LullDeskPage.point_of(3, 7))
	await click(table.sheet, LullDeskPage.point_of(6, 3))
	equal(page.notes, [[0, 5, 2], [3, 7, 1], [6, 3, 1]], "notes written with the mouse")
	await click(table.sheet, LullDeskPage.point_of(6, 3), MOUSE_BUTTON_RIGHT)
	equal(page.notes.size(), 2, "notes after rubbing one out")
	await press(&"right")
	await press(&"right")
	await press(&"fire")
	equal(page.notes.size(), 3, "notes after one with the keys")
	await click(table.sheet, LullDeskPage.button_middle(&"harmony"))
	check(page.copied and page.playing, "not copied out")
	await click(table.sheet, LullDeskPage.button_middle(&"send"))
	check(page.typing, "doesn't ask for its name")
	await write("Nobody Home")
	check(page.sent, "not on the stand")
	equal(table.riffs.current().get("title", ""), "Nobody Home", "riff on the stand")
	check(club().has_marked("riff"), "the board doesn't know")
	await wait_until(func() -> bool: return band().playing and band().tune == LullDeskRiffs.TUNE, 4.0, "the band to play it")
	await leave()
	# The paper comes back as it was.
	table.sheet.show_riff({})
	table._fetch_draft()
	equal(page.title, "Nobody Home", "title after a break")
	equal(page.notes.size(), 3, "notes after a break")
	table.restore(saved(table))


func test_jazz_desk_riff_fits() -> void:
	for place: int in LullDeskMusic.PLACES:
		for bar: int in 12:
			var riff := {"harmony": true}
			var voices := LullDeskRiffs.voices(riff, [0, place, 1], bar)
			equal(voices.size(), 4, "horns")
			check(voices[&"trombone"] <= voices[&"tenor"] and voices[&"tenor"] <= voices[&"trumpet"], "horns crossed at place %d, bar %d" % [place, bar])


func test_jazz_desk_ideas() -> void:
	var table := await enter("DeskTable") as LullDeskTable
	await start(table, Vector3(-0.2, 0, 0.75), ^"Sheet")
	for i: int in 2:
		await click(table.sheet, LullDeskPage.button_middle(&"idea"))
		check(table.sheet.page.notes.size() > 5, "no idea")
		check(table.sheet.page.playing, "it isn't heard")
	await wait_until(func() -> bool: return not table.sheet.page.playing, 8.0, "the riff to end")
	await click(table.sheet, LullDeskPage.button_middle(&"clear"))
	equal(table.sheet.page.notes.size(), 0, "notes after rubbing it all out")
	await leave()


func test_jazz_desk_tuesdays() -> void:
	var drawer := await enter("DeskTuesdays") as LullDeskTuesdays
	equal(drawer._bars.size(), 31, "Tuesdays")
	for i: int in 31:
		var notes := LullDeskLeaf.read(String(drawer._bars[i].bar))
		equal(int(notes[-1].at) + int(notes[-1].length) in [6, 8], true, "length of Tuesday %d" % (i + 1))
	await start(drawer, Vector3(0, 0, 0.85))
	await press(&"left")
	equal(drawer.which, 30, "the last one")
	drawer.play(true)
	await wait_until(func() -> bool: return drawer.found, 16.0, "somebody to finish it")
	var state: Variant = saved(drawer)
	drawer.which = 0
	drawer.restore(state)
	equal(drawer.which, 30, "the last one after a break")
	await leave()


func test_jazz_desk_scores_and_wheel() -> void:
	var scores := await enter("DeskScores") as LullDeskScores
	await start(scores, Vector3(0, 0, 1.0))
	await press(&"right")
	equal(scores.which, 1, "score")
	await press(&"fire")
	var piano := Piano.near(scores)
	check(piano != null and piano.playing, "the roll doesn't play")
	piano.stop_roll()
	await leave()
	var wheel := await enter("DeskWheel") as LullDeskWheel
	await start(wheel, Vector3(0, 0, 1.55))
	await press(&"left")
	equal(wheel.notes(), [5, 9, 0, 3], "notes of F7")
	var state: Variant = saved(wheel)
	wheel.restore(0)
	wheel.restore(state)
	equal(wheel.at, 11, "wheel after a break")
	await leave()


func test_jazz_desk_small_things() -> void:
	var table := await enter("DeskTable") as LullDeskTable
	await stand(table, Vector3(0.7, 0, 0.75))
	await use(handle_of(table, "Take a pencil"), "the mug")
	check(Hands.has(game.player, "pencil"), "no pencil")
	for i: int in 6:
		await use(handle_of(table, "Sharpen"), "the sharpener")
		await wait_until(func() -> bool: return table._turning <= 0.0, 3.0, "the crank")
	equal(held(), null, "a pencil sharpened away")
	await use(handle_of(table, "Strike the fork"), "the fork")
	var tray := await enter("DeskCoffee") as LullDeskCoffee
	await stand(tray, Vector3(0, 0, 0.9))
	await use(handle_of(tray, "Pour"), "the pot")
	await wait_until(func() -> bool: return tray.level >= 1.0 and not tray._busy, 5.0, "the cup to fill")
	var state: Variant = saved(tray)
	await use(handle_of(tray, "Drink"), "the cup")
	await wait_until(func() -> bool: return tray.level < 0.9, 3.0, "a sip")
	tray.restore(state)
	equal(tray.level, 1.0, "coffee after a break")
	var bin := await enter("DeskBin") as LullDeskBin
	await stand(bin, Vector3(0, 0, 0.8))
	await use(handle_of(bin, "Read a rejected"), "the bin")
	await wait_until(func() -> bool: return not bin._busy, 12.0, "the idea to go back")
	var board := await enter("DeskBlackboard") as LullDeskBlackboard
	await stand(board, Vector3(0, 0, 1.2))
	await use(board.get_node(NodePath(board.find_children("*", "Interactable", true, false)[2].name)) as Interactable, "the third line")
	await wait_until(func() -> bool: return band().playing and band().tune == "royal_garden_blues", 3.0, "the band")
	band().stop()


## The band's horns lie out of the riff chorus, and play the player's riff there instead.
func test_jazz_desk_band_plays_the_riff() -> void:
	var table := await enter("DeskTable") as LullDeskTable
	var riffs := table.riffs
	riffs.send({"title": "Four Notes", "notes": [[0, 5, 2], [4, 7, 2], [8, 5, 2], [16, 3, 4]], "harmony": true})
	band().play(LullDeskRiffs.TUNE)
	var heard: Array[StringName] = []
	band()._roll(LullTunes.seconds_at(band()._about, 99.0 * 4.0 + 2.0))
	band().clock = LullTunes.seconds_at(band()._about, 99.0 * 4.0 + 2.0)
	check(band().riff_now().is_empty(), "the riff chorus came early")
	await wait_until(func() -> bool:
		for held: Array in riffs._held:
			if not heard.has(StringName(held[1])):
				heard.append(StringName(held[1]))
		return heard.size() == 4, 6.0, "all four horns to play the riff")
	check(not band().riff_now().is_empty(), "not in the riff chorus")
	for part: StringName in LullDeskRiffs.HORNS:
		equal(band()._speakers[part].volume_db, LullBand.SILENT, "the band's own %s" % part)
	band().stop()
	await wait_until(func() -> bool: return riffs._held.is_empty(), 1.0, "the horns to stop")
	var copies := table.get_node(^"Copies") as LullDeskCopies
	check(copies.papers.size() >= 4, "no copies on the stands")
	copies.turn()
	check(riffs.current().is_empty(), "the band has not gone back to its own")
	copies.turn()
	check(not riffs.current().is_empty(), "the riff did not go back up")
