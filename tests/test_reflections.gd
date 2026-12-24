extends TestSuite
## Reflections see only their own storey, which keeps drawing one short.


func test_reflections_see_their_own_storey() -> void:
	var tall: Array[Dictionary] = Building.stops_above_ground().filter(func(stop: Dictionary) -> bool: return int(stop.get("storey", 0)) == 1)
	if tall.is_empty():
		return
	await start_game()
	await ride_to(Building.base_of(int(tall[0].level)))
	var floors := game.floors
	var bottom := Building.elevation(floors.base)
	var count := Building.storeys(String(tall[0].floor)).size()
	var tops := 0
	for node: Node in floors.floor_root.find_children("*", "ReflectionProbe", true, false):
		var probe := node as ReflectionProbe
		for storey: int in count:
			var sees := probe.cull_mask & (1 << (RoomReflections.FIRST_BIT + storey)) != 0
			var low := bottom + Building.lift(String(tall[0].floor), storey)
			if probe.global_position.y > low and probe.global_position.y < low + 3.0:
				check(sees, "%s does not see its own storey" % probe.name)
				tops += 1
			elif absf(probe.global_position.y - low) > probe.size.y + 4.0:
				check(not sees, "%s sees storey %d" % [probe.name, storey])
	check(tops > 0, "no reflection was on any storey")
	# Walls and lamps have to be in them, and cameras have to go on seeing both.
	for node: Node in floors.floor_root.find_children("*", "Light3D", true, false):
		var lamp := node as Light3D
		if lamp.owner != null and lamp.layers & 1 != 0:
			check(lamp.layers >> RoomReflections.FIRST_BIT != 0, "%s is in no reflection" % lamp.name)
