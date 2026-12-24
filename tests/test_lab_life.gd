extends LabSuite
## Specimen 9 and the life sciences laboratory, used on foot.


func _nine() -> LabLifeNine:
	return get_tree().get_first_node_in_group(LabLife.NINE) as LabLifeNine


func _find(prop: Node, words: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(words) and (node as Interactable).enabled:
			return node as Interactable
	check(false, "nothing called " + words)
	return null


func _hands() -> Hands:
	return Hands.of(game.player)


func _seconds(count: float) -> void:
	await physics_frames(ceili(count * Engine.physics_ticks_per_second))


## Leaves nothing in the player's hands.
func _empty_hands() -> void:
	if Hands.carried(game.player) != null:
		_hands().discard()


## Takes foods from the shelves and puts them in the dish.
func _cook(foods: Array[String], warm: bool) -> void:
	var pantry := await enter("LifePantry")
	var stove := await enter("LifeStove") as LabLifeStove
	for id: String in foods:
		await stand(pantry, Vector3(0.0, 0, 1.0))
		await use(_find(pantry, "Take the " + LabLifeFood.title(id).to_lower()), "the " + id)
		check(Hands.carried(game.player) != null, "no %s in hand" % id)
		await stand(stove, Vector3(-0.3, 0, 0.85))
		await use(stove._bowl, "the dish")
	equal(stove.foods(), foods, "what is in the dish")
	if warm:
		await use(_find(stove, "Turn on the hot plate"), "the hot plate")
		await wait_until(func() -> bool: return stove.heat > 42.0, 12.0, "the dish to warm")
		await use(_find(stove, "Turn off the hot plate"), "the hot plate")
	await use(stove._bowl, "the dish")
	check(Hands.carried(game.player) is LabLifeDish, "the dish should be in hand")


func _serve() -> void:
	var hatch := await enter("LifeHatch") as LabLifeHatch
	await stand(hatch, Vector3(0, 0, 1.0))
	await use(hatch.get_node("Tray") as Interactable, "the hatch")
	check(hatch.dish() != null, "the dish should be in the tray")
	await _seconds(1.0)
	await stand(hatch, Vector3(0.6, 0, 2.6))


func test_lab_life_dinner() -> void:
	await enter("LifeNine")
	var guest := _nine()
	equal(guest.doing, LabLifeNine.Doing.HIDE, "it starts in its tent")
	await stand_on(12.4, 11.4)
	await wait_until(func() -> bool: return guest.doing == LabLifeNine.Doing.PEEK, 12.0, "it to look out")
	await wait_until(func() -> bool: return guest.doing not in [LabLifeNine.Doing.PEEK, LabLifeNine.Doing.HIDE], 14.0, "it to come out")
	# A wrong dinner first
	await _cook(["beets"], false)
	await _serve()
	await wait_until(func() -> bool: return guest.tries.size() == 1, 20.0, "it to try the beets")
	check(not guest.tries[0].liked, "it should not like cold beets")
	check(not lab().has_stamp("life"), "no stamp for beets")
	var hatch := await enter("LifeHatch") as LabLifeHatch
	await wait_until(func() -> bool: return not hatch.is_in, 8.0, "the tray to come back")
	await _seconds(1.0)
	await stand(hatch, Vector3(0, 0, 1.0))
	await use(hatch.get_node("Tray") as Interactable, "the tray")
	check(Hands.carried(game.player) is LabLifeDish, "the beets should be in hand")
	var stove := await enter("LifeStove")
	await stand(stove, Vector3(0.5, 0, 0.85))
	await use(_find(stove, "Scrape"), "the bucket")
	check(Hands.carried(game.player) == null, "the beets should be gone")
	# Then the right one
	var good: Array[String] = ["custard", "saltines"]
	check(LabLifeFood.is_liked(LabLifeFood.verdict(good, 45.0)), "it should like custard and crackers")
	await _cook(good, true)
	await _serve()
	await wait_until(func() -> bool: return guest.meals == 1, 30.0, "it to eat")
	check(lab().has_stamp("life"), "feeding it should stamp the card")
	check(guest.trust >= 0.65, "it should trust the visitor")
	# It remembers
	var saved: Variant = JSON.parse_string(JSON.stringify(guest.capture()))
	guest.trust = 0.0
	guest.tries.clear()
	guest.restore(saved)
	equal(guest.tries.size(), 2, "dishes it remembers")
	check(guest.trust >= 0.65 and guest.meals == 1, "it should remember a friend")
	_empty_hands()


func test_lab_life_friend() -> void:
	await enter("LifeNine")
	var guest := _nine()
	guest.trust = 0.9
	guest.at = Vector2(-0.6, -0.3)
	guest._begin(LabLifeNine.Doing.WATCH)
	var front := await enter("LifeHabitat") as LabLifeFront
	await stand(front, Vector3(-1.9, 0, -0.2))
	await _seconds(0.5)
	await use(guest.body.get_node("Touch") as Interactable, "Specimen 9")
	await _seconds(0.2)
	equal(guest.doing, LabLifeNine.Doing.TOUCH, "it should lean into a hand")
	await wait_until(func() -> bool: return guest.doing != LabLifeNine.Doing.TOUCH, 6.0, "it to finish")
	# The ball rolls and stays inside
	var ball := await enter("LifeBall") as LabLifeBall
	await stand(front, Vector3(ball.at.x - 1.0, 0, ball.at.y))
	await use(_find(ball, "Roll the ball"), "the ball")
	await _seconds(0.1)
	check(ball.speed.length() > 0.2, "the ball should roll")
	await _seconds(4.0)
	check(absf(ball.at.x) < 3.05 and absf(ball.at.y) < 2.2, "the ball should stay in the habitat")
	# The sun
	var sun := await enter("LifeSun") as LabLifeSun
	await stand(front, Vector3(0.5, 0, -1.0))
	await use(_find(sun, ""), "the sun lamp")
	check(sun.is_on == guest.sun_is_on, "it should know about the sun")
	# The door will not stay shut
	await stand(front, Vector3(-1.5, 0, 0.2))
	var door := front.find_child("Door", true, false) as Interactable
	await use(door, "the habitat's door")
	check(front._is_shut, "the door should close")
	await wait_until(func() -> bool: return not front._is_shut, 6.0, "the door to open again")
	# The flashlight
	await stand(front, Vector3(-4.0, 0, -2.1))
	await use(front.get_node("Hook") as Interactable, "the flashlight")
	check(Hands.has(game.player, "flashlight"), "no flashlight")
	await stand(front, Vector3(-4.2, 0, 0.9))
	await press(&"use_held")
	await look_at_point(front.to_global(Vector3(-1.0, 0, -0.5)))
	await wait_until(func() -> bool: return guest.doing == LabLifeNine.Doing.LIGHT, 5.0, "it to chase the light")
	_empty_hands()
	await use(front.get_node("TapWest") as Interactable, "the glass")
	# It copies a crouch
	guest._begin(LabLifeNine.Doing.WATCH)
	var before := guest.copied
	Input.action_press(&"crouch")
	await wait_until(func() -> bool: return guest.copied > before, 12.0, "it to crouch too")
	Input.action_release(&"crouch")


func test_lab_life_song_and_story() -> void:
	var chimes := await enter("LifeChimes") as LabLifeChimes
	var guest := _nine()
	guest.trust = 0.6
	guest._begin(LabLifeNine.Doing.WATCH)
	await stand(chimes, Vector3(0, 0, 0.7))
	var bars := chimes.find_children("*", "Interactable", true, false)
	for i: int in [0, 2, 4]:
		await use(bars[i] as Interactable, "bar %d" % i)
	await wait_until(func() -> bool: return guest.doing == LabLifeNine.Doing.SING, 6.0, "it to sing back")
	equal(guest.song, [0, 2, 4] as Array[int], "the song it keeps")
	var tape := await enter("LifeTape") as LabLifeTape
	await stand(tape, Vector3(0, 0, 0.8))
	await use(_find(tape, "Play the bedtime tape"), "the tape")
	await wait_until(guest.is_asleep, 60.0, "it to fall asleep")
	if tape._is_running:
		await use(_find(tape, "Stop"), "the tape")
		check(not tape._is_running, "the tape should stop")
	var chart := await enter("LifeFacts")
	await stand(chart, Vector3(0, -1.55, 1.0))
	await use(_find(chart, "Look"), "the chart")


func test_lab_life_drawers() -> void:
	var drawers := await enter("LifeDrawers") as LabLifeDrawers
	for i: int in [0, 4, 8]:
		await stand(drawers, Vector3((i % 3 - 1) * 0.42, 0, 1.0))
		await use(drawers._handles[i], "drawer %d" % i)
		check(drawers.open[i], "drawer %d should be open" % i)
		await _seconds(0.8)
		await use(drawers._handles[i], "drawer %d" % i)
		check(not drawers.open[i], "drawer %d should be shut" % i)
		await _seconds(0.8)


func test_lab_life_microscope() -> void:
	var scope := await enter("LifeMicroscope") as LabLifeMicroscope
	await stand(scope, Vector3(0, -0.92, 0.75))
	await use(_find(scope, "Look into"), "the microscope")
	await _seconds(0.8)
	check(game.player.station != null, "not at the eyepiece")
	await press(&"right")
	await settle()
	equal(scope.slide, 1, "the second slide")
	scope.focus = 0.0
	var worst := 1.0
	var best := 0.0
	for i: int in 41:
		scope.focus = i / 20.0 - 1.0
		best = maxf(best, scope.sharpness())
		worst = minf(worst, scope.sharpness())
	check(best > 0.9 and worst < 0.5, "focus should matter: %f to %f" % [worst, best])
	var saved: Variant = JSON.parse_string(JSON.stringify(scope.capture()))
	scope.restore(saved)
	game.player.station.leave()
	await _seconds(0.8)


func test_lab_life_glove_box() -> void:
	var box := await enter("LifeGloveBox") as LabLifeGloveBox
	await stand(box, Vector3(0, 0, 0.85))
	await use(_find(box, "Put your hands"), "the gloves")
	await _seconds(0.8)
	box.take_hold()
	check(box.is_holding, "it should be held")
	for i: int in 900: # Turn it by feel: keep whatever makes it hum louder.
		if box.rightness() > 0.985:
			break
		var way := [Vector2(0.06, 0), Vector2(-0.06, 0), Vector2(0, 0.06), Vector2(0, -0.06)][i % 4] as Vector2
		var before := box.rightness()
		box.turn(way)
		if box.rightness() < before:
			box.turn(-way)
	await wait_until(func() -> bool: return box.times == 1, 8.0, "it to open")
	equal(JSON.parse_string(JSON.stringify(box.capture())), 1.0, "it should be remembered")
	game.player.station.leave()
	await _seconds(0.5)


func test_lab_life_xray() -> void:
	var box := await enter("LifeXray") as LabLifeXray
	await stand(box, Vector3(0.4, 0, 1.0))
	await use(box._switch, "the switch")
	check(box.is_lit, "it should be lit")
	await stand(box, Vector3(-0.3, 0, 0.9))
	await use(_find(box, "Hang the film"), "a film")
	check(box.hung.any(func(film: int) -> bool: return film >= 0), "a film should hang")
	var saved: Variant = JSON.parse_string(JSON.stringify(box.capture()))
	var hung := box.hung.duplicate()
	box.hung = [-1, -1, -1]
	box.restore(saved)
	equal(box.hung, hung, "films after a restore")


func test_lab_life_garden() -> void:
	var garden := await enter("LifeGarden") as LabLifeGarden
	var pot := -1
	for i: int in garden.pots.size():
		if garden.pots[i].is_empty() or int(garden.pots[i][0]) < 0:
			pot = i
			break
	check(pot >= 0, "there should be an empty pot")
	await stand(garden, Vector3(-0.8, 0, 0.85))
	await use(_find(garden, "Take seeds"), "the seeds")
	await stand(garden, Vector3(-1.05 + pot * 0.4, 0, 0.8))
	await use(garden._handles[pot], "the pot")
	await stand(garden, Vector3(1.3, 0, 0.8))
	await use(_find(garden, "Take the watering can"), "the can")
	await stand(garden, Vector3(-1.05 + pot * 0.4, 0, 0.8))
	await use(garden._handles[pot], "the pot")
	var before := str(garden.pots[pot])
	await look_at_point(garden.to_global(Vector3(-1.05 + pot * 0.4, 1.0, 0.12)))
	await _seconds(8.0)
	equal(str(garden.pots[pot]), before, "nothing grows while watched")
	game.player.yaw += PI
	await wait_until(func() -> bool: return str(garden.pots[pot]) != before, 30.0, "it to grow unwatched")
	var saved: Variant = JSON.parse_string(JSON.stringify(garden.capture()))
	garden.restore(saved)
	_empty_hands()


func test_lab_life_scale() -> void:
	var scale_ := await enter("LifeScale") as LabLifeScale
	var before := scale_.marks.size()
	await stand(scale_, Vector3(0, 0.09, 0.42))
	await _seconds(1.0)
	game.player.yaw = scale_.global_rotation.y + PI
	await use(scale_.get_node("Rod") as Interactable, "the rod")
	await _seconds(1.5)
	equal(scale_.marks.size(), before + 1, "marks on the chart")
	var saved: Variant = JSON.parse_string(JSON.stringify(scale_.capture()))
	scale_.restore(saved)
	equal(scale_.marks.size(), before + 1, "marks after a restore")
	await stand(scale_, Vector3(0, 0, 1.3))
	await use(scale_.get_node("Beam") as Interactable, "the beam")


func test_lab_life_wash_and_shower() -> void:
	var shower := await enter("LifeShower") as LabLifeShower
	await stand(shower, Vector3(0.2, 0, 1.25))
	await use(shower._pull, "the chain")
	await _seconds(0.5)
	check(shower.is_raining, "it should rain")
	await use(shower._wash, "the eyewash")
	check(shower.is_washing, "the eyewash should run")
	var wash := await enter("LifeWash")
	await stand(wash, Vector3(0, 0, 0.9))
	await use(_find(wash, "Push the soap"), "the soap")
	await use(_find(wash, "Pull a paper"), "the towels")
	check(Hands.carried(game.player) != null, "no towel")
	_empty_hands()
	for id: String in ["LifeCupboard1", "LifeCupboard2"]:
		var cupboard := await enter(id)
		await use(_find(cupboard, "Open"), "a cupboard")


func test_lab_life_incubators_and_tanks() -> void:
	for id: String in ["LifeIncubator1", "LifeIncubator2"]:
		var box := await enter(id) as LabLifeIncubator
		await stand(box, Vector3(0.2, 0, 1.0))
		await use(box.get_node("Crank") as Interactable, "the crank")
		check(box.turns > 0, "it should turn")
		await _seconds(1.5)
		await use(box._door_handle, "its door")
		check(box.is_open, "it should open")
		await _seconds(1.0)
		await stand(box, Vector3(-0.2, 0, 1.1))
		box._swing(false)
		await _seconds(1.0)
	var tanks := await enter("LifeTanks") as LabLifeTanks
	await stand(tanks, Vector3(-0.6, 0, 0.9))
	var had := tanks.has_air
	await use(tanks._air_handle, "the air pump")
	check(tanks.has_air != had, "the pump should change")
	for i: int in 2:
		await stand(tanks, Vector3(i * 0.6, 0, 0.9))
		await use(_find(tanks, ["Touch the glass", "Give it a turn"][i]), "tank %d" % (i + 2))


func test_lab_life_desk_and_bench() -> void:
	var desk := await enter("LifeDesk") as LabLifeDesk
	await stand(desk, Vector3(0.45, 0, 0.95))
	await use(desk.get_node("Machine") as Interactable, "the dictating machine")
	var lit := desk.is_lit
	await stand(desk, Vector3(-0.5, 0, 0.8))
	await use(desk._lamp_handle, "the lamp")
	check(desk.is_lit != lit, "the lamp should change")
	var book := (await enter("LifeNotebook"))
	await stand(desk, Vector3(-0.1, 0, 0.8))
	await use(book.find_children("*", "Interactable", true, false)[0] as Interactable, "the notebook")
	await _seconds(0.8)
	if game.player.station != null:
		game.player.station.leave()
		await _seconds(0.5)
	var bench := await enter("LifeIsland") as LabLifeBench
	await stand(bench, Vector3(0.25, 0, 0.9))
	await use(bench._flame_handle, "the burner")
	check(bench.is_lit, "the burner should be lit")
	await use(_find(bench, "Swirl"), "the flask")
	equal(bench.color, 1, "its color")
	await stand(bench, Vector3(1.2, 0, 0.9))
	await use(bench._spin_handle, "the centrifuge")
	check(bench.is_spinning, "it should spin")
	for id: String in ["LifeStool1", "LifeChair", "LifeDeskChair"]:
		var seat := await enter(id)
		await stand(seat, Vector3(0, 0, 1.0))
		await use(_find(seat, "Sit"), id)
		await _seconds(1.2)
		check(game.player.seat != null, "not sitting on " + id)
		game.player.stand()
		await _seconds(1.0)
