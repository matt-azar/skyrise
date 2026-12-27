extends TestSuite
## The museum's Hall of the Earth: its instruments do what they claim.


func test_minerals_orrery_keeps_time() -> void:
	var orrery := _add("museum_orrery")
	var start: float = orrery.call(&"longitude", 2)
	orrery.call(&"advance", 365.256)
	check(absf(angle_difference(deg_to_rad(orrery.call(&"longitude", 2)), deg_to_rad(start))) < 0.01, "the Earth did not come round in a year")
	orrery.set(&"days", 0.0)
	equal(orrery.call(&"date_text"), "January 1, 2000", "the date dial")
	orrery.call(&"advance", -1e9)
	equal(String(orrery.call(&"date_text")).right(4), "1600", "the oldest date")
	orrery.queue_free()


func test_minerals_seismograph_feels_steps() -> void:
	var drum := _add("museum_seismograph")
	await _frames(20)
	var quiet := 0.0
	for i: int in 30:
		await get_tree().process_frame
		quiet = maxf(quiet, absf(drum.get(&"swing")))
	drum.call(&"shake", 1.0)
	var shaken := 0.0
	for i: int in 30:
		await get_tree().process_frame
		shaken = maxf(shaken, absf(drum.get(&"swing")))
	check(shaken > quiet * 3.0 and shaken > 0.5, "a step moved the needle %.2f, quiet is %.2f" % [shaken, quiet])
	drum.queue_free()


func test_minerals_scales_weigh() -> void:
	var scales := _add("museum_scales")
	scales.call(&"choose", 1)
	scales.call(&"step_on", true)
	await wait_until(func() -> bool: return absf(scales.call(&"reading") - Player.POUNDS * 0.166) < 0.5, 8.0, "the needle to settle on the Moon's weight")
	scales.call(&"step_on", false)
	await wait_until(func() -> bool: return not scales.is_processing(), 8.0, "the scales to rest")
	scales.queue_free()


func test_minerals_can_be_told_apart() -> void:
	var table := _add("museum_mineral_test")
	var order: Array = table.get(&"ORDER")
	for tray: int in 5:
		for other: int in tray:
			var same := true
			for test: int in 5:
				same = same and table.call(&"result", tray, test) == table.call(&"result", other, test)
			check(not same, "trays %d and %d test the same" % [tray, other])
		table.set(&"tray", tray)
		table.call(&"answer", order[tray])
	equal(table.call(&"solved"), 5, "right answers")
	var saved: Dictionary = table.call(&"capture")
	var again := _add("museum_mineral_test")
	again.call(&"restore", JSON.parse_string(JSON.stringify(saved)))
	equal(again.call(&"solved"), 5, "remembered answers")
	table.queue_free()
	again.queue_free()


func test_minerals_switches_and_hinges() -> void:
	var stones := _add("museum_uv_case")
	for mode: int in [1, 2, 0]:
		stones.call(&"set_mode", mode)
		equal(stones.get(&"mode"), mode, "light")
	await get_tree().create_timer(1.6).timeout
	var earth := _add("museum_earth")
	earth.call(&"set_open", true)
	check(earth.get(&"is_open"), "the Earth stayed shut")
	var jars := _add("museum_jars")
	equal(jars.call(&"grown"), 0.0, "an empty jar")
	jars.call(&"restore", {"seeded_at": Time.get_unix_time_from_system() - 9999.0})
	equal(jars.call(&"grown"), 1.0, "a crystal left alone")
	var slabs := _add("museum_lithophone")
	for i: int in 8:
		slabs.call(&"strike", i)
	equal(slabs.get(&"struck"), 8, "stones struck")
	for prop: Node3D in [stones, earth, jars, slabs]:
		prop.queue_free()


func _add(kind: String) -> Node3D:
	var made := (load("res://game/props/generated/%s.tscn" % kind) as PackedScene).instantiate() as Node3D
	add_child(made)
	return made


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame
