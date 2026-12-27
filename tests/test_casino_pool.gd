extends CasinoSuite
## The Oasis Deck, its pool and the Porthole bar.

const BAR := 252.0 ## Height of level 63


func _put(x: float, y: float, z: float, yaw: float, pitch := 0.0) -> void:
	game.player.place(Vector3(x, BAR + y, z), yaw, pitch)


func _handle(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Area3D", true, false):
		if node is Interactable and (node as Interactable).prompt.begins_with(prompt):
			return node as Interactable
	check(false, "%s has no '%s'" % [prop.name, prompt])
	return null


func _station(prop: Node) -> PropStation:
	return prop.get_node(^"Station") as PropStation


func _hold(action: StringName, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## Finds a place on the deck or in the bar from which a handle can be pointed at, and uses it.
func _reach(prop: Node3D, prompt: String) -> void:
	var thing := _handle(prop, prompt)
	if thing == null:
		return
	var level_y := BAR + (4.03 if prop.global_position.y > BAR + 3.5 else 0.03)
	for i: int in 12:
		for away: float in [1.3, 1.0, 1.7]:
			var at := thing.global_position + Vector3.BACK.rotated(Vector3.UP, prop.global_rotation.y + TAU * i / 12.0) * away
			game.player.place(Vector3(at.x, level_y, at.z), 0.0)
			await physics_frames(2)
			if absf(game.player.global_position.y - level_y) > 0.1:
				continue
			await look_at_point(thing.global_position)
			if game.player.target == thing:
				await press(&"interact")
				return
	check(false, "nowhere to stand to reach '%s' of %s" % [prompt, prop.name])


func _copy(state: Variant) -> Dictionary:
	return JSON.parse_string(JSON.stringify(state))


func test_casino_pool_chip_is_fetched_by_diving() -> void:
	var chip := await enter("PoolChip") as CasinoPoolChip
	var pool := await enter("PoolBasin") as CasinoPoolBasin
	if chip == null or pool == null:
		return
	equal(roundi(pool.global_position.y), int(BAR), "height of the pool's ground")
	_put(14.6, 2.9, 6.2, PI)
	await wait_until(func() -> bool: return game.player.swimming, 3.0, "swimming")
	await wait_until(func() -> bool: return not game.player.is_under_water(), 6.0, "floating up")
	var before := Casino.chips(chip)
	# Down to the chip, looking at it.
	Input.action_press(&"forward")
	await wait_until(func() -> bool:
		game.player.camera.look_at(chip.global_position)
		var way := (chip.global_position - game.player.camera.global_position).normalized()
		game.player.pitch = asin(way.y)
		game.player.yaw = atan2(-way.x, -way.z)
		return game.player.target != null and game.player.target.prompt.contains("chip"), 8.0, "reaching the chip")
	Input.action_release(&"forward")
	check(game.player.is_under_water(), "the chip should take a dive")
	await press(&"interact")
	check(Hands.has(chip, "casino_pool_chip"), "the chip isn't in hand")
	check(not Casino.has_star(chip, "pool"), "the star came on under water")
	game.player.pitch = 0.0
	await wait_until(func() -> bool: return Casino.has_star(chip, "pool"), 8.0, "the star, at the surface")
	equal(Casino.chips(chip), before + CasinoPoolChip.PAYS, "pay for the chip")
	check(not Hands.has(chip, "casino_pool_chip"), "the chip should be handed in")
	# It comes back unseen.
	_put(-4.0, 4.05, 9.0, PI / 2.0)
	chip._gone_for = CasinoPoolChip.AWAY
	await wait_until(func() -> bool: return chip._chip.visible, 4.0, "the chip coming back")
	chip.restore(_copy(chip.capture()))
	equal(chip._fetched, 1, "chips fetched after loading")


func test_casino_pool_ways_in_and_out() -> void:
	var pool := await enter("PoolBasin") as CasinoPoolBasin
	var ladder := await enter("PoolLadder")
	if pool == null or ladder == null:
		return
	# Down the steps on foot, and back up.
	_put(13.7, 4.03, -0.6, PI)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.global_position.y < BAR + 2.9, 8.0, "walking down the steps")
	check(pool.water.swimmer != null, "not in the water")
	game.player.yaw = 0.0
	await wait_until(func() -> bool: return game.player.global_position.y > BAR + 3.95, 10.0, "walking out")
	Input.action_release(&"forward")
	await physics_frames(5)
	check(pool.is_wet(), "should drip")
	pool.dry()
	check(not pool.is_wet(), "a towel should dry")
	_handle(ladder, "Use the ladder").use(game.player)
	await physics_frames(20)
	check(pool.water.swimmer != null, "the ladder should lead in")
	_handle(ladder, "Use the ladder").use(game.player)
	await physics_frames(10)
	check(game.player.global_position.y > BAR + 3.9 and game.player.is_on_floor(), "and out, not at %s" % game.player.global_position)
	# The bottom and walls hold.
	_put(14.8, 1.9, 5.0, 0.0)
	Input.action_press(&"crouch")
	await physics_frames(120)
	Input.action_release(&"crouch")
	check(game.player.global_position.y > BAR + 1.2, "through the bottom, at %s" % game.player.global_position)
	_put(-2.0, 4.05, 9.0, 0.0)
	await physics_frames(5)
	check(pool.water.swimmer == null, "out of the pool")


func test_casino_pool_springboard() -> void:
	var board := await enter("PoolSpringboard")
	var pool := await enter("PoolBasin") as CasinoPoolBasin
	if board == null or pool == null:
		return
	_put(13.6, 4.03, 12.1, 0.0)
	await physics_frames(3)
	await use(_station(board), "the springboard")
	await press(&"fire")
	var highest := 0.0
	for i: int in 300:
		await get_tree().physics_frame
		highest = maxf(highest, board._height)
		if board._contact >= 0.0 and board._pressed > 0.4:
			await press(&"fire")
	check(highest > 0.4, "bouncing in time should go higher, reached %.2f" % highest)
	await press(&"forward")
	await wait_until(func() -> bool: return game.player.station == null, 8.0, "the dive")
	await physics_frames(5)
	check(pool.water.swimmer != null and game.player.swimming, "should swim on from the dive, at %s" % game.player.global_position)
	_put(-2.0, 4.05, 9.0, 0.0)
	await physics_frames(3)


func test_casino_pool_mermaid_show() -> void:
	var console := await enter("PoolConsole") as CasinoPoolConsole
	var mermaid := await enter("PoolMermaid") as CasinoPoolMermaid
	if console == null or mermaid == null:
		return
	_put(13.6, 0.03, 11.2, 0.0)
	await physics_frames(3)
	await use(_station(console), "the panel")
	var home := mermaid.hips()
	console.pull(0)
	await wait_until(func() -> bool: return mermaid.hips().distance_to(home) > 0.8, 4.0, "the mermaid to swim")
	await press(&"fire")
	check(console.playing, "Space should start the show")
	var before := Casino.chips(console)
	for i: int in CasinoPoolConsole.CUES:
		await wait_until(func() -> bool: return console.cue >= 0, 6.0, "cue %d" % i)
		if i == 3:
			console.pull((console.cue + 1) % 5) # One mistake
		else:
			console.pull(console.cue)
	await wait_until(func() -> bool: return not console.playing, 12.0, "the last chord")
	equal(console.hits, 9, "cues caught")
	equal(Casino.chips(console), before + 18, "tips")
	var kept := _copy(console.capture())
	console.restore({"best": 0, "shows": 0})
	console.restore(kept)
	equal(console.best, 9, "best show after loading")
	_station(console).leave()
	check(mermaid._resting, "she should go back to her clam")


func test_casino_pool_red_dog() -> void:
	var raft := await enter("PoolRaft") as CasinoPoolRaft
	if raft == null:
		return
	equal(CasinoPoolRaft.gap(0, 12), 0, "ace is high, next to the king")
	equal(CasinoPoolRaft.gap(4, 17), -1, "a pair")
	equal(CasinoPoolRaft.odds(1), 5, "odds on a gap of one")
	equal(CasinoPoolRaft.odds(7), 1, "odds on a wide gap")
	_put(16.4, 2.9, 6.6, 0.0)
	await wait_until(func() -> bool: return game.player.swimming, 3.0, "swimming")
	await physics_frames(60)
	await use(_station(raft), "the raft")
	check(game.player.station != null, "should sit in from the water")
	# A five and a nine, then a seven: three between, 2 to 1.
	var low: Array[int] = [40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 6, 8, 4]
	raft.deck = low
	var before := Casino.chips(raft)
	await press(&"right")
	equal(raft.bet, 10, "the bet")
	await press(&"fire")
	await wait_until(func() -> bool: return raft.phase == CasinoPoolRaft.Phase.PLAY, 6.0, "the deal")
	raft.raise()
	await wait_until(func() -> bool: return raft.phase == CasinoPoolRaft.Phase.BET, 6.0, "the third card")
	equal(Casino.chips(raft), before + 40, "20 at 2 to 1")
	# Leaving in the middle of a hand costs nothing.
	var next: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 8, 4]
	raft.deck = next
	raft.deal()
	await wait_until(func() -> bool: return raft.phase == CasinoPoolRaft.Phase.PLAY, 6.0, "another deal")
	_station(raft).leave()
	equal(Casino.chips(raft), before + 40, "chips after swimming off")
	_put(-2.0, 4.05, 9.0, 0.0)
	await physics_frames(3)


func test_casino_pool_drinks() -> void:
	var bar := await enter("PoolMixer") as CasinoPoolMixer
	if bar == null:
		return
	_put(14.6, 0.03, -3.2, PI)
	await physics_frames(3)
	bar.pour(0)
	check(bar.parts.is_empty(), "poured without a mug")
	for id: String in CasinoPoolMixer.RECIPES:
		bar.choose(CasinoPoolMixer.RECIPES[id].mug)
		for wanted: String in CasinoPoolMixer.RECIPES[id].parts:
			for i: int in CasinoPoolMixer.BOTTLES.size():
				if CasinoPoolMixer.BOTTLES[i][0] == wanted:
					bar.pour(i)
			await wait_until(func() -> bool: return not bar._pouring, 4.0, "a pour")
		bar.blend()
		await wait_until(func() -> bool: return bar.blended, 4.0, "the blender")
		bar._take.use(game.player)
		equal(String(Hands.carried(bar).id), "casino_pool_drink:" + id, "the drink")
	Hands.carried(bar).on_use.call(game.player)
	equal(bar.made.size(), 4, "recipes made")
	bar.restore({"made": []})
	bar.restore(_copy({"made": ["The Usual"]}))
	equal(bar.made.size(), 1, "recipes after loading")
	await use(_handle(bar, "Take a grinning"), "a mug")
	equal(bar.mug, "idol", "the mug in reach of the hand")
	Hands.of(game.player).discard()


func test_casino_pool_telescope() -> void:
	var scope := await enter("PoolTelescope") as CasinoPoolTelescope
	if scope == null:
		return
	_put(3.1, 4.03, 7.1, deg_to_rad(209))
	await physics_frames(3)
	await use(_station(scope), "the telescope")
	Input.action_press(&"right")
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return scope.aim.y > -1.2, 4.0, "turning up")
	Input.action_release(&"forward")
	await wait_until(func() -> bool: return scope.aim.x > -1.2, 4.0, "turning right")
	Input.action_release(&"right")
	await wait_until(func() -> bool: return scope.found.has("comet"), 4.0, "the comet")
	scope.aim = CasinoPoolTelescope.THINGS["rings"][0]
	await wait_until(func() -> bool: return scope.found.has("rings"), 4.0, "Saturn")
	var kept := _copy(scope.capture())
	scope.restore({})
	scope.restore(kept)
	equal(scope.found.size(), 2, "sights after loading")
	_station(scope).leave()


func test_casino_pool_shuffleboard() -> void:
	var court := await enter("PoolShuffle") as CasinoPoolShuffle
	if court == null:
		return
	_put(4.4, 4.03, 12.6, PI / 2.0)
	await physics_frames(3)
	await use(_station(court), "the court")
	_hold(&"fire", true) # Held, then let go near the right strength.
	await wait_until(func() -> bool: return court._charging and court.power > 0.35, 4.0, "the push to build")
	_hold(&"fire", false)
	await wait_until(func() -> bool: return court.frame == 1, 2.0, "the first disc")
	while not court._over:
		await wait_until(func() -> bool: return court._my_turn() or court._over, 20.0, "the house to play")
		if not court._over:
			court.push(0.0, CasinoPoolShuffle._strength_for(-1.95))
	equal(court.frame, 8, "discs played")
	check(_station(court).hint.contains("Again"), "no word on playing again")
	check(is_equal_approx(CasinoPoolShuffle._reach_of(CasinoPoolShuffle._strength_for(-2.5)), -2.5), "the strip doesn't end where the disc does")
	court._home() # Leaving while the house plays must not leave the aim lying there.
	court.push(0.0, CasinoPoolShuffle._strength_for(-2.5))
	await wait_until(func() -> bool: return court._house_waits >= 0.0, 20.0, "the house's turn")
	check(_station(court).hint.contains("You 8, the house 0"), "the score isn't shown: " + _station(court).hint)
	await press(&"leave")
	await wait_until(func() -> bool: return court._my_turn() and court.frame == 2, 20.0, "the house to have played")
	check(not court._aim.visible, "the aim shows with nobody playing")
	await use(_station(court), "the court again")
	equal(CasinoPoolShuffle.worth(Vector2(-2.5, 0)), 8, "the middle of the 8")
	equal(CasinoPoolShuffle.worth(Vector2(-3.7, 0.1)), -10, "ten off")
	equal(CasinoPoolShuffle.worth(Vector2(-1.9, 0.5)), 0, "beside the triangle")
	_station(court).leave()


func test_casino_pool_small_things() -> void:
	var fire := await enter("PoolFire")
	var box := await enter("PoolMusicBox") as CasinoPoolMusicBox
	var towels := await enter("PoolTowels")
	var ice := await enter("PoolIce")
	var umbrella := await enter("PoolUmbrella1")
	var cabana := await enter("PoolCabana1")
	var radio := await enter("PoolRadio")
	if fire == null or box == null or towels == null or ice == null or umbrella == null or cabana == null or radio == null:
		return
	_put(-3.2, 4.03, 6.6, PI / 4.0)
	await physics_frames(3)
	await _reach(fire, "Take a marsh")
	await _reach(fire, "Use the fire")
	equal(Hands.carried(fire).title, "Golden marshmallow", "toasted once")
	Hands.carried(fire).on_use.call(game.player)
	check(Hands.carried(fire) == null, "eaten")
	await _reach(fire, "Use the fire")
	check(not fire.lit, "the fire should go out")
	fire.restore(_copy({"lit": true}))
	check(fire.lit, "the fire after loading")
	await _reach(box, "Play " + String(CasinoPoolMusicBox.TUNES[1][0]))
	check(box._speakers[1].playing, "no music")
	await wait_until(func() -> bool: return box._records[1].position.is_equal_approx(CasinoPoolMusicBox.UP), 3.0, "the record to come up")
	check(box._lamps[1].visible and not box._lamps[0].visible, "the wrong lamp is lit")
	var turned := box._records[1].rotation.z
	await get_tree().create_timer(0.2).timeout
	check(box._records[1].rotation.z != turned, "the record stands still")
	var kept := _copy(box.capture())
	box.play(-1)
	box.restore(kept)
	equal(box.tune, 1, "the record after loading")
	box.play(2)
	await wait_until(func() -> bool: return box._records[2].visible and not box._records[1].visible, 3.0, "the next record")
	await _reach(box, "Stop the music")
	equal(box.tune, -1, "stopped")
	await wait_until(func() -> bool: return not box._records[2].visible, 3.0, "the record to go down")
	check(not box._speakers[2].playing and not box.is_processing(), "it goes on after it stopped")
	await _reach(towels, "Take a towel")
	Hands.carried(towels).on_use.call(game.player)
	_put(6.6, 4.03, 3.0, 0.0)
	await physics_frames(3)
	await use(_handle(ice, "Make a lime"), "the lime syrup")
	await wait_until(func() -> bool: return Hands.has(ice, "casino_pool_cone"), 4.0, "a snow cone")
	Hands.of(game.player).discard()
	await _reach(umbrella, "Turn the crank")
	check(not umbrella.open, "the umbrella should close")
	umbrella.restore({"open": true})
	await _reach(cabana, "Draw")
	check(cabana.drawn, "the curtains should close")
	cabana.restore({"drawn": false})
	await _reach(radio, "Turn")
	equal(radio.at, 0, "the first station")


func test_casino_pool_prints_dry() -> void:
	var prints := await enter("PoolPrints") as CasinoPoolPrints
	if prints == null:
		return
	prints.restore({"age": 0.0})
	check(prints._marks.visible, "the prints should be wet")
	prints.pass_time(CasinoPoolPrints.DRY)
	check(not prints._marks.visible, "the prints should dry")
	_put(18.4, 4.03, 5.4, PI, -0.4) # Looking at the place
	await physics_frames(5)
	prints.restore(_copy({"age": CasinoPoolPrints.AGAIN}))
	check(prints.is_seen(), "the place lies in plain view")
	prints.pass_time(2.0)
	check(not prints._marks.visible, "new prints came while somebody looked")
	_put(-7.0, 4.03, 12.0, PI / 2.0)
	await physics_frames(5)
	prints.restore(_copy({"age": CasinoPoolPrints.AGAIN}))
	prints.pass_time(2.0)
	check(prints._marks.visible, "new prints should come when nobody looks")
	prints.pass_time(10.0)
	var kept := _copy(prints.capture())
	prints.restore({"age": 0.0})
	prints.restore(kept)
	equal(prints.age, 10.0, "age of the prints after loading")
