extends TestSuite
## Philippi: the field table, the parley, Antony's list, the hill, the torches and the rock.


func _enter() -> void:
	await start_on(33)


func _prop(id: String) -> Prop:
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + id) as Prop
	check(found != null, "no prop called " + id)
	return found


func _rome() -> Rome:
	return get_tree().get_first_node_in_group(Rome.GROUP) as Rome


## Puts the player at a place given from a prop's origin, on whatever ground is there.
func _stand(prop: Node3D, at: Vector3) -> void:
	var place := prop.to_global(at)
	var query := PhysicsRayQueryParameters3D.create(place + Vector3.UP * 1.0, place + Vector3.DOWN * 2.0, 1)
	var hit := game.get_world_3d().direct_space_state.intersect_ray(query)
	game.player.place((hit.position if not hit.is_empty() else place) + Vector3.UP * 0.03)
	await physics_frames(3)


func _handle(prop: Prop, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Area3D", true, false):
		if node is Interactable and not node is Seat and (node as Interactable).prompt == prompt:
			return node as Interactable
	check(false, "%s has nothing to %s" % [prop.name, prompt])
	return null


func _key(number: int) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = (KEY_0 + number) as Key
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


## Leaves a station and waits for the camera to come back to the player.
func _step_away() -> void:
	await press(&"leave")
	check(game.player.station == null, "still at the station")
	await wait_until(func() -> bool: return game.player._station_blend <= 0.0, 5.0, "the camera to come back")


## JSON turns whole numbers into fractions, and the save goes through it.
func _saved(prop: Prop) -> Dictionary:
	return JSON.parse_string(JSON.stringify(prop.call(&"capture"))) as Dictionary


func test_rome_field_rules() -> void:
	var battle := RomeFieldBattle.new()
	var brutus := battle.named("Brutus")
	var octavius := battle.named("Octavius")
	check(not battle.reach(brutus).has(Vector2i(2, 4)), "three squares is too far on foot")
	check(battle.reach(battle.named("Titinius")).has(Vector2i(6, 3)), "horse go three squares")
	brutus.at = Vector2i(1, 3) # On a hill
	octavius.at = Vector2i(1, 4)
	equal(battle.odds(brutus, brutus.at, octavius), Vector2i(2, 1), "from a hill")
	battle.named("Cato").at = Vector2i(0, 4)
	equal(battle.odds(brutus, brutus.at, octavius), Vector2i(3, 0), "with a friend beside him")
	battle.strike(brutus, octavius)
	equal(octavius.strength, 1, "what is left of Octavius")
	equal(battle.orders, 2, "orders left")
	check(not battle.can_act(brutus), "Brutus may strike twice")
	battle.call_out(0)
	equal(battle.orders, 3, "orders after the word")
	check(battle.can_act(brutus), "the word did nothing")
	brutus.at = Vector2i(2, 6)
	battle.pass_on()
	battle.pass_on()
	equal(battle.lost_camps(RomeFieldBattle.Side.CAESAR), 1, "camps taken")
	equal(battle.orders, 1, "orders after spoiling")
	var again := RomeFieldBattle.from_data(JSON.parse_string(JSON.stringify(battle.to_data())))
	equal(again.to_data(), battle.to_data(), "the battle after saving")


func test_rome_field_battle_is_fought() -> void:
	await _enter()
	var table := _prop("FieldTable") as RomeFieldTable
	await _stand(table, Vector3(0, 0, 1.35))
	await use(table.posts[0], "the south side of the table")
	check(table.is_used(), "nobody is at the table")
	await wait_until(func() -> bool: return not table.is_busy(), 5.0, "the battle to start")
	# Brutus goes two squares by the keys, and the mouse is not needed.
	var brutus := table.battle.named("Brutus")
	await press(&"fire")
	await press(&"forward")
	await press(&"forward")
	await press(&"fire")
	await wait_until(func() -> bool: return not table.is_busy(), 5.0, "Brutus to arrive")
	equal(brutus.at, Vector2i(2, 3), "where Brutus went")
	equal(table.battle.orders, 2, "orders left")
	# Halfway through, it is remembered.
	var state := _saved(table)
	table.restore(state)
	brutus = table.battle.named("Brutus")
	equal(brutus.at, Vector2i(2, 3), "where Brutus is after loading")
	# Then only pass, until the day is over.
	table._point()
	for i: int in 12:
		if table.battle.over != RomeFieldBattle.End.NONE:
			break
		await wait_until(func() -> bool: return not table.is_busy() or table._ask.is_valid(), 60.0, "the other side")
		if table._ask.is_valid():
			await _key(2)
		else:
			await press(&"extra")
			await physics_frames(4)
	await wait_until(func() -> bool: return table.fought == 1, 30.0, "the day to end")
	check(_rome().has_played("5.2"), "the scene was not marked")
	check(_rome().memory.has("philippi"), "nobody remembers who won")
	await wait_until(func() -> bool: return not table.is_busy(), 5.0, "the last line")
	await _step_away()
	await _stand(table, Vector3(0, 0, -1.35))
	await use(table.posts[1], "the north side of the table")
	equal(table.side, 1, "the side")
	equal(table.battle.over, RomeFieldBattle.End.NONE as int, "a new battle")
	await wait_until(func() -> bool: return not table.is_busy(), 60.0, "Brutus to go first")
	equal(table.battle.turn, 1, "whose hour it is")
	await _step_away()


func test_rome_field_parley() -> void:
	await _enter()
	var parley := _prop("FieldParley") as RomeFieldParley
	await _stand(parley, Vector3(0, 0, 3.1))
	await use(parley.post, "the parley")
	await _key(1)
	for i: int in 3:
		await wait_until(func() -> bool: return parley._answers.size() == 3, 20.0, "a line to answer")
		await _key(parley.right_answer() + 1)
	await wait_until(func() -> bool: return parley.won[0], 20.0, "the end of the parley")
	check(_rome().has_played("5.1"), "the scene was not marked")
	var state := _saved(parley)
	parley.ahead = 0
	parley.restore(state)
	equal(parley.ahead, 3, "paces after loading")
	await _step_away()


func test_rome_field_list_and_errand() -> void:
	await _enter()
	var tent := _prop("FieldTent") as RomeFieldTent
	await _stand(tent, Vector3(0, 0, 0.8))
	await use(tent.post, "the list")
	await press(&"fire")
	for i: int in RomeFieldTent.NAMES.size() - 1:
		await press(&"extra")
	equal(tent.fates.count(1), 1, "names pricked")
	equal(tent.fates.count(0), 0, "names left")
	check(_rome().has_played("4.1"), "the scene was not marked")
	await _step_away()
	await _stand(tent, Vector3(0.5, 0, 0.8))
	await use(_handle(tent, "Ask what Lepidus is for"), "the errand")
	equal(tent.errand, 1, "the errand")
	var box := _prop("FieldBox") as RomeFieldBox
	await _stand(box, Vector3(0, -0.6, 1.05))
	await use(_handle(box, "Open Caesar’s box"), "the box")
	await use(_handle(box, "Take Caesar’s will"), "the will")
	check(Hands.has(self, "caesars_will"), "no will in hand")
	await _stand(tent, Vector3(0.5, 0, 0.8))
	await use(_handle(tent, "Hand over the will"), "the table")
	equal(tent.errand, 2, "the errand after")
	check(not Hands.has(self, "caesars_will"), "the will is still in hand")
	var state := _saved(tent)
	tent.errand = 0
	tent.fates.fill(0)
	tent.restore(state)
	equal(tent.errand, 2, "the errand after loading")
	equal(tent.fates[0], 1, "Publius after loading")


func test_rome_field_hill() -> void:
	await _enter()
	var lookout := _prop("FieldLookout") as RomeFieldLookout
	# The hill is climbed on foot.
	game.player.place(Vector3(13.4, Building.elevation(33) + 0.3, -6.6), 0.0)
	await physics_frames(5)
	Input.action_press(&"forward")
	for at: Vector2 in [Vector2(14.2, -7.4), Vector2(15.1, -8.6), Vector2(15.9, -10.0), Vector2(16.4, -10.8)]:
		await wait_until(func() -> bool:
			var here := game.player.global_position
			game.player.yaw = atan2(-(at.x - here.x), -(at.y - here.z))
			return Vector2(here.x, here.z).distance_to(at) < 0.35, 6.0, "the climb to %s" % at)
	Input.action_release(&"forward")
	check(game.player.global_position.y > Building.elevation(33) + 1.1, "the top is only %.2f m up" % (game.player.global_position.y - Building.elevation(33)))
	await _stand(lookout, Vector3(-0.75, 0, 0))
	await use(lookout.post, "the lookout")
	await wait_until(func() -> bool: return lookout._asking, 25.0, "Cassius to ask")
	await _key(2)
	equal(lookout.told, RomeFieldLookout.FRIENDS as int, "the report")
	check(_rome().has_played("5.3"), "the scene was not marked")
	await _step_away()
	var stone := _prop("FieldCassius") as RomeFieldCassius
	check(stone.came, "no wreath came")
	await _stand(stone, Vector3(0.35, 0, 0.95))
	await use(_handle(stone, "Take the wreath of victory"), "the wreath")
	await use(_handle(stone, "Cassius’s cloak"), "the stone")
	check(stone.laid, "the wreath was not laid")
	var state := _saved(stone)
	stone.laid = false
	stone.restore(state)
	check(stone.laid, "the wreath was forgotten")


func test_rome_field_torches() -> void:
	await _enter()
	var night := _prop("FieldNight") as RomeFieldNight
	await _stand(night, Vector3(0, 0, 0.6))
	await use(night.post, "the stake")
	var line := 0
	var turns := 0
	while not night._asking and turns < 3000:
		turns += 1
		if night._breath <= 0.0 and not night._over:
			for torch: RomeFieldNight.Torch in night._torches:
				if torch.node.visible and torch.near < 1.0:
					var way := torch.node.position - RomeFieldNight.EYE
					night._turn = clampf(atan2(-way.x, -way.z), -0.62, 0.4)
					await _key(line + 1)
					line = (line + 1) % 3
					break
		await get_tree().physics_frame
	check(night.best >= 3, "only %d torches came" % night.best)
	await _key(1)
	await wait_until(func() -> bool: return _rome().has_played("5.4"), 40.0, "Antony to see")
	var state := _saved(night)
	var best := night.best
	night.best = 0
	night.restore(state)
	equal(night.best, best, "torches after loading")
	await _step_away()


func test_rome_field_rock() -> void:
	await _enter()
	var rock := _prop("FieldRock") as RomeFieldRock
	await _stand(rock, Vector3(0.1, 0, 0.55))
	await use(_handle(rock, "Take up Brutus’s sword"), "the sword")
	check(Hands.has(self, "brutus_sword"), "no sword in hand")
	await _stand(rock, Vector3(0.85, 0, 0.9))
	await use(_handle(rock, "Ask Strato"), "Strato, too soon")
	equal(rock.stage, 0, "the stage")
	for who: Array in [["Ask Clitus", Vector3(-0.8, 0, 0.9)], ["Ask Dardanius", Vector3(-0.6, 0, 1.85)], ["Ask Volumnius", Vector3(0.6, 0, 1.85)], ["Ask Strato", Vector3(0.85, 0, 0.9)]]:
		await _stand(rock, who[1])
		await use(_handle(rock, who[0]), who[0])
	equal(rock.stage, 1, "the stage after Strato")
	await _stand(rock, Vector3(-1.5, 0, -1.7))
	await use(_handle(rock, "Set the sword in the earth"), "the earth")
	equal(rock.stage, 2, "the stage after the sword")
	check(not Hands.has(self, "brutus_sword"), "the sword is still in hand")
	await _stand(rock, Vector3(1.75, 0, -0.6))
	await use(_handle(rock, "Take the pale cloth"), "the cloth")
	await _stand(rock, Vector3(0, 0, -1.75))
	await use(_handle(rock, "Lay a cloth over the stone"), "the slab")
	equal(rock.stage, 3, "the stage after the cloth")
	equal(_rome().memory.get("brutus_cloth", ""), "pale", "the cloth remembered")
	check(_rome().has_played("5.5"), "the scene was not marked")
	var state := _saved(rock)
	rock.stage = 0
	rock.cloth = ""
	rock.restore(state)
	equal(rock.cloth, "pale", "the cloth after loading")
	check(rock._drapes[0].visible, "the cloth is gone")


func test_rome_field_birds_lamps_and_ghost() -> void:
	await _enter()
	var perch := _prop("FieldPerch") as RomeFieldPerch
	await _stand(perch, Vector3(0, 0, 1.2))
	await use(_handle(perch, "Put out meat for the eagles"), "the dish")
	check(perch.fed, "no meat")
	game.player.yaw += PI
	await wait_until(func() -> bool: return perch.birds == 2, 30.0, "ravens")
	perch.restore(_saved(perch))
	equal(perch.birds, 2, "ravens after loading")
	await use(_handle(perch, "Shoo the ravens"), "the ravens")
	equal(perch.birds, 0, "ravens after shooing")
	var lamp := _prop("FieldStone0") as RomeFlame
	await _stand(lamp, Vector3(0, 0, 0.9))
	await use(_handle(lamp, "Light it"), "a lamp for Cassius")
	check(lamp.lit, "the lamp is out")
	# He only comes if he was seen in the camp, and only behind somebody's back.
	var ghost := _prop("FieldGhost") as RomeFieldGhost
	check(not ghost.is_here(), "the ghost came without being asked")
	_rome().memory["ghost"] = true
	await _stand(ghost, Vector3(0, 0, 2.6))
	await look_at_point(ghost.global_position + Vector3(0, 1.4, 30))
	game.player.yaw = ghost.global_rotation.y + PI
	await wait_until(func() -> bool: return ghost.is_here(), 5.0, "the mantle")
	await look_at_point(ghost.to_global(Vector3(0, 1.35, 0)))
	await wait_until(func() -> bool: return ghost._seen, 5.0, "it to be seen")
	game.player.yaw += PI
	await wait_until(func() -> bool: return not ghost.is_here(), 12.0, "it to go")
	check(ghost.gone, "the ghost is still about")


func test_rome_field_fallen_lie_on_the_ground_and_off_the_ways() -> void:
	await _enter()
	var fallen := _prop("FieldFallen") as RomeFieldFallen
	check(fallen.figures > 45, "only %d figures on the field" % fallen.figures)
	var space := game.get_world_3d().direct_space_state
	for node: Node in fallen.get_children():
		var mesh := node as MeshInstance3D
		if mesh == null or not String(mesh.name).contains("Far"):
			continue
		var at := mesh.global_position
		var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.5, at + Vector3.DOWN * 2.0, 1, [fallen.get_rid()])
		var hit := space.intersect_ray(query)
		check(not hit.is_empty() and absf((hit.position as Vector3).y - at.y) < 0.3, "%s doesn't lie on the ground" % mesh.name)
	# Somebody can walk along the ways and stand where there is something to do.
	var body := CylinderShape3D.new()
	body.radius = 0.35
	body.height = 1.2
	var room := PhysicsShapeQueryParameters3D.new()
	room.shape = body
	room.collision_mask = 1
	for at: Vector2 in [Vector2(1.2, 6.2), Vector2(4.6, 6.3), Vector2(8.6, 5.4), Vector2(11.0, 3.2), Vector2(11.7, 0.0), Vector2(11.6, -4.2), Vector2(12.2, -6.0), Vector2(14.2, -7.4), Vector2(15.9, -10.0), Vector2(6.0, 11.4), Vector2(10.2, 11.9), Vector2(14.0, 12.9), Vector2(14.0, 9.0), Vector2(15.6, 6.8), Vector2(13.4, 1.8), Vector2(10.9, -7.6)]:
		room.transform.origin = Vector3(at.x, Building.elevation(33) + 1.0, at.y)
		for found: Dictionary in space.intersect_shape(room):
			check(found.collider != fallen, "somebody lies in the way at %s" % at)
