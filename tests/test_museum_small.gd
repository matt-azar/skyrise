extends TestSuite
## The exhibits in the Hall of Small Things do what their prompts say.


func test_museum_small_drawers_open_one_to_a_column() -> void:
	var drawers: Node3D = await _place("museum_drawers")
	for number: int in 16:
		drawers.call(&"pull", number)
		check(bool(drawers.call(&"is_open", number)), "drawer %d stayed shut" % number)
		var others := 0
		for row: int in 4:
			others += int(bool(drawers.call(&"is_open", number % 4 + row * 4)))
		equal(others, 1, "open drawers in the column of %d" % number)
	drawers.call(&"pull", 15)
	check(not bool(drawers.call(&"is_open", 15)), "the last drawer would not shut")


func test_museum_small_microscope_focuses_every_slide() -> void:
	var scope: Node3D = await _place("museum_microscope")
	for slide: int in 7:
		scope.call(&"pick", slide)
		equal(scope.get(&"slide"), slide, "slide on the stage")
		check(float(scope.call(&"blur")) > 0.1, "slide %d started sharp" % slide)
		scope.set(&"focus", scope.get(&"_best"))
		equal(float(scope.call(&"blur")), 0.0, "blur of slide %d in focus" % slide)
	for power: int in 3:
		equal(scope.get(&"power"), power, "power")
		scope.call(&"change_power")
	equal(scope.get(&"power"), 0, "power after going all the way round")


func test_museum_small_chorus_sings_and_stops() -> void:
	var booth: Node3D = await _place("museum_chorus_booth")
	for number: int in 6:
		booth.call(&"sing", number, true)
	equal(booth.call(&"singing"), 6, "singers")
	for number: int in 6:
		booth.call(&"sing", number, false)
	equal(booth.call(&"singing"), 0, "singers after silence")


func test_museum_small_moth_hatches_in_the_warm_and_stays() -> void:
	var case: Node3D = await _place("museum_incubator")
	case.call(&"_process", 200.0)
	check(not bool(case.call(&"is_hatched")), "hatched with the lamp off")
	case.call(&"_toggle", null)
	case.call(&"_process", 200.0)
	check(bool(case.call(&"is_hatched")), "did not hatch with the lamp on")
	var state: Dictionary = case.call(&"capture")
	var again: Node3D = await _place("museum_incubator")
	again.call(&"restore", state)
	check(bool(again.call(&"is_hatched")), "the moth was forgotten")


func test_museum_small_zoetrope_spins_down() -> void:
	var drum: Node3D = await _place("museum_zoetrope")
	drum.call(&"spin")
	check(float(drum.get(&"speed")) > 5.0, "did not spin")
	drum.call(&"_process", 60.0)
	check(not drum.is_processing(), "still working after it stopped")


func test_museum_small_lens_stays_over_the_case() -> void:
	var case: Node3D = await _place("museum_beetle_case")
	var middle: Array = case.call(&"capture")
	case.call(&"slide", Vector2(100, 100))
	var corner: Array = case.call(&"capture")
	check(corner != middle, "the lens did not move")
	case.call(&"slide", Vector2(100, 100))
	equal(case.call(&"capture"), corner, "the lens left the case")


func _place(prop: String) -> Node3D:
	var made := (load("res://game/props/generated/%s.tscn" % prop) as PackedScene).instantiate() as Node3D
	add_child(made)
	await get_tree().process_frame
	return made
