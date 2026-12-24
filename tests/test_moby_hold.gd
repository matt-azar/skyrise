extends MobySuite
## The hold and the forecastle, played as a player would.

const HOLD := 1


## Looks at a point on something until it is the target, and uses it.
func _use_at(thing: Interactable, point: Vector3, what: String) -> void:
	await look_at_point(point)
	for i: int in 90: # The eyes take a moment to come back from a berth.
		if game.player.target == thing:
			break
		await get_tree().physics_frame
	equal(game.player.target, thing, "looking at " + what)
	await press(&"interact")


## A cask is used by its head.
func _use_cask(stack: MobyHoldLeak, i: int, what: String) -> void:
	await _use_at(stack.get_node("Cask%d/Use" % i) as Interactable, stack.to_global(stack._at[i] + Vector3(0, -0.12, 0.6)), what)


func _above(node: Node3D, x: float, y: float, z: float) -> Vector3:
	return node.to_global(Vector3(x, y, z))


func test_leak_is_found_and_mended() -> void:
	var stack := await enter("HoldLeak", HOLD) as MobyHoldLeak
	equal(stack.leak, 3, "the first leak")
	# A cask at the end is tight.
	await stand(stack, Vector3(-1.64, 0, 1.45))
	await _use_cask(stack, 1, "a tight cask")
	check(not stack.found, "a tight cask was taken for the leak")
	# The mallet and the lamp are on the post.
	await stand(stack, stack.POST + Vector3(-0.8, 0, -0.5))
	await use(stack.get_node("Mallet/Take") as Interactable, "the mallet")
	check(Hands.has(stack, "moby_mallet"), "the mallet was not taken")
	await stand(stack, Vector3(0, 0, 1.45))
	await _use_cask(stack, 3, "the leaking cask")
	check(stack.found, "the leak was not found")
	for round_now: int in 2:
		equal(stack.covers(stack.leak).size(), 2 - round_now, "casks on top")
		await stand(stack, Vector3(0, 0, 1.6))
		var over := stack.covers(stack.leak)[0]
		await _use_cask(stack, over, "the cask on top")
		equal(stack.hooked, over, "the cask on the burton")
		await wait_until(func() -> bool: return not stack.busy, 3.0, "the hook")
		await stand(stack, stack.POST + Vector3(-0.7, 0, 0.75))
		for pull: int in stack.HAULS:
			await use(stack.get_node("Fall") as Interactable, "the burton's fall")
			await wait_until(func() -> bool: return not stack.busy, 9.0, "a haul")
	equal(stack.aside.size(), 2, "casks aside")
	await stand(stack, Vector3(0, 0, 1.3))
	for blow: int in stack.STROKES:
		await _use_cask(stack, 3, "the bung")
	check(stack.done, "the bung is not home")
	check(ship().has_logged("leak"), "the leak was not logged")
	await stand(stack, stack.POST + Vector3(-0.7, 0, 0.75))
	await use(stack.get_node("Fall") as Interactable, "the fall again")
	await wait_until(func() -> bool: return stack.aside.is_empty() and not stack.busy, 20.0, "the casks to go back")
	stack.restore(stack.capture())
	check(stack.leak != 3 and not stack.done and not stack.found, "there is no new leak")


func test_coffin_becomes_a_life_buoy() -> void:
	var buoy := await enter("HoldLifebuoy", HOLD) as MobyHoldLifebuoy
	await stand(buoy, Vector3(-0.4, 0, 1.0))
	var berth := buoy.get_node("Berth") as MobyHoldBerth
	await look_at_point(_above(buoy, -0.2, 0.85, 0.1))
	equal(game.player.target, berth, "looking into the coffin")
	await press(&"interact")
	check(berth.sitter == game.player, "nobody is in the coffin")
	await wait_until(func() -> bool: return buoy._close.enabled, 3.0, "the hatch")
	game.player.pitch = 0.75
	await settle()
	equal(game.player.target, buoy._close, "looking at the hatch")
	await press(&"interact")
	check(buoy._shut, "the hatch is open")
	await physics_frames(60)
	game.player.stand()
	await wait_until(func() -> bool: return not buoy._busy, 5.0, "getting up")
	equal(buoy.stage, buoy.OPEN, "after lying in it")
	await stand(buoy, Vector3(0.1, 0, -1.3))
	await use(buoy._nail, "the lid")
	await wait_until(func() -> bool: return buoy.stage == buoy.CAULK, 6.0, "the lid to be nailed")
	await stand(buoy, Vector3(0, 0, 1.2))
	await use(buoy._station, "the seams")
	Input.action_press(&"fire")
	await physics_frames(3)
	Input.action_release(&"fire")
	await physics_frames(3)
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return buoy.stage == buoy.PITCH, 16.0, "the oakum")
	await wait_until(func() -> bool: return buoy.stage == buoy.LINES, 14.0, "the pitch")
	await wait_until(func() -> bool: return buoy.stage == buoy.READY, 16.0, "the life-lines")
	Input.action_release(&"fire")
	check(not buoy._station.in_use(), "still at work")
	await use(buoy._hang, "the snap-spring")
	await wait_until(func() -> bool: return buoy.stage == buoy.HUNG, 6.0, "the hoist")
	check(ship().has_logged("coffin"), "the life-buoy was not logged")
	var kept := buoy.capture()
	await stand(buoy, Vector3(1.2, 0, 1.2))
	await use(buoy._trip, "the lanyard")
	await wait_until(func() -> bool: return buoy.stage == buoy.READY and not buoy._busy, 4.0, "the drop")
	buoy.restore(kept)
	equal(buoy.stage, buoy.HUNG, "after a save")
	await wait_until(func() -> bool: return is_equal_approx(buoy._carrier.position.y, buoy.UP), 1.0, "it to hang")


func test_scrimshaw_is_cut_and_kept() -> void:
	var bench := await enter("HoldScrimshaw", HOLD) as MobyHoldScrimshaw
	await stand(bench, Vector3(0, 0, 0.95))
	await use(bench._station, "the tooth")
	check(bench._station.in_use(), "not at the bench")
	Input.action_press(&"fire")
	await physics_frames(3)
	Input.action_release(&"fire")
	await physics_frames(3)
	bench.at = Vector2(0.5, 0.35)
	Input.action_press(&"fire")
	Input.action_press(&"right")
	await physics_frames(60)
	Input.action_release(&"right")
	Input.action_release(&"fire")
	await physics_frames(4)
	check(bench.at.y > 0.4, "the needle did not move")
	check(bench.tooth.points > 4, "nothing was scratched")
	var points := bench.tooth.points
	bench._choose(bench.BLACK)
	for i: int in 40:
		bench.move(Vector2(-0.002 if i < 20 else 0.002, 0), true, 0.02)
	bench._choose(bench.RAG)
	for i: int in 60:
		bench.move(Vector2(-0.002 if i % 40 < 20 else 0.002, 0), true, 0.02)
	bench.move(Vector2.ZERO, false, 0.02)
	var state := bench.capture()
	var again: Dictionary = JSON.parse_string(JSON.stringify(state))
	bench.tooth.clean()
	equal(bench.tooth.points, 0, "points after scraping")
	bench.restore(again)
	equal(bench.tooth.points, points, "points after a save")
	bench.keep()
	await wait_until(func() -> bool: return bench.kept.size() == 1 and not bench._keeping, 6.0, "the shelf")
	check(ship().has_logged("scrimshaw"), "the scrimshaw was not logged")
	bench._station.leave()
	await settle()
	again = JSON.parse_string(JSON.stringify(bench.capture()))
	bench.restore(again)
	equal(bench.kept.size(), 1, "teeth on the shelf after a save")
	var take := bench._shelf[0].get_node("Take") as Interactable
	await _use_at(take, take.global_position, "the tooth on the shelf")
	check(Hands.has(bench, "moby_scrimshaw"), "the tooth was not taken down")


func test_every_chest_opens_and_can_be_read() -> void:
	await enter("HoldLeak", HOLD)
	var seen := 0
	for who: String in MobyHoldChest.crew():
		var chest := await enter("HoldChest" + who.to_pascal_case(), HOLD) as MobyHoldChest
		if chest == null:
			continue
		seen += 1
		await stand(chest, Vector3(0, 0, 0.75))
		var handle := chest._handle
		await use(handle, who + "'s chest")
		await wait_until(func() -> bool: return chest.is_open and not chest._tween.is_running(), 3.0, "the lid")
		var page := chest.find_child("Page", true, false) as Interactable
		check(page != null, who + " has nothing to read")
		if page != null:
			await look_at_point(page.global_position)
			equal(game.player.target, page, "looking at the paper in %s's chest" % who)
		chest.open(false)
	equal(seen, 26, "chests")


func test_lying_down_in_every_bunk_and_hammock() -> void:
	await enter("HoldLeak", HOLD)
	var props := game.floors.floor_root.get_node("Generated/Props")
	var beds := 0
	for node: Node in props.find_children("Berth*", "Area3D", true, false):
		var berth := node as MobyHoldBerth
		if berth == null or berth.name == "Berth": # Other areas', and the coffin and Pip's, tried elsewhere.
			continue
		var middle := berth.to_global(Vector3(0, 0.1, 0.62))
		var out := berth.global_basis.x
		if not berth.get_parent() is MobyHoldBunks:
			out = Vector3.RIGHT if berth.global_position.x > 12.0 else Vector3.FORWARD
		elif out.x > 0.0:
			out = -out
		game.player.place(Vector3(middle.x, Building.elevation(53) + 6.02, middle.z) + out * 1.25)
		await physics_frames(3)
		await _use_at(berth, middle, "%s of %s" % [berth.name, berth.get_parent().get_path()])
		check(berth.sitter == game.player, "could not lie down")
		await physics_frames(3)
		game.player.stand()
		await physics_frames(2)
		beds += 1
	equal(beds, 15, "bunks and hammocks")


func test_dice_and_concertina() -> void:
	var dice := await enter("HoldDice", HOLD) as MobyHoldDice
	await stand(dice, Vector3(0, -0.745, 0.95))
	await use(dice._station, "the dice")
	for i: int in 3:
		if dice.throws == i:
			dice.throw_dice()
			await wait_until(func() -> bool: return not dice.rolling, 6.0, "the dice")
	equal(dice.mine.size(), 1, "scores on the slate")
	dice._station.leave()
	dice.answer()
	equal(dice.theirs.size(), 1, "the other hand's scores")
	dice.restore(JSON.parse_string(JSON.stringify(dice.capture())) as Dictionary)
	equal(dice.mine.size(), 1, "scores after a save")
	for want: int in 6: # Every face shows its number.
		check((MobyHoldDice._showing(want + 1, 0.7) * MobyHoldDice._out(want + 1)).y > 0.99, "face %d is not up" % (want + 1))
	var box := await enter("HoldConcertina", HOLD) as MobyHoldConcertina
	await stand(box, Vector3(0, -0.745, 1.1))
	await _use_at(box._station, box._station.global_position, "the concertina")
	var before := box.opened
	box.note(3)
	await physics_frames(20)
	check(absf(box.opened - before) > 0.02, "the bellows did not move")
	box.tune()
	check(box._tune.playing, "no tune")
	box._station.leave()
	check(not box._tune.playing, "it plays on")


func test_pip_is_heard_once() -> void:
	var pip := await enter("HoldPip", HOLD) as MobyHoldPip
	await stand(pip, Vector3(-1.1, -0.5, 0.45))
	await look_at_point(pip.to_global(Vector3(0, 0.1, 0.6)))
	equal(game.player.target, pip.get_node("Berth"), "looking at Pip's bunk")
	await wait_until(func() -> bool: return pip.heard, 8.0, "Pip")
	pip.restore(pip.capture())
	check(pip.heard, "he will say it again")


func test_small_things_answer() -> void:
	for id: String in ["Rod", "Barge", "Pipe", "Boots", "Oilskins", "Bowl", "Ditty", "Fiddle"]:
		var thing := await enter("Hold" + id, HOLD)
		var handle: Interactable = null
		for node: Node in thing.find_children("*", "Area3D", true, false):
			handle = node as Interactable
		var at := handle.global_position
		var out := thing.global_basis.z * (0.9 if absf(at.y - Building.elevation(53) - 6.0) > 0.3 else 0.8)
		game.player.place(Vector3(at.x, Building.elevation(53) + 6.02, at.z) + out)
		await physics_frames(3)
		await use(handle, id)
		check(not Captions.showing(thing).is_empty(), id + " says nothing")


func test_white_thing_waits_until_nobody_looks() -> void:
	var bilge := await enter("HoldBilge", HOLD) as MobyHoldBilge
	bilge.change(true)
	await stand(bilge, Vector3(0, 0, -0.9))
	await look_at_point(bilge.global_position)
	for i: int in 3:
		bilge._look()
	check(bilge.white, "it went while somebody watched")
	await look_at_point(bilge.global_position + Vector3(0, 1.0, -8))
	bilge._look()
	check(not bilge.white, "it stayed")


func test_somebody_walks_overhead() -> void:
	var above := await enter("HoldOverhead", HOLD) as MobyHoldOverhead
	await stand_on(HOLD, 0.5, 6.5)
	above.walk()
	await physics_frames(10)
	equal(above.walks, 1, "walks")
