extends JazzStudioSuite
## The recording booth: cutting a record, playing it, keeping it, and the machines around it.


func test_jazz_booth_cuts_a_record() -> void:
	var lathe := await enter("BoothLathe") as LullBoothLathe
	var console := await enter("BoothConsole") as LullBoothConsole
	LullBooth.discs(lathe).clear()
	await start(lathe, Vector3(0, 0, 0.85))
	await press(&"fire")
	equal(lathe.step, LullBoothLathe.Step.READY, "after the blank")
	var first := lathe.tune()
	await press(&"right")
	check(lathe.tune() != first, "the card did not turn")
	await press(&"fire")
	equal(lathe.step, LullBoothLathe.Step.ROLLING, "after the cue")
	await wait_until(func() -> bool: return band().playing, 6.0, "the band to play")
	equal(band().tune, lathe.tune(), "what the band plays")
	await press(&"fire")
	equal(lathe.step, LullBoothLathe.Step.CUTTING, "after dropping the cutter")
	# Walk off and ride the desk while it cuts.
	await leave()
	await start(console, Vector3(0, 0, 0.8))
	var before := console.values[0]
	Input.action_press(&"back")
	await wait_until(func() -> bool: return console.values[0] < before - 1.0, 4.0, "the knob to turn")
	Input.action_release(&"back")
	check(console.needle > 0.05, "the needle doesn't move while the band plays")
	await leave()
	await wait_until(func() -> bool: return lathe._second() - float(lathe.disc.from) > LullBoothLathe.SHORTEST + 0.5, 12.0, "enough music")
	await start(lathe, Vector3(0, 0, 0.85))
	lathe._next_snarl = 0.0
	await wait_until(func() -> bool: return lathe.snarl > 0.0, 2.0, "the thread to miss the tube")
	await press(&"extra")
	equal(lathe.snarl, 0.0, "thread after brushing")
	await press(&"fire")
	equal(lathe.step, LullBoothLathe.Step.DONE, "after lifting")
	await press(&"fire")
	await write("Rain On Glass")
	var disc := LullBooth.of_held(held())
	equal(disc.get("title", ""), "Rain On Glass", "title on the disc in hand")
	check((disc.mix as Array).size() > 1, "the desk's moves are not on the record")
	check(club().has_marked("record"), "the board doesn't know")
	equal(LullBooth.discs(lathe).size(), 1, "discs kept")
	# Play it on the machine beside the lathe.
	var turntable := await enter("BoothPlayer") as LullBoothTurntable
	await stand(turntable, Vector3(0, 0, 0.8))
	turntable._offer()
	await use(handle_of(turntable, "Play “Rain"), "the turntable")
	check(turntable.playing and held() == null, "the record isn't playing")
	await wait_until(func() -> bool: return turntable._player.share() > 0.0, 4.0, "the needle to move in")
	turntable.restore(saved(turntable))
	equal(turntable.disc.get("title", ""), "Rain On Glass", "on the turntable after a break")
	turntable._offer()
	await use(handle_of(turntable, "Take the record off"), "the record")
	# And back in the rack.
	var rack := await enter("BoothRack") as LullBoothRack
	await stand(rack, Vector3(-0.2, 0, 0.9))
	rack._refresh()
	await use(handle_of(rack, "Put it in the rack"), "the rack")
	await physics_frames(3)
	rack._refresh()
	equal(rack._shown[0], int(disc.id), "disc in the first place")


func test_jazz_booth_disc_with_no_label() -> void:
	var rack := await enter("BoothRack") as LullBoothRack
	await stand(rack, Vector3(0.0, 0, 0.9))
	Hands.of(game.player).discard()
	await physics_frames(2)
	rack._refresh()
	rack.take(LullBoothRack.ONLY, game.player)
	check(held() != null and String(held().id) == "lull_disc:0", "no unlabeled disc")
	var turntable := await enter("BoothPlayer") as LullBoothTurntable
	await stand(turntable, Vector3(0, 0, 0.8))
	turntable._offer()
	await use(handle_of(turntable, "Play the unlabeled"), "the turntable")
	check(turntable._player._record._next.has(LullBoothRecord.VOICE), "only eight on it")
	turntable.stop()
	turntable._mount({})


func test_jazz_booth_every_chair() -> void:
	var rack := await enter("BoothRack") as LullBoothRack
	LullBooth.discs(rack).clear()
	rack.framed = -1
	var takes := {}
	for part: StringName in LullBand.PARTS:
		takes[String(part)] = [[0.0, 188.0], [4.0, 60, 0.5, 1.0]]
	var disc := {"id": 0, "title": "All Me", "tune": "saints", "takes": takes, "mix": [], "from": 0.0, "to": 20.0}
	LullBooth.keep(rack, disc)
	await stand(rack, Vector3(0.4, 0, 0.9))
	rack._refresh()
	rack.take(0, game.player)
	rack._refresh()
	await use(handle_of(rack, "Hang it"), "the frame")
	equal(rack.framed, int(disc.id), "in the frame")
	var state: Variant = saved(rack)
	rack.framed = -1
	rack.restore(state)
	equal(rack.framed, int(disc.id), "in the frame after a break")
	LullBooth.discs(rack).clear()
	rack._refresh()


func test_jazz_booth_scrap() -> void:
	var barrel := await enter("BoothScrap") as LullBoothScrap
	var disc := {"id": 0, "title": "Mistake", "tune": "saints", "takes": {}, "mix": [], "from": 0.0, "to": 9.0}
	LullBooth.keep(barrel, disc)
	await stand(barrel, Vector3(0, 0, 0.9))
	Hands.of(game.player).take(LullBooth.held(barrel, disc))
	barrel._show()
	await use(barrel._handle, "the barrel")
	check(held() != null, "scrapped without asking")
	await use(barrel._handle, "the barrel again")
	equal(held(), null, "in hand")
	check(LullBooth.find(barrel, int(disc.id)).is_empty(), "still on the list")


func test_jazz_booth_masters() -> void:
	var shelves := await enter("BoothMasters") as LullBoothMasters
	await start(shelves, Vector3(0, 0, 1.0))
	await press(&"right")
	await press(&"fire")
	check(int(LullBooth.of_held(held()).get("id", 0)) > 100, "no master in hand")
	await stand(shelves, Vector3(0, 0, 1.0))
	shelves._offer()
	await use(shelves._put, "the shelf")
	equal(held(), null, "in hand after putting it back")


func test_jazz_booth_wire() -> void:
	var wire := await enter("BoothWire") as LullBoothWire
	await start(wire, Vector3(0, 0, 0.8))
	wire.choose(wire._wires.size() + 1)
	await write("back in ten")
	equal(wire.memo, "back in ten", "memo")
	var state: Variant = saved(wire)
	wire.record("", [])
	wire.restore(state)
	equal(wire.memo, "back in ten", "memo after a break")
	wire.choose(wire._wires.size())
	await wait_until(func() -> bool: return wire._playing < 0, 12.0, "the memo to end")
	await leave()


func test_jazz_booth_bench() -> void:
	var bench := await enter("BoothBench") as LullBoothBench
	await start(bench, Vector3(-0.1, 0, 0.8))
	await press(&"extra")
	check(bench.on, "not on")
	while bench.chosen != bench.tubes.find(LullBoothBench.Tube.DEAD):
		await press(&"right")
	await press(&"fire")
	await press(&"fire")
	while bench.chosen != LullBoothBench.TUBES:
		await press(&"right")
	await wait_until(func() -> bool: return bench.heat >= 0.95, 8.0, "the iron")
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return not bench.loose, 4.0, "the solder")
	Input.action_release(&"fire")
	check(bench.is_mended(), "still broken")
	await leave()
	var state: Variant = saved(bench)
	bench.loose = true
	bench.restore(state)
	check(bench.is_mended() and bench.on, "broken after a break")
	bench.switch_on(false)


func test_jazz_booth_line_and_drawers() -> void:
	var remote := await enter("BoothRemote") as LullBoothRemote
	await stand(remote, Vector3(0, 0, 0.9))
	await use(remote._handle, "the line")
	check(remote.is_open, "the line is shut")
	await use(remote._handle, "the line")
	check(not remote.is_open, "the line is open")
	var rack := await enter("BoothRack")
	var drawer := rack.get_node(^"Drawer2") as LullBoothDrawer
	await stand(rack, Vector3(0, 0, 1.0))
	await use(drawer._handle, "a drawer")
	check(drawer.is_open, "the drawer is shut")
	drawer.restore(false)
	check(not drawer.is_open, "the drawer is open")


## The knobs work on the band itself, and so does the microphone to the stage.
func test_jazz_booth_desk_and_stage() -> void:
	var console := await enter("BoothConsole") as LullBoothConsole
	console.flatten()
	await start(console, Vector3(0, 0, 0.8))
	await press(&"fire")
	near(band()._levels[&"piano"], -80.0, 0.1, "the piano's level on the stage")
	await press(&"fire")
	near(band()._levels[&"piano"], 0.0, 0.1, "the piano's level after bringing it back")
	await press(&"extra")
	console._say(3)
	near(band()._levels[&"drums"], LullBoothConsole.decibels(LullBoothConsole.FLAT - 1.0), 0.1, "the drums' level after asking")
	console._say(0)
	await wait_until(func() -> bool: return band().playing, 6.0, "the band to play")
	console._say(1)
	check(not band().playing, "the band goes on")
	await leave()
	var state: Variant = saved(console)
	console.flatten()
	console.restore(state)
	near(console.values[2], LullBoothConsole.FLAT - 1.0, 0.01, "the drums' knob after a break")
	console.flatten()


## What the player played with the band is on the record, and so is their riff.
func test_jazz_booth_record_has_the_player() -> void:
	var lathe := await enter("BoothLathe") as LullBoothLathe
	var riffs := LullDeskRiffs.of(lathe)
	var had := riffs.all().duplicate(true)
	riffs.send({"title": "On Record", "notes": [[0, 5, 2], [8, 7, 2]], "harmony": true})
	lathe._unmount()
	lathe._go(LullBoothLathe.Step.EMPTY)
	lathe.put_on_blank()
	lathe.chosen = band().tunes().find(LullDeskRiffs.TUNE)
	lathe.cue()
	await wait_until(func() -> bool: return band().playing, 6.0, "the band to play")
	lathe.drop()
	band().sit_in(&"trumpet")
	for i: int in 12:
		band().sound_note(&"trumpet", 65 + i % 5, 0.7)
		await physics_frames(4)
		band().let_go(&"trumpet", 65 + i % 5)
	await wait_until(func() -> bool: return lathe._second() > float(lathe.disc.from) + LullBoothLathe.SHORTEST + 0.5, 12.0, "enough music")
	lathe.lift()
	band().get_up()
	equal(lathe.disc.mine, ["trumpet"], "the player's parts")
	check((lathe.disc.takes.trumpet as Array).size() >= 12, "their notes are missing")
	for part: String in ["tenor", "clarinet", "trombone"]:
		equal(lathe.disc.takes[part].size(), 1 + 3 * 2, "notes of the riff for the " + part)
	lathe.name_it("Trumpet", null)
	var disc: Dictionary = LullBooth.discs(lathe)[-1]
	equal(LullBooth.credit(disc), "With you on trumpet", "credit")
	LullBooth.scrap(lathe, int(disc.id))
	band().forget_take(LullDeskRiffs.TUNE, &"trumpet")
	riffs.memory()["riffs"] = had
	riffs.choose(-1)
