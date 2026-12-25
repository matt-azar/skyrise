extends FinaleSuite
## The seventh circle, as a player does it: down the rocks, over the ford, through the wood and along the dike,
## and off the edge.

const DOWN := [[-0.4, 57], [-2.1, 55], [-3.9, 51], [-3.0, 47], [-1.6, 45], [1.6, 41], [3.9, 37], [3.8, 33], [2.0, 29], [1, 27], [1, 20], [1, 14]]
const ON := [[1, 11], [0.3, 8], [-1.4, 5], [-2.5, 2], [-2.3, -1], [-0.8, -4], [0.7, -7], [1, -10], [1.0, -14], [0.6, -19], [0.5, -24], [0.3, -34], [0.5, -39], [0.9, -44], [1.3, -49], [1.2, -58], [1.0, -65.8]]


## Walks along places given as x and z, turning toward each one.
func _follow(way: Array, seconds: float, what: String) -> void:
	var player := game.player
	Input.action_press(&"forward")
	for spot: Array in way:
		var to := act().to_global(Vector3(spot[0], 0, spot[1]))
		var arrived := await wait_until(func() -> bool:
			var left := Vector2(to.x - player.global_position.x, to.z - player.global_position.z)
			player.yaw = atan2(-left.x, -left.y)
			return left.length() < 0.4, seconds, "%s, to %s" % [what, spot])
		if not arrived:
			check(false, "stuck at %s" % act().player_at())
			break
	Input.action_release(&"forward")
	await physics_frames(3)


func _ledge() -> B16Ledge:
	return act() as B16Ledge


func _stand(at: Vector3, yaw := 0.0) -> void:
	game.player.place(act().to_global(at), yaw, 0.0)
	await physics_frames(5)


## Waits out the flight. Gives how long it took.
func _ride(what: String) -> float:
	var ledge := _ledge()
	var began := Engine.get_physics_frames()
	var farthest := 0.0
	await wait_until(func() -> bool:
		farthest = maxf(farthest, B16Plan.out(ledge.player_at()))
		return ledge.state != B16Ledge.FALLING and ledge.state != B16Ledge.FLYING, 70.0, what)
	check(farthest < 43.5, "he flew into the cliff, %.1f m from the middle" % farthest)
	await wait_until(func() -> bool: return ledge.state != B16Ledge.LANDING, 6.0, "being set down")
	await physics_frames(5)
	return float(Engine.get_physics_frames() - began) / Engine.physics_ticks_per_second


func test_inferno_violence_surrender() -> void:
	await start_finale(-16)
	var ledge := _ledge()
	check(ledge != null, "no ledge")
	var in_ := gate_to(-15)
	game.player.place(in_.to_global(Vector3(0, 0.05, 1.3)), in_.global_rotation.y + PI, 0.0)
	await physics_frames(20)
	check(game.player.is_on_floor(), "the player isn't standing on the rocks")
	check(not gate_to(-17).is_open(), "the way on is open before the fall")
	await _follow(DOWN, 12.0, "down to the ford")
	await _follow(ON, 14.0, "to the edge")
	equal(ledge.state, B16Ledge.WAITING, "before the edge")
	# One step more.
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return ledge.state == B16Ledge.FALLING, 6.0, "falling")
	Input.action_release(&"forward")
	check(ledge.geryon.visible, "nothing comes up from below")
	var took := await _ride("the way down")
	check(took > 32.0 and took < 56.0, "the way down took %.0f seconds" % took)
	check(Finale.act_is_done(-16) and gate_to(-17).is_open(), "the flight didn't open the way on")
	check(ledge.player_at().distance_to(B16Ledge.STAND_LOW) < 1.0 and game.player.is_on_floor() and not game.player.frozen, "the player isn't standing on the shelf: %s" % ledge.player_at())
	await wait_until(func() -> bool: return ledge.state == B16Ledge.RESTING, 60.0, "him to come back")
	check((ledge.get(&"_climb") as Interactable).enabled, "nobody can climb on his back")
	await walk_through(gate_to(-17))
	# And up again, first to him and at last to the gate where everybody comes in.
	await walk_through(gate_to(-16))
	ledge = _ledge()
	await physics_frames(10)
	equal(ledge.state, B16Ledge.RESTING, "after coming back")
	check(not ledge.geryon.position_top, "he lies above while the player is below")
	await _stand(Vector3(-6.3, -127.9, -75.6))
	await use(ledge.get(&"_climb") as Interactable, "his back")
	await wait_until(func() -> bool: return ledge.state == B16Ledge.FLYING, 6.0, "setting off")
	await _ride("the way up")
	check(ledge.player_at().distance_to(B16Ledge.STAND_TOP) < 1.0 and game.player.is_on_floor() and not game.player.frozen, "the player isn't standing on the ledge: %s" % ledge.player_at())
	var back := ON.duplicate()
	back.reverse()
	await _follow(back.slice(1), 14.0, "back along the dike")
	back = DOWN.duplicate()
	back.reverse()
	await _follow(back, 12.0, "back up the rocks")
	await end_finale()


func test_inferno_violence_waiting_on_the_last_stone() -> void:
	await start_finale(-16)
	var ledge := _ledge()
	await _stand(Vector3(0.95, -0.25, -67.0))
	check(game.player.is_on_floor(), "nothing to stand on at the end")
	await wait_until(func() -> bool: return ledge.state == B16Ledge.FALLING, 18.0, "the stone to go")
	await _ride("the way down from the stone")
	check(Finale.act_is_done(-16), "falling with the stone didn't count")
	await end_finale()


func test_inferno_violence_falling_elsewhere() -> void:
	await start_finale(-16)
	var ledge := _ledge()
	for at: Vector3 in [Vector3(-26, -0.8, -72.5), Vector3(20, -0.8, -68.5)] as Array[Vector3]:
		ledge.state = B16Ledge.WAITING
		await _stand(at)
		await wait_until(func() -> bool: return ledge.state == B16Ledge.FALLING, 6.0, "falling from %s" % at)
		await _ride("the way down from %s" % at)
		check(game.player.is_on_floor() and ledge.player_at().distance_to(B16Ledge.STAND_LOW) < 1.0, "not on the shelf after falling from %s" % at)
		await wait_until(func() -> bool: return ledge.state == B16Ledge.RESTING, 60.0, "him to rest")
	# Off the shelf, and out of the land.
	await _stand(Vector3(-6, -128.5, -92))
	await wait_until(func() -> bool: return game.player.is_on_floor() and ledge.player_at().distance_to(B16Ledge.STAND_LOW) < 1.0, 10.0, "being put back on the shelf")
	await _stand(Vector3(0, -12, 40))
	await wait_until(func() -> bool: return game.player.is_on_floor() and ledge.player_at().y > -2.0, 10.0, "being put back on the land")
	await end_finale()


func test_inferno_violence_again() -> void:
	await start_finale(-16)
	finale().finish(-16)
	await go_to(-16)
	var ledge := _ledge()
	await physics_frames(10)
	equal(ledge.state, B16Ledge.RESTING, "for somebody who comes again")
	check(ledge.geryon.position_top and ledge.geryon.visible, "he isn't beside the ledge")
	check(gate_to(-17).is_open(), "the way on shut again")
	await _stand(Vector3(1.0, -0.25, -65.7))
	await use(ledge.get(&"_climb") as Interactable, "his back")
	await wait_until(func() -> bool: return ledge.state == B16Ledge.FLYING, 6.0, "setting off")
	await _ride("the way down again")
	check(ledge.player_at().distance_to(B16Ledge.STAND_LOW) < 1.0, "the way down ended at %s" % ledge.player_at())
	# Whoever steps off is caught now too.
	await _stand(Vector3(0.95, -0.4, -70.5))
	await wait_until(func() -> bool: return ledge.state == B16Ledge.FALLING, 6.0, "falling again")
	await _ride("the second fall")
	await end_finale()


func test_inferno_violence_small_things() -> void:
	await start_finale(-16)
	var player := game.player
	var ledge := _ledge()
	# A stone that moves.
	var scree := prop("scree") as B16Scree
	var row: Array = B16Plan.data().loose[2]
	await _stand(Vector3(float(row[0]) + 0.2, float(row[1]) + 0.3, float(row[2]) + 0.1))
	await physics_frames(30)
	check((((scree.get(&"_slabs") as Array)[2] as Object).get(&"tipped") as Vector2).length() > 0.02, "the stone doesn't move")
	# The twig.
	var thorn := prop("thorn") as B16Thorn
	await _stand(Vector3(-1.3, 0.6, -1.0))
	await use(thorn.get(&"_break") as Interactable, "the twig")
	check(thorn.is_broken, "the twig didn't break")
	thorn.restore(thorn.capture())
	check(not (thorn.get(&"_twig") as Node3D).visible, "the twig grew again")
	# He who walks beside the dike.
	var scene := prop("scene") as B16Scene
	var beside := scene.get(&"_brunetto") as Node3D
	var before := beside.position.z
	await _stand(Vector3(0.6, -0.2, -44), PI / -2.0)
	await wait_until(func() -> bool: return beside.position.z < before - 8.0, 4.0, "company on the way")
	# The cord.
	await _stand(Vector3(1.1, -0.2, -61.4))
	await use(ledge.get(&"_throw") as Interactable, "the cord")
	await wait_until(func() -> bool: return ledge.geryon.visible, 12.0, "an answer from below")
	equal(ledge.state, B16Ledge.WAITING, "after the cord")
	# The stones.
	for i: int in range(12, 18):
		var stone := prop("canto_%d" % i) as FinaleCanto
		player.place(stone.to_global(Vector3(0, 0.35, 1.25)), stone.global_rotation.y, 0.0)
		await physics_frames(20)
		await look_at_point((stone.find_child("Read", true, false) as Node3D).global_position)
		equal(player.target, stone.find_child("Read", true, false), "canto %d can't be read" % i)
	await end_finale()


## From wherever somebody may wander there is a way back, on foot.
func test_inferno_violence_ways_back() -> void:
	await start_finale(-16)
	for row: Array in [["from the sand to the west", Vector3(-9, -1.0, -36), [[-4, -36], [0.2, -36]]], ["from the sand by the edge", Vector3(-8, -1.0, -53), [[-3, -53], [1.3, -53]]],
			["from the sand to the east", Vector3(16, -1.0, -28), [[17, -8], [15, 1], [9.5, 6.4], [9, 14], [5, 16], [1, 15], [1, 11]]],
			["out of the brook", Vector3(3.2, -0.9, -30), [[4.0, -20], [4.6, -12], [4.2, 0], [4.1, 9], [4.1, 14], [1, 15], [1, 11]]],
			["out of the river", Vector3(-14, -1.0, 18), [[-10, 17], [-6, 19.5], [1, 19], [1, 11]]], ["to the rocks out of the river", Vector3(12, -1.0, 19), [[6, 21], [1, 23], [1, 27], [2, 29]]]]:
		await _stand(row[1] as Vector3)
		await physics_frames(40)
		await _follow(row[2] as Array, 14.0, row[0] as String)
	equal(_ledge().state, B16Ledge.WAITING, "after wandering")
	await end_finale()
