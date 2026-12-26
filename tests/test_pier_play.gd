extends PierSuite
## The flea circus, the electric eel and the target kite.


## Stands in front, starts it with a look and a key, and returns its station.
func start(prop: Node3D, from: Vector3) -> PropStation:
	await stand(prop, from)
	var station := prop.get_node(^"Station") as PropStation
	await use(station, station.prompt)
	check(station.in_use(), "%s did not start" % prop.name)
	return station


func saved(prop: Node) -> Variant:
	return JSON.parse_string(JSON.stringify({"s": prop.call("capture")}))["s"]


func test_pier_fleas_do_three_acts() -> void:
	var circus := await enter("PlayFleas") as PierPlayFleas
	var station := await start(circus, Vector3(0, 0, 0.75))
	# A word given at the wrong time: he falls in the net and comes back.
	await wait_until(func() -> bool: return absf(circus.bar_at(1).x - circus.bar_at(0).x) > 0.15, 8.0, "bars far apart")
	await press(&"fire")
	await wait_until(func() -> bool: return circus.falls == 1 and circus.doing == PierPlayFleas.Doing.SWING, 5.0, "a fall and a climb")
	var given := 0
	var began := circus._time
	while circus.best < 0 and circus._time < began + 60.0:
		await get_tree().process_frame
		if is_right(circus):
			given += 1
			circus.call_jump()
	equal(circus.best, 1, "falls in the best show")
	equal(pier().tickets(), 9, "tickets for one fall")
	equal(given, 4, "words given")
	check(Captions.showing(self).contains("9 tickets"), "said: " + Captions.showing(self))
	await wait_until(func() -> bool: return circus.act == 0 and circus.falls == 0, 8.0, "the next show")
	var state: Variant = saved(circus)
	circus.restore({})
	equal(circus.best, -1, "best of nothing")
	circus.restore(state)
	equal(circus.best, 1, "best after a load")
	station.leave()
	await physics_frames(3)
	check(game.player.station == null, "still at the flea circus")


## Whether the word given now would be a good one.
func is_right(circus: PierPlayFleas) -> bool:
	match circus.doing:
		PierPlayFleas.Doing.SWING:
			var goal := circus.bar_at(1) if circus._on == 0 else PierPlayFleas.PERCH
			return absf(goal.x - circus._flea.position.x) < PierPlayFleas.GAP * 0.95
		PierPlayFleas.Doing.BOARD:
			return absf(sin((circus._time + PierPlayFleas.DIVE) * PierPlayFleas.POOL_PACE)) < 0.12
		PierPlayFleas.Doing.GUN:
			return absf(rad_to_deg(circus._barrel.rotation.z) - gun_angle()) < 1.2
	return false


func gun_angle() -> float:
	var best := 0.0
	var least := INF
	for step: int in 540:
		var angle := deg_to_rad(17.0 + step * 0.1)
		var from := PierPlayFleas.GUN + Vector3(cos(angle), sin(angle), 0) * PierPlayFleas.BARREL
		var seconds := (PierPlayFleas.HOOP.x - from.x) / (PierPlayFleas.PUFF * cos(angle))
		var y := from.y + sin(angle) * PierPlayFleas.PUFF * seconds - PierPlayFleas.PULL * seconds * seconds / 2.0
		if absf(y - PierPlayFleas.HOOP.y) < least:
			least = absf(y - PierPlayFleas.HOOP.y)
			best = angle
	check(least < 0.01, "no angle reaches the hoop")
	return rad_to_deg(best)


func test_pier_eel_shocks_and_pays() -> void:
	var eel := await enter("PlayEel") as PierPlayEel
	var station := await start(eel, Vector3(0, 0, 0.9))
	follow(eel, 0.45)
	check(eel.along > 0.4 and eel.shocks == 0, "at %.2f with %d shocks" % [eel.along, eel.shocks])
	eel.move(Vector2(0.05, 0.0))
	eel.move(Vector2(-0.1, 0.05))
	equal(eel.shocks, 1, "shocks for a touch")
	await wait_until(func() -> bool: return eel._back <= 0.0, 3.0, "the ring back at a lamp")
	check(absf(eel.along - PierPlayEel.LAMPS[1]) < 0.03, "back at %.2f" % eel.along)
	follow(eel, 1.0)
	check(eel.is_done, "stopped at %.2f with %d shocks" % [eel.along, eel.shocks])
	equal(eel.best, 1, "fewest shocks")
	equal(pier().tickets(), 10, "tickets for one shock")
	var state: Variant = saved(eel)
	eel.restore({})
	equal(eel.best, -1, "best of nothing")
	eel.restore(state)
	equal(eel.best, 1, "best after a load")
	await wait_until(func() -> bool: return not eel.is_done, 6.0, "another try")
	var before := eel.at
	Input.action_press(&"forward")
	await get_tree().create_timer(0.4).timeout
	Input.action_release(&"forward")
	check(eel.at.y > before.y + 0.02, "the keys do not move the ring")
	station.leave()


## Moves the ring along the middle of the wire, as a very steady hand would.
func follow(eel: PierPlayEel, share: float) -> void:
	for i: int in 3000:
		if eel.along >= share or eel.is_done or eel._back > 0.0:
			return
		eel.move(eel._flat(eel.along + 0.004) - eel.at)


func test_pier_kite_rings_the_bells() -> void:
	var kite := await enter("PlayKite") as PierPlayKite
	var station := await start(kite, Vector3(0, 0, 0.75))
	await wait_until(func() -> bool: return kite.is_up, 8.0, "the kite in the air")
	# Nobody touches the lines: it stays up.
	await get_tree().create_timer(3.0).timeout
	check(kite.spot.y > 0.0, "the kite fell by itself")
	var next := 0
	while kite.best <= 0.0 and kite.time < 60.0:
		await get_tree().process_frame
		if kite.rung[next]:
			next = kite.rung.find(false)
		kite._mouse = clampf(angle_difference(kite.heading, kite.way_to(next)) * 1.2, -0.75, 0.75)
	check(kite.best > 0.0, "only %d bells" % kite.rung.count(true))
	print("kite: %.1f seconds" % kite.best)
	check(pier().tickets() >= 5, "%d tickets" % pier().tickets())
	await wait_until(func() -> bool: return not kite.rung.has(true), 8.0, "bells to ring again")
	var state: Variant = saved(kite)
	kite.restore({})
	equal(kite.best, 0.0, "best of nothing")
	kite.restore(state)
	check(kite.best > 0.0, "the best was forgotten")
	station.leave()
	await wait_until(func() -> bool: return kite._out <= 0.0 and not kite.is_processing(), 60.0, "the kite on its peg")
