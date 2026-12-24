extends TestSuite
## The globe theater's machines tell the truth, apart from one light and one clock.

const FOLDER := "res://game/props/generated/museum_"


func test_globe_goes_dark_but_for_home() -> void:
	var globe := await _add("globe")
	globe.change(1)
	globe.face_home()
	check(globe.home_facing() > 0.96, "New York is not facing the console")
	globe._process(1.0)
	equal(globe.out_part, 0.0, "lights out with nobody there")
	globe.out_part = 0.01
	for i: int in 25:
		globe._process(1.0)
	equal(globe.out_part, 1.0, "lights out after 20 seconds")
	globe.change(-1)
	equal(globe.out_part, 0.0, "lights out on another world")
	var state: Dictionary = globe.capture()
	globe.change(3)
	globe.restore(state)
	equal(globe.world, 0, "remembered world")
	globe.queue_free()


func test_stars_are_where_they_should_be() -> void:
	# Polaris stands due north, as high as the latitude, at any hour.
	for when: float in [10.0, 100.3, 250.8]:
		var pole := MuseumStars.sky_at(when) * MuseumStars.direction(37.95, 89.26)
		check(absf(rad_to_deg(asin(pole.y)) - 40.76) < 0.8, "Polaris is at the wrong height")
		check(pole.z < -0.7, "Polaris is not in the north")
	# Orion's belt is due south near 9:55 PM on January 18, and Vega nearly overhead near 9 PM in mid August.
	var belt := MuseumStars.sky_at(17.0 + 21.9 / 24.0) * MuseumStars.direction(84.05, -1.2)
	check(absf(belt.x) < 0.08 and belt.z > 0.0, "Orion is not in the south: %s" % belt)
	var vega := MuseumStars.sky_at(226.0 + 20.95 / 24.0) * MuseumStars.direction(279.23, 38.78)
	check(vega.y > 0.99, "Vega is not overhead: %s" % vega)
	equal(MuseumStars.words_for(356.875), "December 23, 9:00 PM", "date")


func test_star_show_runs_and_ends() -> void:
	var stars := await _add("star_projector")
	stars.start_show()
	check(stars.on, "the show did not turn on the stars")
	for i: int in MuseumStars.SHOW.size():
		equal(stars.scene, i, "part of the show")
		check(not Voice.text_of(MuseumStars.SHOW[i]).is_empty(), "no words for part %d" % i)
		stars._on_said(MuseumStars.SHOW[i])
	equal(stars.scene, -1, "part after the end")
	stars.queue_free()


func test_eclipses_come_when_lined_up() -> void:
	var model := await _add("tellurion")
	model.day = 708.8
	equal(model.eclipse(), "Sun", "eclipse at new moon")
	model.day = 369.1
	equal(model.eclipse(), "Moon", "eclipse at full moon")
	model.day = 7.4
	equal(model.eclipse(), "", "eclipse at first quarter")
	equal(model.describe(), "First quarter", "phase")
	model.queue_free()


func test_pendulum_keeps_time_while_away() -> void:
	var pendulum := await _add("pendulum")
	pendulum.restore({"stood": Time.get_unix_time_from_system() - 3600.0})
	equal(pendulum.fallen(), 3, "pegs down after an hour")
	pendulum.restore({"stood": 0.0})
	equal(pendulum.fallen(), 72, "pegs down in the end")
	pendulum.queue_free()


func test_one_clock_has_stopped() -> void:
	var clocks := await _add("world_clocks")
	clocks._process(0.0)
	var now := Time.get_unix_time_from_system()
	for i: int in clocks.CITIES.size():
		var city: Array = clocks.CITIES[i]
		var wanted := clocks.STOPPED as float if i == 1 else fposmod(now + float(city[1]) * 3600.0, 43200.0)
		var off := absf(clocks.shown(i) - wanted)
		check(minf(off, 43200.0 - off) < 3.0, "%s shows the wrong time" % city[0])
	clocks.queue_free()


func _add(kind: String) -> Node:
	var made := (load(FOLDER + kind + ".tscn") as PackedScene).instantiate()
	add_child(made)
	await get_tree().process_frame
	return made
