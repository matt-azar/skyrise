extends TestSuite
## The mail room, the freight halls and the lost and found.

const PROPS := ^"Generated/Props"


func _enter() -> void:
	await start_on(-3)


func _prop(id: String) -> Node3D:
	return game.floors.floor_root.get_node(PROPS).get_node(NodePath(id)) as Node3D


## Puts the player at a place given from a prop, on the ground.
func _stand(prop: Node3D, at: Vector3) -> void:
	game.player.place(prop.global_transform * at + Vector3.UP * 0.02, 0.0, 0.0)
	await settle()


func _spot_in(node: Node) -> FreightSpot:
	return node.find_children("*", "FreightSpot", true, false)[0] as FreightSpot


## The handle nearest to a place on a prop.
func _hold(prop: Node3D, at: Vector3) -> Interactable:
	var best: Interactable = null
	for node: Node in prop.find_children("*", "Interactable", true, false):
		var one := node as Interactable
		if best == null or one.global_position.distance_to(prop.global_transform * at) < best.global_position.distance_to(prop.global_transform * at):
			best = one
	return best


func _held() -> Held:
	return Hands.of(game.player).item


func _give(kind: String) -> Held:
	var item := FreightGoods.find({"kind": kind, "tint": "#6b2f2a", "tag": {"title": "Test " + kind, "number": "9", "place": "Here", "date": "Now", "note": ""}})
	Hands.of(game.player).take(item)
	return item


func _hold_down(action: StringName, until: Callable, what: String, seconds := 12.0) -> void:
	Input.action_press(action)
	await wait_until(until, seconds, what)
	Input.action_release(action)


func _tap(action: StringName) -> void:
	await press(action)
	await settle()


## Leaves the floor and comes back, as after loading a save.
func _reload() -> void:
	await ride_to(-2)
	await ride_to(-3)


func test_basement_freight_shelves() -> void:
	await _enter()
	var bay := _prop("Bay0101") as FreightShelf
	await _stand(bay, Vector3(0, 0, 0.95))
	await wait_until(bay.is_built, 8.0, "the shelf to fill")
	check(bay.things.size() > 8, "only %d things on a bay" % bay.things.size())
	var handle := bay.find_children("*", "Interactable", true, false)[0] as Interactable
	await look_at_point(bay.to_global(bay.things[4].at + Vector3.UP * 0.1))
	equal(game.player.target, handle, "looking at the shelf")
	check(handle.prompt.begins_with("Take"), "no prompt on a shelf: '%s'" % handle.prompt)
	await press(&"interact")
	var item := _held()
	check(item != null and item.id == FreightGoods.FIND and item.has_node(^"Tag"), "took nothing with a tag")
	if item == null:
		return
	var slot := int(item.data.slot)
	check(bay.things[slot].away, "the thing is still on the shelf")
	await _tap(&"use_held") # Every find does something and nothing breaks.
	await _reload()
	bay = _prop("Bay0101") as FreightShelf
	await _stand(bay, Vector3(0, 0, 0.95))
	await wait_until(bay.is_built, 8.0, "the shelf to fill again")
	check(bay.things[slot].away, "the shelf forgot what was taken")
	if _held() == null:
		Hands.of(game.player).take(FreightGoods.find(bay.describe(slot)))
	await look_at_point(bay.to_global(bay.things[slot].at))
	await press(&"interact")
	check(not bay.things[slot].away and _held() == null, "could not put it back")


## Every kind of thing can be built, held and used.
func test_basement_freight_every_find() -> void:
	await _enter()
	var bay := _prop("Bay0101") as FreightShelf
	await _stand(bay, Vector3(0, 0, 1.0))
	var finds: Dictionary = Building.read_json("res://data/basement_freight/finds.json")
	for kind: String in finds.names:
		if kind == "nothing":
			continue
		_give(kind)
		await get_tree().process_frame
		await _tap(&"use_held")
		if game.player.station != null:
			await _tap(&"leave")
		Hands.of(game.player).discard()
	check(finds.names.size() > 45, "few kinds")


func test_basement_freight_last_aisle() -> void:
	await _enter()
	var aisle := _prop("Aisle") as FreightAisle
	_give("glove")
	await _stand(aisle, Vector3(-3, 0, 0))
	await _tap(&"extra")
	check(_held() == null, "still holding the glove")
	await _stand(aisle, Vector3(5.0, 0, -3))
	await _stand(aisle, Vector3(-30, 0, 0))
	for i: int in FreightAisle.ROUNDS:
		await _stand(aisle, Vector3(-FreightAisle.TURN_BACK - 0.5, 0, 0))
		await wait_until(func() -> bool: return aisle.rounds == i + 1, 2.0, "round %d" % (i + 1))
		check(aisle.depth() < FreightAisle.TURN_BACK - 15.0, "still too deep at %s" % aisle.depth())
	check(aisle.told_depth() > 100.0, "the aisle is only %d m long" % aisle.told_depth())
	await _stand(aisle, Vector3(-60.6, 0, 0))
	equal(aisle.rounds, FreightAisle.ROUNDS, "rounds at the end")
	var found := aisle.find_children("*", "Interactable", true, false).filter(func(node: Node) -> bool: return (node as Interactable).prompt.contains("glove"))
	check(found.size() == 1, "the glove is not at the end")
	if found.size() == 1:
		await use(found[0], "the tray")
		check(_held() != null and _held().data.kind == "glove", "did not get the glove back")
	await _stand(aisle, Vector3(4.0, 0, 0))
	await settle()
	equal(aisle.rounds, 0, "rounds outside")


func test_basement_freight_claims() -> void:
	await _enter()
	var counter := _prop("Counter") as FreightCounter
	var before := Vector3(-0.2, 0, 0.95)
	# A ticket from the mail room.
	var ticket := _prop("TicketMail") as FreightClaim
	await _stand(ticket, ticket.to_local(Vector3(-29.4, -12, 4.2)))
	await use(_hold(ticket, Vector3.ZERO), "the ticket")
	check(_held() != null and _held().id == FreightClaim.ID, "no ticket")
	await _stand(counter, before)
	var bell := _hold(counter, Vector3(-0.62, 1.15, 0.22))
	await use(bell, "the bell")
	check(counter.is_busy(), "nobody came")
	await wait_until(func() -> bool: return not counter.is_busy(), 12.0, "the shutter")
	check(counter.spot().item != null and counter.spot().item.data.get("kind", "") == "music_box", "no music box")
	await use(counter.spot().hold, "the music box")
	equal(_held().data.kind, "music_box", "in hand")
	# Hand it in, and claim it again after leaving.
	await use(bell, "the bell")
	await wait_until(func() -> bool: return not counter.is_busy(), 12.0, "the second time")
	equal(counter.stored.size(), 1, "things handed in")
	await _reload()
	counter = _prop("Counter") as FreightCounter
	equal(counter.stored.size(), 1, "things handed in, later")
	await _stand(counter, before)
	counter.ring()
	await wait_until(func() -> bool: return not counter.is_busy(), 12.0, "the third time")
	check(counter.spot().item != null and counter.spot().item.data.get("kind", "") == "music_box", "did not get it back")


func test_basement_freight_forklift() -> void:
	await _enter()
	var truck := _prop("Forklift") as FreightForklift
	var pallet := _prop("PalletLoose4") as FreightPallet
	# Drive it from the bay a little way, with keys.
	await _stand(truck, Vector3(-1.3, 0, 0.8))
	await use(_hold(truck, Vector3(-0.2, 1.0, 0.75)), "the forklift")
	await wait_until(func() -> bool: return truck.is_driven(), 3.0, "the seat")
	var start := truck.global_position
	await _hold_down(&"forward", func() -> bool: return truck.global_position.distance_to(start) > 1.5, "driving")
	check(truck.speed > 0.5, "slow")
	await wait_until(func() -> bool: return truck.speed == 0.0, 4.0, "stopping")
	# In front of a pallet, forks down.
	truck.global_transform = pallet.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, 2.4))
	await settle()
	await _hold_down(&"forward", func() -> bool: return truck.to_local(pallet.global_position).z > -1.22, "sliding the forks in")
	await wait_until(func() -> bool: return truck.speed == 0.0, 4.0, "stopping")
	await _hold_down(&"interact", func() -> bool: return truck.cargo != null and truck.forks > 1.0, "lifting")
	equal(truck.cargo, pallet, "what was lifted")
	check(pallet.global_position.y > -11.2, "the pallet stayed down")
	# Leave and return in the middle.
	await _tap(&"leave")
	await wait_until(func() -> bool: return game.player.station == null, 3.0, "getting off")
	check(absf(game.player.global_position.y + 12.0) < 0.2, "got off at %s" % game.player.global_position)
	await _reload()
	truck = _prop("Forklift") as FreightForklift
	pallet = _prop("PalletLoose4") as FreightPallet
	equal(truck.cargo, pallet, "cargo after coming back")
	check(pallet.global_position.y > -11.2, "the pallet fell while nobody looked")
	# Set it down on the scale.
	var plate := _prop("PlatformScale") as FreightPlatformScale
	truck.global_transform = Transform3D(Basis(Vector3.UP, PI / 2.0), plate.global_position + Vector3(1.15, 0, 0))
	truck._pose()
	await _stand(truck, Vector3(-1.3, 0, 0.8))
	await use(_hold(truck, Vector3(-0.2, 1.0, 0.75)), "the forklift again")
	await wait_until(func() -> bool: return truck.is_driven(), 3.0, "the seat again")
	await _hold_down(&"extra", func() -> bool: return truck.cargo == null, "lowering")
	check(plate.holds(pallet.global_position), "not on the scale: %s" % pallet.global_position)
	await wait_until(func() -> bool: return plate.pounds >= pallet.pounds(), 4.0, "the scale")
	await _hold_down(&"back", func() -> bool: return truck.to_local(pallet.global_position).z < -2.0, "backing out")
	check(pallet.global_position.y < -11.8, "the pallet came along")
	await _tap(&"leave")


## A pallet can go on a high shelf, and nothing drives through a wall.
func test_basement_freight_stacking() -> void:
	await _enter()
	var truck := _prop("Forklift") as FreightForklift
	var pallet := _prop("PalletLoose4") as FreightPallet
	truck.global_transform = pallet.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, 1.12))
	truck._station.use(game.player) if truck._station.has_method(&"use") else truck._station.used.emit(game.player)
	await wait_until(func() -> bool: return truck.is_driven(), 3.0, "the seat")
	await _hold_down(&"interact", func() -> bool: return truck.forks > 2.1, "lifting")
	equal(truck.cargo, pallet, "cargo")
	# Rack C, bay 2, stands empty. It faces north, so the truck comes from there.
	var slot := Vector3(19.5 + 2.75 - 0.63, -12, -16.95)
	truck.global_transform = Transform3D(Basis(Vector3.UP, PI), slot + Vector3(0, 0, -2.6))
	truck._pose()
	await settle()
	await _hold_down(&"forward", func() -> bool: return absf(pallet.global_position.z - slot.z) < 0.12, "driving into the rack")
	await wait_until(func() -> bool: return truck.speed == 0.0, 4.0, "stopping")
	await _hold_down(&"extra", func() -> bool: return truck.cargo == null, "setting it down")
	check(absf(pallet.global_position.y - (-12 + 1.75)) < 0.08, "on the shelf at %s" % (pallet.global_position.y + 12))
	await _hold_down(&"back", func() -> bool: return truck.global_position.z < -19.6, "backing out")
	check(absf(pallet.global_position.y - (-12 + 1.75)) < 0.08, "the pallet did not stay")
	# At the west wall, full speed.
	truck.global_transform = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(16, -12, -18.8))
	await settle()
	Input.action_press(&"forward")
	await get_tree().create_timer(3.0).timeout
	Input.action_release(&"forward")
	check(truck.global_position.x > 13.5, "went into the wall at %s" % truck.global_position.x)
	await _tap(&"leave")
	await settle()
	check(game.player.global_position.x > 12.2 and game.player.is_on_floor(), "left the truck at %s" % game.player.global_position)


func test_basement_freight_order() -> void:
	await _enter()
	var board := _prop("OrderBoard") as FreightOrder
	var door := _prop("DockDoor3") as FreightDockDoor
	check(not door.is_open, "dock 3 is open")
	var orders: Array = Building.read_json("res://data/basement_freight/orders.json").orders
	for one: Dictionary in orders:
		for line: Dictionary in one.lines:
			check(int(line.pallet) == 0 or game.floors.floor_root.has_node("Generated/Props/Pallet%d" % int(line.pallet)) or int(line.pallet) == 309, "no pallet %s" % line.pallet)
	for i: int in 3:
		var line: Dictionary = orders[0].lines[i]
		for node: Node in get_tree().get_nodes_in_group(FreightPallet.GROUP):
			if (node as FreightPallet).number == int(line.pallet):
				(node as FreightPallet).global_position = Vector3(line.at[0], line.at[1] - 12.0, line.at[2])
	await wait_until(board.is_filled, 4.0, "the order")
	await wait_until(func() -> bool: return door.is_open, 6.0, "dock 3")
	await _reload()
	board = _prop("OrderBoard") as FreightOrder
	check(board.is_filled() and (_prop("DockDoor3") as FreightDockDoor).is_open, "forgot the order")
	await _stand(board, Vector3(0, -1.3, 1.3))
	await use(_hold(board, Vector3(0, 0.35, 0.04)), "the order")
	equal(board.order, 1, "the next order")
	check(not board.is_filled(), "filled already")
	board.order = 2
	board._begin()
	game.player.place(Vector3(39, -11.98, 19), 0, 0)
	await wait_until(board.is_filled, 4.0, "the visitor")


func test_basement_freight_belts() -> void:
	await _enter()
	var belts := game.get_tree().get_first_node_in_group(&"freight_belts") as FreightBelts
	var panel := _prop("BeltPanel")
	await _stand(panel, Vector3(0, -1.35, 1.0))
	if belts.running:
		belts.set_running(false)
	var handles: Array[Interactable] = panel.get("_handles")
	await use(handles[0], "the belt's button")
	check(belts.running, "the belts stand still")
	await use(handles[1], "the first lever")
	equal(belts.arms[0], true, "the first arm")
	# A parcel, put on the ring by hand from the packing side.
	Hands.of(game.player).take(FreightGoods.parcel(FreightGoods.new_parcel("Lobby\nLevel 1", Vector3(0.3, 0.2, 0.2))))
	game.player.place(Vector3(-3.6, -11.98, -14.0), PI / 2.0, 0.0)
	await settle()
	await look_at_point(Vector3(-4.7, -11.1, -14.0))
	var target := game.player.target
	check(target is FreightHandle and target.prompt.contains("belt"), "the belt says '%s'" % (target.prompt if target != null else "nothing"))
	var riding := belts.count()
	var parcel := _held()
	await press(&"interact")
	check(_held() == null and belts.count() == riding + 1, "the parcel is not on the belt: %s and %d of %d, %s" % [_held(), belts.count(), riding, target.prompt])
	Engine.time_scale = 4.0
	await wait_until(func() -> bool: return parcel.global_position.x < -18.0, 60.0, "the parcel to reach the lost and found")
	Engine.time_scale = 1.0
	# And one for no such floor ends in the basket.
	belts.set_arm(0, false)
	belts.set_arm(2, true)
	var basket := _prop("Basket") as FreightBasket
	var before := basket.count()
	belts.board(FreightGoods.parcel(FreightGoods.new_parcel("13", Vector3(0.3, 0.2, 0.2))), 0, 0.5)
	Engine.time_scale = 4.0
	await wait_until(func() -> bool: return basket.count() > before, 90.0, "the basket")
	Engine.time_scale = 1.0
	Basement.of(belts).set_power(false)
	await settle()
	riding = belts.count()
	check(riding > 0, "the belts are empty")
	await _reload()
	belts = game.get_tree().get_first_node_in_group(&"freight_belts") as FreightBelts
	check(belts.count() == riding and belts.arms[2], "the belts forgot")
	Basement.of(belts).set_power(true)


func test_basement_freight_packing() -> void:
	await _enter()
	var table := _prop("Packing") as FreightPacking
	_give("teapot")
	await _stand(table, Vector3(0, 0, 1.05))
	await use(table.spot().hold, "the table")
	check(table.spot().item != null, "nothing on the table")
	await use(table._station, "the tape")
	await wait_until(func() -> bool: return table.stage == FreightPacking.BOX, 3.0, "the first step")
	await _tap(&"fire")
	equal(table.stage, FreightPacking.TAPE, "after folding")
	await _hold_down(&"fire", func() -> bool: return table.stage == FreightPacking.STRING, "taping")
	await _tap(&"fire")
	equal(table.stage, FreightPacking.ADDRESS, "after the string")
	await _tap(&"right")
	await _tap(&"fire")
	await wait_until(func() -> bool: return game.player.station == null, 4.0, "stepping back")
	await get_tree().create_timer(1.0).timeout # The eyes go back too.
	var parcel := table.spot().item
	check(parcel != null and parcel.id == FreightGoods.PARCEL and String(parcel.data.to).contains("Level"), "no parcel")
	await use(table.spot().hold, "the parcel")
	# Weigh it.
	var scales := _prop("ParcelScale")
	await _stand(scales, Vector3(0, -0.915, 1.0))
	await use(_spot_in(scales).hold, "the scale")
	check(_spot_in(scales).item == parcel, "not on the scale")
	await use(_spot_in(scales).hold, "the scale")
	# Frank it.
	var franker := _prop("Franker")
	await _stand(franker, Vector3(0, -0.915, 0.95))
	await use(_spot_in(franker).hold, "the franking machine")
	await use(_hold(franker, Vector3(-0.41, 0.32, 0.02)), "the crank")
	await wait_until(func() -> bool: return parcel.data.has("cents") or parcel.data.has("postage") or parcel.data.has("franked"), 3.0, "the postage: %s" % parcel.data)
	await use(_spot_in(franker).hold, "the parcel")
	# Stamp it.
	var rack := _prop("Stamps")
	await _stand(rack, Vector3(0, -0.915, 0.95))
	await use(_hold(rack, Vector3(0, 0.08, 1.0)), "a stamp")
	await settle()
	equal((parcel.data.stamps as Array).size(), 1, "stamps")
	# Open it again.
	await _tap(&"use_held")
	await wait_until(func() -> bool: return _held() != null and _held().id == FreightGoods.FIND, 4.0, "the teapot")


func test_basement_freight_tubes() -> void:
	await _enter()
	var mail := _prop("MailTube") as FreightTube
	var office := _prop("OfficeTube") as FreightTube
	await _stand(mail, Vector3(0, 0, 0.95))
	var dial := _hold(mail, Vector3(-0.27, 1.34, 0.12))
	for i: int in 6:
		if mail.dial == 5:
			break
		await use(dial, "the dial")
	equal(mail.dial, 5, "the dial")
	_give("glove")
	await use(mail.spot().hold, "the carrier")
	await use(_hold(mail, Vector3(0, 0.84, 0.18)), "the lever")
	await wait_until(func() -> bool: return office.spot().item != null, 15.0, "the carrier in the office")
	equal(office.spot().item.data.kind, "glove", "what arrived")
	await wait_until(func() -> bool: return not mail._busy, 5.0, "the next carrier")
	await use(dial, "the dial")
	equal(mail.dial, 6, "the dial")
	mail.send()
	await wait_until(func() -> bool: return mail.spot().item != null, 15.0, "an answer from 6")
	equal(mail.spot().item.id, &"freight_slip", "the answer")
	await _reload()
	check((_prop("OfficeTube") as FreightTube).spot().item != null, "the glove did not stay")


func test_basement_freight_sorting() -> void:
	await _enter()
	var mail: Dictionary = Building.read_json("res://data/basement_freight/mail.json")
	for one: Dictionary in mail.tower:
		check(int(one.level) == 0 or not Building.stop_at(int(one.level)).is_empty(), "no level %s for %s" % [one.level, one.to])
	var cases := _prop("Sorting") as FreightSorting
	await _stand(cases, Vector3(0, 0, 1.3))
	await use(cases._station, "the pile of mail")
	await wait_until(func() -> bool: return not cases.letter().is_empty(), 3.0, "a letter")
	await _tap(&"left")
	var count := 0
	while not cases.letter().is_empty() and count < 40:
		cases.choose(int(cases.letter().level))
		await _tap(&"fire")
		count += 1
	equal(cases.right, count, "right ones")
	equal(cases.best, count, "the best score")
	# A letter in the wrong hole comes back with the level it was for.
	await _tap(&"fire")
	var level := int(cases.letter().level)
	cases.choose(1 if level != 1 else 2)
	await _tap(&"fire")
	while not cases.letter().is_empty():
		cases.choose(int(cases.letter().level))
		await _tap(&"fire")
	equal(cases._wrong.size(), 1, "letters sent back")
	var stamped := cases._wrong[0].find_children("*", "Label3D", true, false).map(func(label: Node) -> String: return (label as Label3D).text)
	check(stamped.has("NO SUCH FLOOR" if level == 0 else "LEVEL " + Building.label_of(level)), "stamped %s" % [stamped])
	await _tap(&"leave")
	await wait_until(func() -> bool: return game.player.station == null, 3.0, "stepping back")
	await _reload()
	equal((_prop("Sorting") as FreightSorting).best, count, "the best score later")


func test_basement_freight_mail_chute() -> void:
	await _enter()
	var chute := _prop("MailChute") as FreightMailChute
	chute.drop()
	await wait_until(func() -> bool: return chute.waiting > 0, 6.0, "a letter")
	await _stand(chute, Vector3(0, -chute.position.y, 1.0))
	await use(_hold(chute, Vector3(0, 0.72, 0.2)), "the box")
	await wait_until(func() -> bool: return _held() != null and _held().id == &"freight_slip", 3.0, "the letter in hand")
	await _tap(&"use_held")


func test_basement_freight_crates() -> void:
	await _enter()
	var bar := _prop("Crowbar")
	await _stand(bar, Vector3(0, -1.35, 1.0))
	await use(_hold(bar, Vector3.ZERO), "the crowbar")
	check(Hands.has(bar, FreightCrowbar.ID), "no crowbar")
	var crate := _prop("CrateB") as FreightCrate
	await _stand(crate, Vector3(0, 0, 1.15))
	for i: int in 3:
		await use(_hold(crate, Vector3(0, 0.3, 0)), "the crate")
		await get_tree().create_timer(1.1).timeout
	check(crate.is_open(), "still shut")
	await _reload()
	crate = _prop("CrateB") as FreightCrate
	check(crate.is_open(), "shut again")
	Hands.of(game.player).discard()
	await _stand(crate, Vector3(0, 0, 0.9))
	await use(_spot_in(crate).hold, "what was inside")
	check(_held() != null and _held().data.get("kind", "") == "brick", "no brick")


func test_basement_freight_hoist() -> void:
	await _enter()
	var hoist := _prop("Hoist") as FreightHoist
	await _stand(hoist, Vector3(0, 0, 0))
	check(hoist.has_rider(game.player), "not in the cage")
	await use(_hold(hoist, Vector3(-1.02, 1.42, 0.55)), "the up button")
	await wait_until(func() -> bool: return hoist.is_up and not hoist.moving, 15.0, "the ride up")
	check(absf(game.player.global_position.y - (-12 + 3.8)) < 0.12, "at height %s" % (game.player.global_position.y + 12))
	# Off at the mezzanine.
	game.player.yaw = -PI / 2.0
	await _hold_down(&"forward", func() -> bool: return game.player.global_position.x > 45.0, "walking off", 6.0)
	check(game.player.global_position.y > -8.4, "fell")
	# With the power off it sinks.
	await _stand(hoist, Vector3(0, 3.8, 0))
	hoist.go(false)
	await get_tree().create_timer(1.0).timeout
	Basement.of(hoist).set_power(false)
	await wait_until(func() -> bool: return not hoist.moving, 20.0, "sinking")
	check(game.player.global_position.y < -11.8, "left hanging at %s" % (game.player.global_position.y + 12))
	Basement.of(hoist).set_power(true)


func test_basement_freight_mezzanine_stairs() -> void:
	await _enter()
	game.player.place(Vector3(36.6, -11.98, -5.2), -PI / 2.0, 0)
	await settle()
	await _hold_down(&"forward", func() -> bool: return game.player.global_position.x > 45.0, "the stairs", 12.0)
	check(game.player.global_position.y > -8.3, "at height %s" % (game.player.global_position.y + 12))


func test_basement_freight_carts() -> void:
	await _enter()
	var cart := _prop("MailCartB") as FreightCart
	await _stand(cart, Vector3(0, 0, 1.3))
	var beds := cart.beds()
	check(not beds.is_empty(), "nowhere to put things")
	beds[0].put(FreightGoods.find({"kind": "bear", "tint": "#8a7a5c", "tag": {"title": "Bear", "number": "1", "place": "", "date": "", "note": ""}}))
	await use(cart._station, "the handle")
	await wait_until(cart.is_driven, 3.0, "the handle")
	var start := cart.global_position
	await _hold_down(&"forward", func() -> bool: return cart.global_position.distance_to(start) > 1.2, "pushing")
	await _tap(&"leave")
	await wait_until(func() -> bool: return game.player.station == null, 3.0, "letting go")
	var place := cart.global_position
	await _reload()
	cart = _prop("MailCartB") as FreightCart
	check(cart.global_position.distance_to(place) < 0.02, "the cart moved back")
	check(cart.beds()[0].item != null, "the bear is gone")


func test_basement_freight_dock_doors() -> void:
	await _enter()
	var truck := _prop("DockDoor2") as FreightDockDoor
	check(truck.is_open, "dock 2 is shut")
	await _stand(truck, Vector3(1.7, 0, 1.0))
	await use(_hold(truck, Vector3(1.7, 1.3, 0.1)), "the button")
	await wait_until(func() -> bool: return not truck.is_open, 8.0, "closing")
	var jam := _prop("DockDoor1") as FreightDockDoor
	jam.press()
	await settle()
	check(jam._busy and not jam.is_open, "dock 1 does nothing")


func test_basement_freight_canceler() -> void:
	await _enter()
	var machine := _prop("Canceler")
	await _stand(machine, Vector3(0.12, 0, 1.3))
	var before := int(machine.get("canceled"))
	await use(_hold(machine, Vector3(0.12, 0.72, 0.34)), "the switch")
	await wait_until(func() -> bool: return int(machine.get("canceled")) > before + 3, 8.0, "letters")
	Basement.of(machine).set_power(false)
	await wait_until(func() -> bool: return not machine.is_processing(), 6.0, "the machine to stop")
	Basement.of(machine).set_power(true)
	check(machine.is_processing(), "it did not start again")


## Saving and loading at the wheel leaves the player beside the truck.
func test_basement_freight_save_while_driving() -> void:
	await _enter()
	var truck := _prop("Forklift") as FreightForklift
	await _stand(truck, Vector3(-1.3, 0, 0.8))
	await use(_hold(truck, Vector3(-0.2, 1.0, 0.75)), "the forklift")
	await wait_until(truck.is_driven, 3.0, "the seat")
	var start := truck.global_position
	await _hold_down(&"forward", func() -> bool: return truck.global_position.distance_to(start) > 1.0, "driving")
	await wait_until(func() -> bool: return truck.speed == 0.0, 4.0, "stopping")
	var place := truck.global_position
	game.store()
	await start_game(false)
	truck = _prop("Forklift") as FreightForklift
	check(truck.global_position.distance_to(place) < 0.05, "the truck is at %s, not %s" % [truck.global_position, place])
	await settle()
	check(game.player.station == null and absf(game.player.global_position.y + 12.0) < 0.1, "the player is at %s" % game.player.global_position)
	check(truck.to_local(game.player.global_position).length() < 3.0 and truck.to_local(game.player.global_position).length() > 0.8, "the player is inside or far away")


## The smaller things answer, and what plays stops with the power.
func test_basement_freight_small_things() -> void:
	await _enter()
	for place: Array in [["ClockIn", 1.0], ["DispatchPhone", 0.85], ["BreakUrn", 0.85], ["Gramophone", 1.1], ["OldClock", 1.1], ["BreakRadio", 0.85], ["DeadCabinets", 0.95], ["Showcase", 0.95], ["Horse", 0.0]]:
		var prop := _prop(place[0])
		var reach: Interactable = null
		for node: Node in prop.find_children("*", "Interactable", true, false):
			if not node is Seat:
				reach = node as Interactable
				break
		check(reach != null, "%s has nothing to use" % place[0])
		if reach == null:
			continue
		var from := reach.global_position + (prop.global_basis.z if place[0] != "Horse" else -prop.global_basis.z) * maxf(float(place[1]), 0.9)
		game.player.place(Vector3(from.x, -11.98, from.z), 0, 0)
		await settle()
		await use(reach, place[0])
		await settle()
		Hands.of(game.player).discard()
	for id: String in ["LunchChair0", "BreakSofa", "Barber", "RockingChair", "Wheelchair", "DispatchBench", "SortStool0A", "TruckFiveSofa", "MezzSofa", "Horse"]:
		check(not _prop(id).find_children("*", "Seat", true, false).is_empty(), "nobody can sit on " + id)
	var figure := _prop("MannequinA") as FreightMannequin
	check(is_finite(figure.faces()), "the figure faces nowhere")
	Basement.of(figure).set_power(false)
	await settle()
	Basement.of(figure).set_power(true)


func test_basement_freight_shelves_keep_their_plain_drawing() -> void:
	await _enter()
	var bays := game.get_tree().get_nodes_in_group(FreightShelf.GROUP)
	var bay: FreightShelf = null
	for node: Node in bays:
		if (node as FreightShelf).number == 0 and (node as FreightShelf).things.size() > 3:
			bay = node as FreightShelf
			break
	FreightFloor.of(bay).set_process(false)
	bay.build()
	await wait_for_work(func() -> bool: return not bay.is_waiting(), 10.0, "the plain drawing")
	var drawn := bay.get_node(^"Things") as MeshInstance3D
	var plain := drawn.mesh
	check(plain != null and plain.get_surface_count() == 1, "the shelf is empty")
	bay.come_close(true)
	check(drawn.mesh == plain, "the shelf is empty until its drawing is done")
	await wait_for_work(func() -> bool: return not bay.is_waiting(), 10.0, "the full drawing")
	check(drawn.mesh != plain, "it isn't drawn in full")
	bay.come_close(false)
	check(drawn.mesh == plain and not bay.is_waiting(), "the plain drawing was made again")
	# What was taken meanwhile is gone from it too.
	bay.set_away(0, true)
	await wait_for_work(func() -> bool: return not bay.is_waiting(), 10.0, "the drawing without it")
	check(drawn.mesh != plain and drawn.mesh.get_aabb().size.x > 1.0, "the thing is still there")
	bay.set_away(0, false)
	# Leaving while other threads draw must not hang.
	for node: Node in bays.slice(0, 12):
		(node as FreightShelf).build()
		(node as FreightShelf).come_close(true)
	await game.floors.load_floor(1)
	check(game.floors.level == 1, "the floor wasn't left")


func test_basement_freight_hides_only_covered_shelves() -> void:
	await _enter()
	var eye := Camera3D.new()
	game.add_child(eye)
	eye.make_current()
	var bays: Array[FreightShelf] = []
	for node: Node in game.get_tree().get_nodes_in_group(FreightShelf.GROUP):
		bays.append(node as FreightShelf)
	var hidden := 0
	for at: Vector2 in [Vector2(-32.0, -10.7), Vector2(-25.5, -12.0), Vector2(-40.4, -8.0), Vector2(-25.6, -6.0), Vector2(-54.6, -24.0), Vector2(-70.0, -15.55)]:
		eye.global_position = Vector3(at.x, FreightFloor.of(bays[0]).global_position.y + 1.67, at.y)
		await settle()
		for bay: FreightShelf in bays:
			if bay.shows_things() or absf(bay.global_position.x - at.x) > 30.0:
				continue
			hidden += 1
			for part: Vector2 in [Vector2(-1.1, -0.2), Vector2(1.1, -0.2), Vector2(-1.1, 0.25), Vector2(1.1, 0.25)]:
				var to := bay.global_transform * Vector3(part.x, 1.0, part.y)
				if not _crosses_a_back(at, Vector2(to.x, to.z), bays):
					check(false, "from %s, %s should be seen" % [at, bay.name])
	check(hidden > 200, "only %d hidden" % hidden)
	# Security cameras look over the shelves.
	game.get_tree().call_group(CctvRecorder.SPARING, &"all_drawn", true)
	check(bays.all(func(bay: FreightShelf) -> bool: return bay.shows_things() or absf(bay.global_position.x + 70.0) > 30.0), "hidden from the cameras")
	game.get_tree().call_group(CctvRecorder.SPARING, &"all_drawn", false)


func _crosses_a_back(from: Vector2, to: Vector2, bays: Array[FreightShelf]) -> bool:
	for bay: FreightShelf in bays:
		var back := bay.global_transform * Vector3(0, 0, -0.262)
		if Geometry2D.segment_intersects_segment(from, to, Vector2(back.x - 1.23, back.z), Vector2(back.x + 1.23, back.z)) != null:
			return true
	return false
