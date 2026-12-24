extends TestSuite
## Vesper Television's control room: the switcher, a whole show, and the desks.

const FOLDER := "res://game/props/tv_studio/control/"

var net: TvNet


func _add(script: String) -> Prop:
	var prop := (load(FOLDER + script + ".gd") as GDScript).new() as Prop
	game.floors.floor_root.add_child(prop)
	net = TvNet.of(prop)
	return prop


func _switcher() -> TvSwitcher:
	await start_game()
	var switcher := _add("switcher") as TvSwitcher
	for id: StringName in TvSwitcher.SOURCES:
		if not net.has(id):
			net.add_picture(id, String(id), Control.new())
	await get_tree().process_frame
	return switcher


func test_switcher_puts_pictures_on_air() -> void:
	var switcher := await _switcher()
	equal(net.program, &"card", "on air at first")
	switcher.press(&"pvw_1")
	equal([net.preview, switcher.keys[&"pvw_1"].paint], [&"cam2", &"green"], "lined up")
	switcher.press(&"cut")
	equal([net.program, switcher.keys[&"pgm_1"].paint], [&"cam2", &"red"], "after the cut")
	switcher.press(&"pvw_6")
	switcher.style = 1
	switcher.rate = 0
	switcher.press(&"auto")
	await wait_until(func() -> bool: return net.program == &"vtr", 3.0, "the wipe")
	# The lever now rests at the far end, so pulling it down mixes back.
	await get_tree().process_frame
	switcher._fader_moved(&"lever", 0.5)
	check(is_equal_approx(net.mixing, 0.5), "the lever held the mix at %s" % net.mixing)
	switcher._fader_moved(&"lever", 0.0)
	equal([net.program, net.mixing], [&"cam2", 0.0], "after the lever")
	switcher.press(&"strap_next")
	switcher.press(&"strap")
	equal(net.caption.title, TvSwitcher.STRAPS[1][0], "the name strap")
	switcher.press(&"key")
	equal(net.key_of(&"cam3"), &"weather", "the green screen")
	var saved: Variant = switcher.capture()
	switcher.restore({"style": 0, "rate": 3, "strap": 0})
	switcher.restore(saved)
	equal([switcher.style, switcher.rate, switcher.strap], [1, 0, 1], "what the switcher remembers")


func test_mouse_and_keyboard_work_the_switcher() -> void:
	var switcher := await _switcher()
	var player := game.player
	switcher.global_position = player.global_position + Vector3(0, 0.74, -1.2)
	switcher.desk.use(player)
	await get_tree().create_timer(0.7).timeout
	var key := switcher.keys[&"pvw_3"].cap
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = player.camera.unproject_position(key.global_position)
		switcher.desk.pressed.emit(click)
	equal(net.preview, &"cam4", "the clicked key")
	var letter := InputEventKey.new()
	letter.physical_keycode = KEY_5
	letter.pressed = true
	switcher.desk.pressed.emit(letter)
	equal(net.preview, &"cam5", "the typed key")
	switcher.desk.leave()
	equal(player.station, null, "station after leaving")


func test_going_live_takes_a_cover_and_a_countdown() -> void:
	var switcher := await _switcher()
	var sign_box := _add("on_air_sign")
	switcher.press(&"live")
	check(switcher.cover_open and switcher.counting < 0.0, "the first press should only lift the cover")
	switcher.press(&"live")
	check(switcher.counting >= 0.0 and not net.on_air, "no countdown")
	switcher.counting = TvSwitcher.COUNT_LENGTH - 0.05
	await wait_until(func() -> bool: return net.on_air, 2.0, "going live")
	check(sign_box.get(&"is_lit"), "the ON AIR sign stayed dark")
	switcher.press(&"live")
	check(not net.on_air and not sign_box.get(&"is_lit"), "still on air")


func test_a_show_runs_to_the_end_whatever_the_player_does() -> void:
	var switcher := await _switcher()
	var sheet := _add("running_sheet")
	var show_caller := switcher.show_caller
	net.go_live(true)
	switcher.press(&"show")
	check(show_caller.running, "the show did not start")
	var guard := 0
	while show_caller.running and guard < 2000:
		guard += 1
		show_caller._voice.quiet()
		# Follow the director for all but three of the shots.
		if show_caller._step == TvShow.Step.TAKE and show_caller.cue > 2:
			var want: StringName = TvShow.CUES[show_caller.cue].want
			if want == &"strap":
				switcher.press(&"strap")
			else:
				net.cut(want)
			show_caller._process(0.01)
		else:
			show_caller._process(0.6)
	check(not show_caller.running and not net.on_air, "the show never ended")
	equal(show_caller.marks.size(), TvShow.CUES.size(), "marks")
	equal(show_caller.marks.slice(0, 3), [1, 1, 1] as Array[int], "shots nobody took")
	equal(show_caller.score(), 3 + 3 * (TvShow.CUES.size() - 3), "the score")
	equal(sheet.get(&"marks"), show_caller.marks, "the running sheet")
	sheet.call(&"fill_in", [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1] as Array[int])
	var page := DocumentPage.new((sheet.get(&"_paper") as Document).data, 0)
	add_child(page)
	await get_tree().process_frame
	await get_tree().process_frame
	var used := page.column.get_combined_minimum_size()
	check(used.y <= page.size.y - DocumentPage.MARGIN * 2.0 and used.x <= page.size.x - DocumentPage.MARGIN * 1.4, "the marks need %s of %s" % [used, page.size])
	page.free()


func test_desks_keep_what_was_set() -> void:
	await start_game()
	var captions := _add("caption_desk")
	var slate := net.art(&"slate") as TvSlate
	captions.call(&"_key_pressed", &"clear")
	slate.typing = 0
	for letter: String in "Hello":
		var event := InputEventKey.new()
		event.unicode = letter.unicode_at(0)
		event.pressed = true
		captions.call(&"_shortcut", event)
	equal(slate.lines[&"title"][0], "Hello", "typed words")
	captions.call(&"_key_pressed", &"strap")
	equal(net.caption.title, "Hello", "typed words as a strap")
	var saved: Variant = captions.call(&"capture")
	captions.call(&"_key_pressed", &"reset")
	captions.call(&"restore", saved)
	equal(slate.lines[&"title"][0], "Hello", "remembered words")
	var sound := _add("sound_desk")
	sound.call(&"_set_fader", &"ch_6", 0.8)
	await get_tree().process_frame
	await get_tree().process_frame
	check(sound.call(&"is_heard", 6), "line 7 is silent")
	sound.call(&"_set_fader", &"ch_7", 0.0)
	check(not sound.call(&"is_heard", 6), "the master fader does nothing")
	var patch := _add("patch_bay")
	patch.call(&"set_pulled", &"cam1", true)
	equal(patch.call(&"capture"), ["cam1"], "pulled cords")
