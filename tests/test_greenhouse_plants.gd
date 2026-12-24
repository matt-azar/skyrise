extends TestSuite
## The greenhouse's ordinary plants: they all grow, stay light, and can be
## watered and read.

const SCENES := "res://game/props/generated/greenhouse_%s.tscn"


func test_every_kind_grows() -> void:
	check(GreenhousePlants.kinds().size() >= 24, "too few kinds")
	for kind: String in GreenhousePlants.kinds():
		var plant := GreenhousePlants.grow(kind, 1)
		var triangles := plant.surface_get_array_index_len(0) / 3.0
		check(triangles > 100.0 and triangles < 4000.0, "%s has %d triangles" % [kind, triangles])
		equal(plant.get_surface_count(), 1, "surfaces of " + kind)
		equal(GreenhousePlants.grow(kind, 1 + GreenhousePlants.VARIANTS), plant, kind + " is shared")
		check(GreenhousePlants.grow(kind, 1, 1.0, true).surface_get_array_index_len(0) / 3.0 <= triangles, kind + " is no lighter in a bed")
		var bounds := plant.get_aabb()
		check(bounds.end.y > 0.02 and bounds.size.length() < 5.0, "%s measures %s" % [kind, bounds])
		check(GreenhousePlantLabels.LABELS.has(kind), kind + " has no label")
		for number: int in 9:
			check(GreenhousePlantLabels.text(kind, number).length() < 110, kind + " has a long label")


func test_beds_are_light() -> void:
	for theme: String in ["fernery", "tropics", "desert", "alpine", "moon"]:
		for edging: String in ["stone", "iron"]:
			var bed := _place("bed", {"theme": theme, "edging": edging, "seed": 2, "edge": 0.38 if edging == "stone" else 0.12})
			var triangles := 0.0
			var draws := 0
			for node: Node in bed.get_children():
				var many := node as MultiMeshInstance3D
				var mesh := many.multimesh.mesh if many != null else (node as MeshInstance3D).mesh if node is MeshInstance3D else null
				if mesh is ArrayMesh:
					draws += mesh.get_surface_count()
					triangles += (mesh as ArrayMesh).surface_get_array_index_len(0) / 3.0 * (many.multimesh.instance_count if many != null else 1)
			check(triangles < 25000.0 and draws < 12, "%s %s bed: %d triangles, %d draws" % [theme, edging, triangles, draws])
			var planted: Dictionary = bed.get(&"planted")
			check(planted.size() >= 3, "%s bed grows only %s" % [theme, planted.keys()])
			for kind: String in planted:
				for at: Transform3D in planted[kind]:
					check(absf(at.origin.x) < 2.0 and absf(at.origin.z) < 0.75, "%s is outside its bed" % kind)
			for open: Vector3 in bed.call(&"clearings"):
				for kind: String in planted:
					for at: Transform3D in planted[kind]:
						check(Vector2(at.origin.x - open.x, at.origin.z - open.z).length() > 0.3, "%s stands in a clearing" % kind)
			bed.queue_free()
	await get_tree().process_frame


func test_watering_and_labels() -> void:
	await start_game()
	var player := game.player
	var garden := Garden.of(game.floors.floor_root)
	var before := int(garden.value(&"watered", 0))
	var plant := _place("plant", {"kind": "calathea", "seed": 4, "pot": "glazed"}, game.floors.floor_root)
	var touch := _touch(plant)
	check(touch.prompt.contains("read label"), "prompt is " + touch.prompt)
	touch.use(player)
	check(Captions.showing(self).begins_with("Rattlesnake plant. Goeppertia"), "label says " + Captions.showing(self))
	var can := Held.new(&"greenhouse_can", "Watering can")
	can.data = {"water": 0.4}
	Hands.of(player).take(can)
	await wait_until(func() -> bool: return touch.prompt == "Water the calathea", 2.0, "the plant to notice the can")
	touch.use(player)
	touch.use(player)
	check(float(can.data.water) < 0.01, "the can still has %s" % can.data.water)
	equal(int(garden.value(&"watered", 0)), before + 2, "plants watered")
	check(touch.prompt.contains("read label"), "an empty can still waters")
	can.data["water"] = 1.0
	GreenhouseCanWatch.of(plant).look()
	(touch.get_meta(&"greenhouse_water") as Callable).call(player) # As the can does it.
	check(not touch.prompt.begins_with("Water"), "the plant is never full")


func test_other_props() -> void:
	var stand := _place("plant_stand", {"seed": 2})
	equal(stand.find_children("*", "GreenhouseThirst", true, false).size(), 9, "pots on the stand")
	var basket := _place("hanging_basket", {"kind": "spider_plant", "drop": 1.1})
	_touch(basket).use(null)
	check(basket.is_processing(), "the basket does not swing")
	for i: int in 30:
		await get_tree().process_frame
	check(absf((basket.get(&"_swing") as Node3D).rotation.x) > 0.0, "the basket hangs still")
	for kind: String in ["trellis", "orchid_wall"]:
		var prop := _place(kind, {"seed": 1})
		_touch(prop).use(null)
		check(not Captions.showing(self).is_empty(), kind + " says nothing")
		prop.queue_free()
	stand.queue_free()
	basket.queue_free()


func _place(kind: String, values: Dictionary, parent: Node = self) -> Prop:
	var prop := (load(SCENES % kind) as PackedScene).instantiate() as Prop
	for key: String in values:
		prop.set(key, values[key])
	parent.add_child(prop)
	return prop


func _touch(prop: Prop) -> GreenhouseThirst:
	return prop.find_children("*", "GreenhouseThirst", true, false)[0] as GreenhouseThirst
