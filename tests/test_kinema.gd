extends TestSuite
## The Cabinet of Moving Pictures: each exhibit by itself, in the lobby.

const PROPS := "res://data/props/theater_kinema.json"

var _builder := FloorGenerator.new()


## Built from its data, so that it needs no place on a floor.
func _exhibit(kind: String, sets: Dictionary = {}) -> Prop:
	var kinds: Dictionary = Building.read_json(PROPS).props
	var made := _builder._build_prop(kind, kinds[kind]) as Prop
	for key: String in sets:
		made.set(key, sets[key])
	made.position = Vector3(0, 40, 0) # Out of everyone's way.
	game.add_child(made)
	return made


func _use(at: Node, prompt: String) -> void:
	for node: Node in at.find_children("*", "Interactable", true, false):
		var thing := node as Interactable
		if thing.enabled and thing.prompt == prompt:
			thing.use(game.player)
			return
	check(false, "%s has nothing to '%s'" % [at.name, prompt])


func test_wheels_come_alive_and_run_down() -> void:
	await start_game()
	var zoetrope := _exhibit("kinema_zoetrope") as KinemaZoetrope
	_use(zoetrope, "Spin the zoetrope")
	check(game.player.station != null, "nobody is looking through the slots")
	var wheel := zoetrope.spinner
	check(wheel.speed > 0.0, "a push did not turn the drum")
	wheel.speed = KinemaZoetrope.HAND
	check(wheel.alive(KinemaZoetrope.SLOTS) > 0.9, "the pictures do not move at the right speed")
	equal(KinemaSpinner.new().alive(KinemaZoetrope.SLOTS), 0.0, "a drum at rest")
	wheel.speed = wheel.top
	equal(wheel.alive(KinemaZoetrope.SLOTS), 0.0, "a drum far too fast")
	for i: int in 3000:
		wheel.run(1.0 / 60.0)
	equal(wheel.speed, 0.0, "the drum after 50 seconds")
	zoetrope.change(1)
	var kept: Variant = zoetrope.capture()
	zoetrope.change(1)
	zoetrope.restore(kept)
	equal(zoetrope.strip, 1, "the strip kept")
	game.player.station.leave()
	var disc := _exhibit("kinema_phenakistoscope") as KinemaPhenakistoscope
	_use(disc, "Try this disc")
	equal(disc.disc, KinemaPhenakistoscope.DISCS.size() - 1, "the disc from the left hook")


func test_the_mare_runs_and_rests() -> void:
	await start_game()
	var horse := _exhibit("kinema_horse") as KinemaHorse
	equal(horse.plate(), KinemaHorse.STRIDE, "the photograph before anyone turns the crank")
	_use(horse, "Turn the crank")
	horse.crank.angle = 1.0
	horse.crank.speed = 6.0
	await get_tree().process_frame
	await get_tree().process_frame
	check(horse.plate() < KinemaHorse.STRIDE, "the mare is not running")
	await wait_until(func() -> bool: return horse.plate() == KinemaHorse.STRIDE, 5.0, "the mare to stand")


func test_the_lantern_and_the_thaumatrope() -> void:
	await start_game()
	var lantern := _exhibit("kinema_lantern") as KinemaLantern
	_use(lantern, "Light the lamp")
	check(lantern.lit, "the lamp is out")
	_use(lantern, "Push the slide")
	equal(lantern.slide, 1, "the slide")
	lantern.focus = KinemaLantern.SHARP
	equal(lantern.blur(), 0.0, "the blur in focus")
	var kept: Variant = JSON.parse_string(JSON.stringify(lantern.capture()))
	lantern.set_lit(false)
	lantern.restore(kept)
	check(lantern.lit and lantern.slide == 1, "the lantern forgot its lamp or slide")
	var card := _exhibit("kinema_thaumatrope") as KinemaThaumatrope
	equal(card.joined(), 0.0, "the card at rest")
	card.twist = KinemaThaumatrope.TIGHT
	await wait_until(func() -> bool: return card.joined() > 0.9, 3.0, "the bird to be in the cage")


func test_shadows_and_placards() -> void:
	await start_game()
	var theater := _exhibit("kinema_shadows") as KinemaShadows
	_use(theater, "Work the shadow theater")
	theater.held = 2
	theater.move(Vector3(9, 9, 9))
	check(is_equal_approx(theater.figures[2].z, KinemaShadows.FAR), "a figure held against the lamp")
	var kept: Variant = JSON.parse_string(JSON.stringify(theater.capture()))
	theater.move(Vector3(-0.2, 0, 0))
	theater.restore(kept)
	check(is_equal_approx(theater.figures[2].x, 0.44), "the figures moved")
	game.player.station.leave()
	for id: String in KinemaPlacard.CARDS:
		var card := _exhibit("kinema_placard", {"exhibit": id})
		check(card.find_children("*", "Label3D", true, false).size() == 3, id + " has no words")
	var plinth := _exhibit("kinema_plinth")
	_use(plinth, "Touch the plinth")
	equal(Captions.showing(game), "It is warm.", "the plinth")
