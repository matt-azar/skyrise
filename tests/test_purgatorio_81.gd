extends FinaleSuite
## The broken terrace, crossed the way a player does it.


func trust() -> P81Trust:
	return act() as P81Trust


func eyes() -> P81Eyes:
	return P81Eyes.of(game)


func shut_eyes(down: bool) -> void:
	var event := InputEventAction.new()
	event.action = P81Eyes.KEY
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await physics_frames(1)


func test_purgatorio_envy_crossing() -> void:
	await start_finale(81)
	var place := trust()
	check(place != null, "no act")
	await wait_until(func() -> bool: return game.player.is_on_floor(), 2.0, "the player to stand on the terrace")
	check(not gate_to(82).is_open(), "the way on is open too early")
	equal(Finale.marks(), 6, "marks before the act")
	# From the first gate, along the thread with the eyes shut, only ever turning toward its light.
	await shut_eyes(true)
	await wait_until(func() -> bool: return eyes().are_shut(), 2.0, "the lids")
	Input.action_press(&"forward")
	Input.action_press(&"sprint")
	var on_the_way := func() -> bool:
		var to := place.ahead(6) - game.player.global_position
		game.player.yaw = atan2(-to.x, -to.z)
		return place.player_at().z < -34.0
	await wait_until(on_the_way, 90.0, "the far side")
	check(place.player_at().z < -34.0, "the player got no further than %s, on slab %d" % [place.player_at(), place.slab_under(place.player_at())])
	Input.action_release(&"forward")
	Input.action_release(&"sprint")
	check(not place.is_carried(), "the thread led over a slab that doesn't hold")
	for id: int in place.false_slabs():
		check(not place.has_fallen(id), "a false slab fell on the way")
	check(not Finale.act_is_done(81), "the act is done with the eyes still shut")
	await shut_eyes(false)
	await wait_until(func() -> bool: return Finale.act_is_done(81), 6.0, "the eyes to open")
	await wait_until(func() -> bool: return place.sunlit > 0.99, P81Trust.DAWN_SECONDS + 4.0, "the sun")
	equal(Finale.marks(), 5, "marks after the act")
	check(gate_to(82).is_open(), "the way on is still shut")
	await walk_through(gate_to(82))
	await walk_through(gate_to(81))
	check(trust().sunlit > 0.99, "the sun has gone again for somebody who comes back")
	await end_finale()


func test_purgatorio_envy_false_slab() -> void:
	await start_finale(81)
	var place := trust()
	# The safe ones hold with open eyes too.
	for step: int in place.line.size():
		if step % 4 == 0 and place.line[step].z < 3.0 and place.line[step].z > -29.0:
			game.player.place(place.to_global(place.line[step] + Vector3.UP * 0.05))
			await physics_frames(12)
			check(place.is_safe(place.slab_under(place.player_at())), "the thread leaves the safe slabs at %s" % place.line[step])
			check(game.player.is_on_floor(), "nothing to stand on at %s" % place.line[step])
	var wrong := place.false_slabs()
	for id: int in [wrong[0], wrong[wrong.size() / 2], wrong[-1]]:
		game.player.place(place.middle_of(id) + Vector3.UP * 0.05)
		await wait_until(func() -> bool: return place.is_carried(), 6.0, "slab %d to give way" % id)
		await wait_until(func() -> bool: return not place.is_carried(), 6.0, "the hand")
		await wait_until(func() -> bool: return game.player.is_on_floor(), 2.0, "the ground")
		check(place.player_at().y > -0.3, "the hand set the player down below the terrace")
		var under := place.slab_under(place.player_at())
		check(under == -1 or place.is_safe(under), "the hand set the player down on a false slab")
		check(not game.player.frozen, "the player can't move after the fall")
	await end_finale()


func test_purgatorio_envy_brings_back_who_jumps() -> void:
	await start_finale(81)
	var place := trust()
	game.player.place(place.to_global(Vector3(13, 0.5, 22)))
	await wait_until(func() -> bool: return place.is_carried(), 6.0, "the hand")
	await wait_until(func() -> bool: return not place.is_carried() and game.player.is_on_floor(), 8.0, "the terrace")
	check(place.player_at().y > -0.6 and place.player_at().z > 5.0, "the player isn't back on the terrace")
	await end_finale()


func test_purgatorio_envy_eyes_and_hand() -> void:
	await start_finale(81)
	# A tap keeps them shut until the next.
	await shut_eyes(true)
	await shut_eyes(false)
	await wait_until(func() -> bool: return eyes().amount > 0.99, 2.0, "a tap to shut the eyes")
	await physics_frames(60)
	check(eyes().are_shut(), "the eyes don't stay shut after a tap")
	await shut_eyes(true)
	await shut_eyes(false)
	await wait_until(func() -> bool: return eyes().amount <= 0.0, 2.0, "a second tap to open them")
	var row := prop("row") as P81Row
	var hand := row.hand()
	game.player.place(hand.to_global(Vector3(0, 0, 0.75)) * Vector3(1, 0, 1) + Vector3.UP * (row.global_position.y + 0.1))
	await physics_frames(20)
	await use(hand, "the hand")
	check(row.is_hand_closed(), "the hand didn't take the player's")
	# Something flies past, and says a line of the poem.
	var voices := prop("voices") as P81Voices
	await wait_until(func() -> bool: return voices.last_words() != "", 16.0, "a voice")
	var said := "\n".join(PackedStringArray(FinalePoem.lines("purgatorio", 13)))
	check(said.contains(voices.last_words()), "the voice says something that isn't in the canto: " + voices.last_words())
	await end_finale()
