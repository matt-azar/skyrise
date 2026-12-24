extends TestSuite
## Planting, watering, waiting and cutting in the propagation room.

const PROPS := "res://game/props/generated/greenhouse_%s.tscn"


func test_plants_grow_between_visits() -> void:
	await start_game()
	var bench := _add("potting_bench") as GreenhouseBed
	var plot := bench.plots[0]
	_use(plot.spot)
	check(plot.soil, "the pot has no soil")
	Hands.of(game.player).take(GreenhouseBotany.packet("slow_bell"))
	plot.refresh(Hands.carried(bench))
	equal(plot.spot.prompt, "Plant the slow bell seeds", "prompt with seeds in hand")
	_use(plot.spot)
	equal(plot.kind, "slow_bell", "what was sown")
	equal(int(Hands.carried(bench).data.seeds), 3, "sowings left")
	Hands.of(game.player).discard()
	_wait(bench, 5.0)
	equal(plot.stage, GreenhouseBotany.SEED, "stage of a dry seed")

	# The can: empty, filled at the sink, and poured with either key.
	var shelf := _add("can") as GreenhouseToolPlace
	_use(_handles(shelf)[0])
	var can := Hands.carried(bench)
	equal(can.id, &"greenhouse_can", "in hand")
	check(not GreenhouseCan.pour(game.player, can, plot.spot), "an empty can poured")
	var sink := _add("sink")
	_use(_handles(sink)[0])
	equal(can.data.water, 1.0, "water in the can")
	_use(plot.spot)
	check(absf(can.data.water - 0.85) < 0.001 and not plot.is_dry(), "the seed was not watered")
	plot.soak()
	_wait(bench, 1.0)
	equal(plot.stage, GreenhouseBotany.SPROUT, "stage one visit later")
	plot.refresh(null)
	equal(plot.spot.prompt, "Slow bell, sprouting. Damp.", "prompt")
	_wait(bench, 3.0)
	equal(plot.stage, GreenhouseBotany.SPROUT, "stage after the water ran out")
	check(plot.is_dry(), "still damp after three visits")

	# The can goes back where it lives, and the shelf always has just one.
	_use(_handles(shelf)[0])
	equal(Hands.carried(bench), null, "in hand after putting the can back")
	check(shelf.tool == can, "the shelf is empty")

	# All of it survives the trip through a save file.
	var saved: Variant = JSON.parse_string(JSON.stringify(bench.capture()))
	var other := _add("potting_bench") as GreenhouseBed
	other.restore(saved)
	equal(other.plots[0].capture(), plot.capture(), "plot after loading")
	check(not other.plots[1].soil, "the second pot filled itself")


func test_lamps_flowers_and_ledger() -> void:
	await start_game()
	var rack := _add("grow_rack") as GreenhouseBed
	var board := _add("ledger_board") as GreenhouseLedger
	var tub := _add("soil_bin") as GreenhouseToolPlace
	var plot := rack.plots[5]
	var hands := Hands.of(game.player)
	_use(plot.spot)
	check(not plot.soil, "a tray filled itself")
	_use(_handles(tub)[0])
	_use(plot.spot)
	check(plot.soil, "the scoop filled nothing")
	equal(int(hands.item.data.soil), 3, "scoops left")
	hands.discard()
	hands.take(GreenhouseBotany.packet("tin_rose"))
	_use(plot.spot)
	hands.discard()
	var forms: Array[String] = []
	for i: int in 4:
		equal(rack.light(), GreenhouseBotany.FORMS[i], "lamp")
		plot.restore({"soil": true, "kind": "tin_rose", "seen": Garden.of(rack).clock()})
		for stage: int in 4:
			plot.soak()
			plot.soak()
			_wait(rack, 1.0)
		equal(plot.stage, GreenhouseBotany.FLOWERING, "stage under lamp %d" % i)
		forms.append(plot.form())
		rack.call(&"turn_dial")
	equal(forms, GreenhouseBotany.FORMS, "forms grown")
	equal(rack.light(), "white", "lamp after a full turn")
	equal(board.count(), 4, "cards on the ledger")

	# Cut the bloom, stand it in the vase, and cut again next time.
	var snips := _add("snips") as GreenhouseToolPlace
	_use(_handles(snips)[0])
	equal(hands.item.id, &"greenhouse_snips", "in hand")
	_use(plot.spot)
	equal(hands.item.id, &"greenhouse_flower:tin_rose:off", "what was cut")
	equal(plot.stage, GreenhouseBotany.YOUNG, "stage after cutting")
	var vase := _add("vase")
	_use(_handles(vase)[0])
	equal(hands.item, null, "in hand after the vase")
	var saved: Variant = JSON.parse_string(JSON.stringify(vase.call(&"capture")))
	vase.call(&"restore", [])
	vase.call(&"restore", saved)
	_use(_handles(vase)[0])
	equal(hands.item.id, &"greenhouse_flower:tin_rose:off", "what came out of the vase")

	# Compost it, and three of them make a richer scoop.
	var bin := _add("compost")
	_use(_handles(bin)[0])
	equal(hands.item, null, "in hand after the compost")
	for i: int in 2:
		hands.take(GreenhouseBotany.flower("moon_bean", "blue"))
		_use(_handles(bin)[0])
	hands.take(GreenhouseScoop.make(0, false))
	_use(_handles(bin)[0])
	check(bool(hands.item.data.rich) and int(hands.item.data.soil) == GreenhouseScoop.HOLDS, "no compost in the scoop")
	_use(plot.spot)
	check(plot.rich, "the tray took no compost")
	hands.discard()

	# An empty scoop moves a plant, and a seed head gives its seeds back.
	hands.take(GreenhouseScoop.make(0, false))
	_use(plot.spot)
	equal(hands.item.id, &"greenhouse_plant:tin_rose", "what was dug up")
	equal(plot.kind, "", "left in the tray")
	_use(plot.spot)
	equal(plot.kind, "tin_rose", "back in the tray")
	plot.stage = GreenhouseBotany.SEED_HEAD
	_use(plot.spot)
	equal(hands.item.id, &"greenhouse_seed:tin_rose", "gathered")


func test_every_drawer_opens() -> void:
	await start_game()
	var cabinet := _add("seed_cabinet")
	var fronts := _handles(cabinet)
	equal(fronts.size(), 24, "drawers")
	var kinds := {}
	for i: int in 24:
		_use(fronts[i])
		var inside := cabinet.find_children("Inside", "", true, false)
		equal(inside.size(), 1, "open drawers")
		var things := inside[0].find_children("*", "Interactable", true, false)
		_use(things[0] as Interactable)
		var held := Hands.carried(cabinet)
		if held != null and String(held.id).begins_with("greenhouse_seed:"):
			kinds[held.id] = true
			held.on_use.call(game.player)
		if held != null:
			Hands.of(game.player).discard()
		cabinet.call(&"pull", i, false, true)
	equal(kinds.size(), 8, "kinds of seed")
	cabinet.call(&"pull", 7, true, true)
	var saved: Variant = JSON.parse_string(JSON.stringify(cabinet.call(&"capture")))
	cabinet.call(&"restore", [])
	equal(cabinet.call(&"capture"), [], "open after shutting all")
	cabinet.call(&"restore", saved)
	equal(cabinet.call(&"capture"), [7], "open after loading")


func test_every_plant_has_its_own_look() -> void:
	var seen := {}
	for kind: String in GreenhouseBotany.KINDS:
		for form: String in GreenhouseBotany.FORMS:
			for stage: int in GreenhouseBotany.STAGES.size():
				var mesh := GreenhouseBotany.plant(kind, stage, form)
				check(mesh.get_surface_count() == 1, "%s %s %d is empty" % [kind, form, stage])
				var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				var look := [mesh.get_aabb(), points.size(), (mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray)[0]]
				check(not seen.has(look) or stage == GreenhouseBotany.SEED and form != "white", "%s %s %d looks like %s" % [kind, form, stage, seen.get(look, "")])
				seen[look] = "%s %s %d" % [kind, form, stage]
				var triangles := (mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3.0
				check(triangles < 3600, "%s %s %d has %d triangles" % [kind, form, stage, triangles])
				check(mesh.get_aabb().end.y < 0.435, "%s %s %d reaches the lamp: %.2f" % [kind, form, stage, mesh.get_aabb().end.y])


## Everything must be in sight of someone standing in front, not behind wood.
func test_everything_is_within_reach() -> void:
	await start_game()
	for kind: String in ["potting_bench", "grow_rack", "seed_cabinet", "can", "snips", "sink", "compost", "soil_bin", "ledger_board"]:
		var prop := _add(kind)
		prop.global_position = Vector3(0, 900, 0)
		if kind == "seed_cabinet":
			prop.call(&"pull", 1, true, true)
			prop.call(&"pull", 19, true, true)
		await physics_frames(3)
		for thing: Interactable in _handles(prop):
			var to := thing.global_position
			var found := false
			for back: float in [0.75, 0.95, 1.15]:
				var eye := Vector3(to.x, 901.67, back)
				var query := PhysicsRayQueryParameters3D.create(eye, eye + (to - eye).normalized() * Player.REACH, 1 | Interactable.LAYER)
				query.collide_with_areas = true
				found = found or prop.get_world_3d().direct_space_state.intersect_ray(query).get("collider") == thing
			# An open drawer hides the ones under it.
			check(found or kind == "seed_cabinet" and to.x < -0.2, "%s: cannot reach \"%s\"" % [kind, thing.prompt])
		prop.free()


func _add(kind: String) -> Prop:
	var prop := (load(PROPS % kind) as PackedScene).instantiate() as Prop
	game.floors.floor_root.add_child(prop)
	return prop


func _use(thing: Interactable) -> void:
	thing.use(game.player)


func _handles(prop: Prop) -> Array[Interactable]:
	var found: Array[Interactable] = []
	for node: Node in prop.find_children("*", "Interactable", true, false):
		found.append(node as Interactable)
	return found


## Lets some visits go by.
func _wait(bed: GreenhouseBed, visits: float) -> void:
	Garden.of(bed)._kept()["clock"] = Garden.of(bed).clock() + visits
	bed.catch_up()
