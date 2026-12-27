extends LabSuite
## The secret lab's physics rooms: the centrifuge, Sample 9 and the working laboratory.


func _child(prop: Node3D, id: String) -> Interactable:
	var found := prop.find_child(id, true, false) as Interactable
	check(found != null, "%s has no %s" % [prop.name, id])
	return found


## The first thing to use whose prompt starts like this.
func _named(prop: Node3D, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(prompt):
			return node as Interactable
	check(false, "%s has nothing to %s" % [prop.name, prompt])
	return null


## Leaves what is in use, and waits for the view to come back.
func _step_back() -> void:
	await press(&"leave")
	await wait_until(func() -> bool: return game.player._station_blend == 0.0, 3.0, "the view to come back")
	await physics_frames(2)


func _saved(thing: Object) -> Variant:
	return JSON.parse_string(JSON.stringify(thing.call(&"capture")))


func test_lab_physics_ride_the_centrifuge() -> void:
	var arm := await enter("PhysicsCentrifuge") as LabPhysicsCentrifuge
	await stand(arm, Vector3(3.6, 0, 0))
	await use(arm.seat, "the centrifuge's seat")
	check(arm.is_ridden(), "nobody is in the cab")
	await get_tree().create_timer(0.8).timeout
	equal(arm.pull(), 1.0, "G at rest")
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return arm.lever >= 1.0, 6.0, "the lever")
	Input.action_release(&"forward")
	await wait_until(func() -> bool: return arm.pull() > 2.0, 12.0, "two G")
	check(not lab().has_stamp("spin"), "stamped before there was much of a ride")
	await wait_until(func() -> bool: return arm.pull() >= 5.45, 20.0, "five and a half G")
	check(lab().has_stamp("spin"), "no stamp for the ride")
	check(absf(arm.rpm() - 49.2) < 1.5, "5.5 G at %.1f rpm" % arm.rpm())
	await wait_until(func() -> bool: return arm._blood > 0.7, 8.0, "the edges going gray")
	check(arm.seat.field_of_view > 40.0 and arm.seat.field_of_view < Settings.field_of_view, "the view did not close in")
	# The floor of the cab points along the pull.
	check(absf(arm._tilt - atan(sqrt(5.5 * 5.5 - 1.0))) < 0.08, "the cab hangs wrong: %.2f" % arm._tilt)
	# The lamps
	await wait_until(func() -> bool: return arm._lamp >= 0, 8.0, "a lamp")
	var seen := arm.lamps_seen
	await press(&"fire")
	equal(arm.lamps_seen, seen + 1, "lamps answered")
	# Out at full speed, with a lamp still lit
	arm._light_lamp(1)
	var lit := arm.lamps_lit
	await _step_back()
	check(game.player.station == null, "cannot get out")
	equal(arm.lamps_lit, lit - 1, "a lamp they had no time for should not count")
	check(game.player.camera.global_position.distance_to(arm.to_global(Vector3(3.6, 1.67, 0))) < 0.5, "left somewhere strange")
	check(arm._tunnel == null, "the gray stayed")
	check(not arm.seat.enabled, "the cab can be boarded while it moves")
	await wait_until(func() -> bool: return not arm.is_processing(), 30.0, "the arm to rest")
	check(absf(arm._arm.rotation.y) < 0.02, "the cab is not at the gate")
	check(arm.seat.enabled, "nobody can ride again")
	check(arm.best > 5.4 and arm.rides == 1, "the best ride is %.2f" % arm.best)
	var state: Variant = _saved(arm)
	arm.best = 1.0
	arm.trace.clear()
	arm.restore(state)
	check(arm.best > 5.4 and arm.trace.size() > 20, "the ride was forgotten")


func test_lab_physics_run_the_centrifuge_empty() -> void:
	var desk := await enter("PhysicsSpinDesk") as LabPhysicsSpinDesk
	var arm := game.floors.floor_root.get_node(^"Generated/Props/PhysicsCentrifuge") as LabPhysicsCentrifuge
	await stand(desk, Vector3(0, 0, 1.0))
	await use(desk.station_at_desk, "the centrifuge's desk")
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return arm.pull() > 2.6, 20.0, "the arm to turn")
	Input.action_release(&"forward")
	check(not lab().has_stamp("spin"), "an empty run is not a ride")
	check(arm.trace.size() > 4 and desk._drawn > 2, "nothing on the paper")
	await _step_back()
	# The button at the gate stops it. The rail keeps people out.
	await stand(arm, Vector3(3.55, 0, -0.72))
	await use(_child(arm, "Stop"), "the stop button")
	equal(arm.lever, 0.0, "the lever after the button")
	await wait_until(func() -> bool: return not arm.is_moving(), 30.0, "the arm to stop")
	var space := game.get_world_3d().direct_space_state
	for i: int in 24:
		var a := TAU * i / 24.0
		var query := PhysicsRayQueryParameters3D.create(arm.to_global(Vector3(cos(a) * 3.2, 0.5, sin(a) * 3.2)), arm.to_global(Vector3(cos(a) * 2.4, 0.5, sin(a) * 2.4)), 1)
		check(not space.intersect_ray(query).is_empty(), "a gap in the rail at %d degrees" % rad_to_deg(a))


func test_lab_physics_sample_nine() -> void:
	var desk := await enter("PhysicsCellDesk") as LabPhysicsCellDesk
	var cell := game.floors.floor_root.get_node(^"Generated/Props/PhysicsCradle") as LabPhysicsCell
	var told: Array[float] = []
	lab().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"sample":
			told.append(float(about.power)))
	await stand(desk, Vector3(0.1, 0, 1.0))
	await use(desk.station_at_desk, "the test cell's desk")
	await get_tree().create_timer(0.3).timeout
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return cell.setting >= 13.0, 4.0, "the setting to rise")
	Input.action_release(&"forward")
	for id: String in LabPhysicsCell.THINGS:
		var wanted: float = LabPhysicsCell.THINGS[id][2]
		cell.set_to(wanted)
		if not await wait_until(func() -> bool: return id in cell.found, 14.0, "the %s to hang still" % id):
			break
		check(cell.body_of(id).position.y > 0.35, "the %s is not in the air" % id)
	equal(cell.found.size(), 8, "things that hung still")
	check(told.size() > 3 and told.max() <= 1.0, "nobody was told of the sample")
	# Sideways, and then up
	cell.set_to(82.0)
	await wait_until(func() -> bool: return cell.body_of("anvil").position.x > 1.4, 12.0, "the anvil to fall east")
	cell.set_to(100.0)
	await wait_until(func() -> bool: return LabPhysicsCell.THINGS.keys().all(func(id: String) -> bool: return cell.body_of(id).position.y > 2.1), 20.0, "everything to fall up")
	for id: String in LabPhysicsCell.THINGS:
		check(cell.body_of(id).position.y > 2.1, "the %s stayed at %s" % [id, cell.body_of(id).position])
	for id: String in LabPhysicsCell.THINGS:
		check(LabPhysicsCell.SPACE.grow(0.1).has_point(Vector2(cell.body_of(id).position.x, cell.body_of(id).position.z)), "the %s got out" % id)
	await press(&"fire")
	await wait_until(func() -> bool: return cell.body_of("apple").position.distance_to(cell._homes["apple"].origin) < 0.01 and not cell.is_physics_processing(), 12.0, "HOME")
	equal(told[-1], 0.0, "the last word of the sample")
	await _step_back()
	var state: Variant = _saved(cell)
	cell.found.clear()
	cell.restore(state)
	equal(cell.found.size(), 8, "things remembered")
	check(desk._dots["mug"].visible, "the chart lost its dots")
	# By hand, over the rail
	await stand(cell, Vector3(-0.5, 0, 3.05))
	await use(cell._handles["ball"], "the ball")


func test_lab_physics_sample_starts_again_after_home() -> void:
	var cell := await enter("PhysicsCradle") as LabPhysicsCell
	await stand(cell, Vector3(0, 0, 3.1))
	cell.set_to(20.0)
	await wait_until(func() -> bool: return "ball" in cell.found, 8.0, "the ball")
	cell.home()
	await physics_frames(20)
	cell.set_to(20.0) # In the middle of it
	cell._still["ball"] = 0.0
	await wait_until(func() -> bool: return cell._still["ball"] > 1.0, 8.0, "the ball to hang again")
	cell.home()
	await wait_until(func() -> bool: return not cell.is_physics_processing(), 12.0, "the cell to rest")


func test_lab_physics_bench() -> void:
	var chamber := await enter("PhysicsChamber")
	await stand(chamber, Vector3(0, -0.92, 1.35))
	var look := chamber.get_node(^"Station") as PropStation
	await use(look, "the cloud chamber")
	await get_tree().create_timer(0.4).timeout
	chamber.call(&"put_in", 1)
	await press(&"fire")
	check(chamber.get(&"magnet"), "the magnet did not move")
	await wait_until(func() -> bool: return int((chamber.get(&"seen") as Dictionary).get("alpha", 0)) > 2, 8.0, "alphas")
	chamber.call(&"put_in", 2)
	await wait_until(func() -> bool: return int((chamber.get(&"seen") as Dictionary).get("corner", 0)) > 0, 12.0, "a trail with a corner")
	await _step_back()
	await use(_child(chamber, "Lamp"), "the chamber's lamp")
	check(not chamber.get(&"light"), "the lamp stayed on")
	var state: Variant = _saved(chamber)
	chamber.call(&"put_in", 0)
	chamber.call(&"restore", state)
	equal(chamber.get(&"source"), 2, "what was in the chamber")
	# Pendulums: together again after a minute
	var row := await enter("PhysicsPendulums")
	await stand(row, Vector3(0, -0.92, 1.2))
	await wait_until(func() -> bool: return game.player.velocity.length() < 0.1, 2.0, "standing still")
	await use(_named(row, "Let the pendulums go"), "the pendulums")
	row.set(&"_since", 30.0)
	check(absf(float(row.call(&"angle_of", 0)) - float(row.call(&"angle_of", 1))) > 0.5, "neighbors are in step halfway")
	row.set(&"_since", 60.0)
	check(absf(float(row.call(&"angle_of", 0)) - float(row.call(&"angle_of", 11))) < 0.01, "not together after a minute")
	await use(_named(row, "Catch the pendulums"), "the pendulums again")
	var newton := await enter("PhysicsNewton")
	await stand(newton, Vector3(0, -0.92, 1.1))
	await use(_named(newton, "Pull back"), "the five balls")
	equal(newton.get(&"pulled"), 1, "balls pulled")
	var gyro := await enter("PhysicsGyro")
	await stand(gyro, Vector3(-0.3, -0.92, -1.1)) if gyro.global_basis.z.z > 0.0 else await stand(gyro, Vector3(0, -0.92, 1.15))
	await use(_named(gyro, "Spin"), "the wheel")
	await get_tree().create_timer(3.0).timeout
	check(float(gyro.get(&"_down")) < 0.2, "a spinning wheel fell")
	var early: float = gyro.call(&"round_speed")
	await get_tree().create_timer(6.0).timeout
	check(float(gyro.call(&"round_speed")) > early, "it does not go round faster as it slows")


func test_lab_physics_wall_bench() -> void:
	var fall := await enter("PhysicsFall")
	await stand(fall, Vector3(0.1, -0.92, 1.1))
	await use(_child(fall, "Tube"), "the glass tube")
	await wait_until(func() -> bool: return float(fall.get(&"feather_time")) > 0.0, 8.0, "the feather in air")
	check(float(fall.get(&"feather_time")) > float(fall.get(&"coin_time")) * 2.5, "the feather was not late")
	await use(_child(fall, "Pump"), "the pump")
	await wait_until(func() -> bool: return float(fall.get(&"air")) == 0.0, 10.0, "the vacuum")
	await use(_child(fall, "Tube"), "the glass tube again")
	await wait_until(func() -> bool: return float(fall.get(&"_since")) >= 0.0, 2.0, "the tube to turn")
	await wait_until(func() -> bool: return float(fall.get(&"feather_time")) > 0.0 and float(fall.get(&"_since")) < 0.0, 4.0, "both to land")
	check(absf(float(fall.get(&"feather_time")) - float(fall.get(&"coin_time"))) < 0.04, "apart in a vacuum")
	fall.call(&"restore", _saved(fall))
	await use(_child(fall, "Pump"), "the pump, off")
	var magnet := await enter("PhysicsMagnet")
	await stand(magnet, Vector3(0, -0.92, 1.1))
	await use(_named(magnet, "Drop"), "the magnets")
	await wait_until(func() -> bool: return (magnet.get(&"times") as Array)[1] > 0.0, 9.0, "the slow magnet")
	var times: Array = magnet.get(&"times")
	check(float(times[1]) > 5.0 and float(times[0]) < 0.5, "the magnets took %s" % [times])
	var spectra := await enter("PhysicsSpectra")
	await stand(spectra, Vector3(0, -0.92, 1.1))
	await use(_child(spectra, "Next"), "the next tube of gas")
	equal(spectra.get(&"gas"), 1, "the tube of gas")
	check(spectra.get(&"on"), "the tube is dark")
	await use(_child(spectra, "Switch"), "the tube's switch")
	check(not spectra.get(&"on"), "the tube is still lit")
	spectra.call(&"restore", {"gas": 5, "on": true})
	check((spectra.get(&"_line") as Node3D).visible, "Sample 9 has no line")
	var two := await enter("PhysicsDouble")
	await stand(two, Vector3(0, -2.02, 1.3))
	await use(_named(two, "Give"), "the double pendulum")
	await wait_until(func() -> bool: return absf((two.get(&"state") as Vector4).x) > 0.5, 3.0, "the double pendulum to swing")
	await wait_until(func() -> bool: return not two.is_processing(), 90.0, "it to come to rest")


func test_lab_physics_slide_rule_multiplies() -> void:
	var rule := await enter("PhysicsRule")
	await stand(rule, Vector3(0, -0.92, 1.1))
	await use(rule.get_node(^"Station") as Interactable, "the slide rule")
	rule.set(&"slid", log(2.0) / log(10.0))
	rule.set(&"hair", log(6.0) / log(10.0))
	equal(rule.call(&"reading"), "2.00  x  3.00  =  6.00", "the sum")
	Input.action_press(&"right")
	await wait_until(func() -> bool: return float(rule.get(&"slid")) > 0.45, 4.0, "the slide")
	Input.action_release(&"right")
	await _step_back()
	var state: Variant = _saved(rule)
	rule.set(&"slid", 0.0)
	rule.call(&"restore", state)
	check(float(rule.get(&"slid")) > 0.44, "the slide went back")


func test_lab_physics_wind_tunnel() -> void:
	var tunnel := await enter("PhysicsTunnel") as LabPhysicsTunnel
	await stand(tunnel, Vector3(0, 0, 1.15))
	await use(tunnel.get_node(^"Station") as Interactable, "the wind tunnel")
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return tunnel.speed > 98.0, 10.0, "the wind")
	Input.action_release(&"forward")
	var level := tunnel.forces().x
	tunnel.angle = 10.0
	check(tunnel.forces().x > level * 2.0, "tipping the wing gives no lift")
	var high := tunnel.forces().x
	tunnel.angle = 22.0
	check(tunnel.forces().x < high and tunnel.breaking() > 0.9, "the wing does not stall")
	await press(&"fire")
	check(tunnel.model == 1 and tunnel.forces().y > 0.0, "the ball has no drag")
	tunnel.model = 3
	equal(tunnel.forces(), Vector2.ZERO, "what the air does to the Article")
	var state: Variant = _saved(tunnel)
	await _step_back()
	tunnel.model = 0
	tunnel.restore(state)
	check(tunnel.model == 3 and tunnel.angle == 22.0, "the model was put away")
	await stand(tunnel, Vector3(-0.98, 0, 1.2))
	await use(_child(tunnel, "Reel"), "the reel of models")
	equal(tunnel.model, 0, "the next model")


func test_lab_physics_generator() -> void:
	var maker := await enter("PhysicsGenerator") as LabPhysicsGenerator
	await stand(maker, Vector3(0, 0, 1.75))
	await use(maker.get_node(^"Station") as Interactable, "the spark generator")
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return maker.motor >= 1.0, 4.0, "the belt")
	Input.action_release(&"forward")
	maker.gap = 2.0
	await wait_until(func() -> bool: return maker.sparks >= 3, 8.0, "small sparks")
	maker.gap = 11.0
	var before := maker.sparks
	await get_tree().create_timer(1.2).timeout
	equal(maker.sparks, before, "sparks across a wide gap, at once")
	await wait_until(func() -> bool: return maker.sparks > before, 12.0, "a large spark")
	var state: Variant = _saved(maker)
	await _step_back()
	maker.motor = 0.0
	await wait_until(func() -> bool: return not maker.is_processing(), 30.0, "the dome to go quiet")
	maker.restore(state)
	equal(maker.gap, 11.0, "the gap remembered")


func test_lab_physics_desk_chart_and_racks() -> void:
	var desk := await enter("PhysicsDesk")
	await stand(desk, Vector3(-0.55, 0, 0.85))
	await use(_child(desk, "Lamp"), "the desk lamp")
	check(not desk.get(&"lit"), "the lamp is still on")
	await stand(desk, Vector3(0.6, 0, 1.0))
	await use(_child(desk, "Drawer1"), "a drawer")
	check((desk.get(&"open") as Array)[0], "the drawer is shut")
	await use(_child(desk, "Dictation"), "the dictating machine")
	equal(desk.get(&"heard"), 1, "belts heard")
	var state: Variant = _saved(desk)
	desk.call(&"restore", {})
	desk.call(&"restore", state)
	check((desk.get(&"open") as Array)[0] and not desk.get(&"lit"), "the desk was tidied")
	var chart := await enter("PhysicsElements")
	await stand(chart, Vector3(1.05, -1.92, 1.2))
	await use(_child(chart, "Square"), "the extra square")
	check(chart.get(&"_lifted"), "the square did not lift")
	lab().tell(&"sample", {"power": 1.0})
	equal((chart.get(&"_weight") as Label3D).text, "0.0", "the element's weight with the field on")
	var rack := await enter("PhysicsRack")
	await stand(rack, Vector3(0.3, 0, 1.1))
	await use(_child(rack, "Switch2"), "a switch on the rack")
	check(not (rack.get(&"on") as Array)[1], "the switch did nothing")
	rack.call(&"restore", _saved(rack))
	check(not (rack.get(&"on") as Array)[1], "the rack forgot")


func test_lab_physics_blackboard() -> void:
	var board := await enter("PhysicsBoard") as SchoolBoard
	await stand(board, Vector3(0, 0, 1.4))
	equal(board.capture(), "", "a board nobody touched")
	await use(board.get_node(^"Station") as Interactable, "the blackboard")
	var before := board.drawn()
	check(before > 3000, "Dr. Vail's sums are missing: %d" % before)
	board.stroke(Vector2(300, 200), Vector2(420, 200))
	check(board.drawn() > before + 100, "the chalk leaves no mark")
	await _step_back()
	var state: Variant = _saved(board)
	board.wipe()
	equal(board.drawn(), 0, "a clean board")
	board.restore(state)
	check(board.drawn() > before, "the board was lost")


func test_lab_physics_geiger_counter() -> void:
	var place := await enter("PhysicsGeiger")
	var cell := game.floors.floor_root.get_node(^"Generated/Props/PhysicsCradle") as LabPhysicsCell
	await stand(place, Vector3(0, -0.92, 1.1))
	await use(_named(place, "Take"), "the Geiger counter")
	var held := Hands.carried(place) as LabPhysicsGeiger
	check(held != null and held.is_on, "no counter in hand")
	if held == null:
		return
	await stand(cell, Vector3(0, 0, 3.05))
	await physics_frames(3)
	var near := held.rate
	check(near > LabPhysicsGeiger.BACKGROUND * 1.2, "it does not hear the sample")
	cell.set_to(60.0)
	await wait_until(func() -> bool: return cell.power >= 60.0, 6.0, "the field")
	await physics_frames(3)
	check(held.rate < 0.1, "it should go quiet: %.2f" % held.rate)
	cell.home()
	await stand(place, Vector3(0, -0.92, 1.1))
	await use(_named(place, "Put"), "the counter's place")
	check(Hands.carried(place) == null, "the counter is still in hand")
