extends TestSuite
## The Well: the ride, the rail around it, and what it remembers.

const KINDS := {"aq_well_shaft": 0.0, "aq_well_rim": 4.0, "aq_bell": 4.0}
const AT := Vector3(0, 100, 0)

var _shaft: WellShaft
var _bell: WellBell
var _rim: Node3D


## Builds the Well high over the lobby, with a floor around it.
func _start() -> void:
	await start_game()
	var root := game.floors.floor_root
	var ground := StaticBody3D.new()
	root.add_child(ground)
	for side: float in [-1.0, 1.0]:
		Blocks.add_shape(ground, "Long", Vector3(16, 0.2, 4), AT + Vector3(0, 3.9, side * 4.7))
		Blocks.add_shape(ground, "Wide", Vector3(4, 0.2, 5.4), AT + Vector3(side * 5.0, 3.9, 0))
	var made: Dictionary[String, Node3D] = {}
	for kind: String in KINDS:
		var node := (load("res://game/props/generated/%s.tscn" % kind) as PackedScene).instantiate() as Node3D
		node.position = AT + Vector3.UP * float(KINDS[kind])
		root.add_child(node)
		made[kind] = node
	_shaft = made.aq_well_shaft as WellShaft
	_bell = made.aq_bell as WellBell
	_rim = made.aq_well_rim
	await wait_until(func() -> bool: return _bell.is_processing(), 5.0, "the bell to be built")
	game.player.place(_bell.to_global(Vector3(0, 0.02, 3.5)), 0.0)
	await physics_frames(4)


func test_well_ride_down_and_up() -> void:
	await _start()
	var body := game.player.global_position
	await look_at_point(_bell.to_global(Vector3(0, 1.2, 2.9)))
	equal(game.player.target, _bell.ride, "looking at the bell")
	await press(&"interact")
	equal(game.player.station, _bell.ride, "station after boarding")
	Input.action_press(&"back")
	await wait_until(func() -> bool: return _bell.depth() > 1.5, 15.0, "the water to close over")
	check(_bell.global_position.distance_to(body) < 6.0, "the bell's stand moved")
	_bell.way = WellBell.DOCK + WellBell.DROP - 0.6
	await wait_until(func() -> bool: return _bell.way > WellBell.DOCK + WellBell.DROP - 0.03, 8.0, "the end of the cable")
	check(absf(_bell.depth() - 43.0) < 0.5, "it stops at %.1f m" % _bell.depth())
	var said := _bell.reading()
	await physics_frames(60)
	check(_bell.reading() > said, "the needle stopped")
	Input.action_release(&"back")
	_shaft.giant.pass_by()
	check(_shaft.giant.passing, "nothing passes")
	_bell.switch_lamp()
	await wait_until(func() -> bool: return _shaft.far_lights > 0.0, 4.0, "the lights below")
	_bell.switch_lamp()
	_bell.way = WellBell.DOCK + 1.0
	Input.action_press(&"forward")
	await wait_until(_bell.is_home, 12.0, "the bell to come back up")
	Input.action_release(&"forward")
	await press(&"leave")
	equal(game.player.station, null, "station after climbing out")
	check(game.player.global_position.distance_to(body) < 0.1, "the player moved")
	check(_bell.deepest > 42.0, "it forgot how deep it went")


func test_well_leave_from_below() -> void:
	await _start()
	_bell.ride.use(game.player)
	_bell.way = WellBell.DOCK + 30.0
	await physics_frames(10)
	check(AudioServer.get_bus_effect_count(0) > 0, "nothing sounds muffled")
	check(not game.player.camera.get_cull_mask_value(2), "the city shows under the street")
	await press(&"leave")
	await wait_until(func() -> bool: return game.player.station == null, 3.0, "the ride to end")
	check(_bell.is_home(), "the bell stayed down")
	equal(AudioServer.get_bus_effect_count(0), 0, "effects left on the sound")
	check(game.player.camera.get_cull_mask_value(2), "the city stayed hidden")
	var saved: Variant = JSON.parse_string(JSON.stringify(_bell.capture()))
	var deepest := _bell.deepest
	_bell.deepest = 0.0
	_bell.restore(saved)
	check(absf(_bell.deepest - deepest) < 0.01 and deepest > 20.0, "the deepest dive was forgotten")


func test_well_cannot_be_fallen_into() -> void:
	await _start()
	var middle := _bell.global_position
	for start: Array in [[Vector3(0, 0.02, 4.0), 0.0], [Vector3(4.4, 0.02, 0), PI / 2.0], [Vector3(0, 0.02, -4.0), PI], [Vector3(-4.4, 0.02, 2.4), -PI / 2.0], [Vector3(3.9, 0.02, 3.6), PI / 4.0]]:
		game.player.place(middle + (start[0] as Vector3), start[1])
		Input.action_press(&"forward")
		Input.action_press(&"sprint")
		await physics_frames(50)
		Input.action_release(&"forward")
		Input.action_release(&"sprint")
		var at := game.player.global_position - middle
		check(at.y > -0.1 and (absf(at.x) > WellShaft.HALF.x or absf(at.z) > WellShaft.HALF.y), "walked into the Well at %s" % at)


func test_well_answers_and_gives_back() -> void:
	await _start()
	_shaft.answer(0.1)
	await wait_until(func() -> bool: return _shaft.answers == 1 and _shaft.water_risen() > 0.001, 4.0, "an answer from below")
	var pen := Held.new(&"pen", "Pen")
	Hands.of(game.player).take(pen)
	var dropped := Hands.of(game.player).put_down()
	dropped.global_position = _bell.to_global(Vector3(1.5, 0.3, 1.2))
	var sunk: Dictionary = _rim.get(&"_sunk")
	await wait_until(func() -> bool: return sunk.has(dropped), 4.0, "it to sink")
	sunk[dropped] = 0.0
	await wait_until(func() -> bool: return _bell.to_local(dropped.global_position).z > 3.0, 3.0, "it to come back")
	_bell.send_down()
	await wait_until(func() -> bool: return _bell.way > 0.5, 4.0, "the empty bell to leave")
	check(not _bell.ride.enabled, "the bell can be boarded while it is away")
