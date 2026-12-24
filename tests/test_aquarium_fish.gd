extends TestSuite
## Everything that swims in the aquarium: shapes, manners and speed.


func test_aquarium_fish_have_shapes() -> void:
	for tank: String in SeaLife.tanks():
		for shoal: Dictionary in SeaLife.tanks()[tank].shoals:
			var species := String(shoal.species)
			check(FishShapes.has(species) and ShoalHabits.KINDS.has(species), "%s has no shape or habits" % species)
			var mesh := FishShapes.mesh(species)
			var triangles := mesh.surface_get_array_index_len(0) / 3
			check(triangles < (320 if species in FishShapes.TINY else 4000), "%s has %d triangles" % [species, triangles])
			var long := mesh.get_aabb().size.z
			check(long > 0.0 and is_finite(long), "%s has no length" % species)


func test_aquarium_fish_stay_in_the_water() -> void:
	for id: String in ["ocean", "harbor", "reef", "kelp", "hatchetfish"]:
		var tank := _tank(id)
		for step: int in 700:
			if step == 200:
				tank.startle(tank.water.get_center())
			elif step == 300:
				for food: String in tank.facts.food:
					tank.feed(StringName(food), tank.water.get_center() + Vector3.UP)
			elif step == 500:
				tank.set_lights(&"moon", true)
			tank._process(0.05)
			ShoalMood.of(tank)._frame = -1
			for shoal: Shoal in _shoals(tank):
				shoal._process(0.05)
			if step % 20 == 0:
				for shoal: Shoal in _shoals(tank):
					var facing := shoal._numbers
					for i: int in shoal.count:
						var at := shoal.positions()[i]
						check(tank.has_water_at(at, 0.02), "%s: a %s left the water at %s" % [id, shoal.species, at])
						check(facing[i * Shoal.STRIDE + 5] > 0.7, "%s: a %s lies on its side" % [id, shoal.species])
						if not tank.has_water_at(at, 0.02):
							return
		check(ShoalMood.of(tank).rest > 0.9, "%s: nobody went to sleep" % id)
		tank.queue_free()


func test_aquarium_fish_come_to_food() -> void:
	var tank := _tank("reef")
	var at := tank.water.get_center()
	tank.feed(&"greens", at)
	var morsel := tank.morsels[0]
	for step: int in 400:
		tank._process(0.05)
		ShoalMood.of(tank)._frame = -1
		for shoal: Shoal in _shoals(tank):
			shoal._process(0.05)
	check(morsel.bites < Morsel.BITES / 2, "only %d bites were taken" % (Morsel.BITES - morsel.bites))
	tank.queue_free()


func test_aquarium_fish_look_back() -> void:
	var tank := _tank("kelp")
	var camera := Camera3D.new()
	add_child(camera)
	camera.look_at_from_position(Vector3(-8.8, 1.6, -1.9), Vector3(-6.0, 1.6, -1.9))
	camera.make_current()
	var mood := ShoalMood.of(tank)
	var most := 0
	for step: int in 1600:
		mood._frame = -1
		for shoal: Shoal in _shoals(tank):
			shoal._process(0.05)
		most = maxi(most, mood.watchers)
		check(mood.watchers >= 0 and mood.watchers <= 2, "%d are looking" % mood.watchers)
	check(most > 0, "nobody looked back")
	check(not (tank.get_node(^"Garibaldi") as Shoal)._stones.is_empty(), "nobody brought a stone")
	camera.queue_free()
	tank.queue_free()


func test_aquarium_fish_are_quick_to_move() -> void:
	for id: String in ["ocean", "reef", "harbor"]:
		var tank := _tank(id)
		var from := Time.get_ticks_usec()
		for step: int in 300:
			for shoal: Shoal in _shoals(tank):
				shoal._process(1.0 / 60.0)
		var each := (Time.get_ticks_usec() - from) / 300.0
		print("%s: %d microseconds a frame" % [id, each])
		check(each < 6000.0, "%s takes %d microseconds a frame" % [id, each])
		tank.queue_free()


func _tank(id: String) -> Tank:
	var tank := Tank.new()
	tank.tank_id = id
	add_child(tank)
	tank.awake = true
	return tank


func _shoals(tank: Tank) -> Array[Shoal]:
	var result: Array[Shoal] = []
	result.assign(tank.get_children().filter(func(child: Node) -> bool: return child is Shoal))
	return result
