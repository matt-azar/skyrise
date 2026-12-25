class_name LullKitchenDining
extends Prop
## The small table by the window, where the band ate. Three places, laid with forks.

const TOP := 0.766

var spots: Array[LullKitchenSpot] = []


func _ready() -> void:
	remember()
	for place: Array in [[Vector3(0.0, TOP, -0.36), PI], [Vector3(0.14, TOP, 0.0), PI / 2.0], [Vector3(0.0, TOP, 0.36), 0.0]]:
		var spot := LullKitchenSpot.add_to(self, place[0], true, true)
		spot.rotation.y = place[1]
		spot.empty_words = "A place at the table"
		spots.append(spot)
		var napkin := part(PenthouseLarder.cached("lull_place", func() -> Mesh: return PenthouseLarder.gather([
			[Blocks.box_mesh(Vector3(0.075, 0.003, 0.17), "#f3ead2 r0.9"), Vector3(0, 0.0015, 0)], [Blocks.box_mesh(Vector3(0.0755, 0.0032, 0.008), "#1c2a5a r0.9"), Vector3(0, 0.0015, 0.07)], [Blocks.box_mesh(Vector3(0.0755, 0.0032, 0.008), "#1c2a5a r0.9"), Vector3(0, 0.0015, -0.07)]])), Vector3(-0.185, 0, 0.02), spot)
		PenthouseLarder.show_mesh(LullKitchenFood.fork_mesh(), Vector3(0, 0.003, -0.05), napkin).scale = Vector3.ONE * 0.85
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return spots.map(func(spot: LullKitchenSpot) -> Dictionary: return spot.state())


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), spots.size()):
		spots[i].set_state(state[i] as Dictionary)
