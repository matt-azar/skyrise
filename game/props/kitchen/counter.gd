extends KitchenProp
## The kitchen counter: six cupboards above, and drawers, a dishwasher, a sink
## and cupboards below. The tap is a prop of its own.

const FRONT := "laminate"
const BASE := Vector3(0.654, 0.74, 0.018)
const WALL_DOOR := Vector3(0.654, 0.68, 0.018)
const LOWER := 0.105 # The floor of the cupboards.
const UPPER := 1.472
const UPPER_SHELF := 1.812


func _ready() -> void:
	remember()
	watch(3.2, Vector3(0, 1, 0.5))
	_build_drawers()
	_build_dishwasher()
	_build_lower()
	_build_upper()


func _build_drawers() -> void:
	var x := -1.667
	var heights: Array[float] = [0.17, 0.24, 0.31]
	var top := 0.84
	var fill: Array[Array] = [["odd:spoon", "odd:spoon", "odd:spoon"], ["odd:key", "odd:tape", "odd:candles"], ["food:noodles", "food:crackers"]]
	for i: int in 3:
		var tall := heights[i]
		var drawer := leaf("drawer%d" % i, "drawer", "drawer", Vector3(0.654, tall - 0.006, 0.018), Vector3(x, top - tall / 2.0, 0.279), FRONT, Vector2(0.045, 0.2))
		var tray := Kitchen.model("tray%d" % i, func(root: Node3D) -> void:
			var paint := "#d9d6cd r0.7"
			Kitchen.box(root, Vector3(0.6, 0.01, 0.46), Vector3(0, -tall / 2.0 + 0.02, -0.24), paint)
			for side: float in [-1.0, 1.0]:
				Kitchen.box(root, Vector3(0.012, tall * 0.62, 0.46), Vector3(side * 0.296, -tall * 0.14, -0.24), paint)
			Kitchen.box(root, Vector3(0.6, tall * 0.62, 0.012), Vector3(0, -tall * 0.14, -0.465), paint)
			if i == 0: # Somewhere for the cutlery.
				for divide: float in [-0.1, 0.1]:
					Kitchen.box(root, Vector3(0.008, 0.05, 0.44), Vector3(divide, -0.04, -0.24), paint))
		drawer.move.add_child(tray)
		var kinds: Array = fill[i]
		for j: int in kinds.size():
			var across := (j - (kinds.size() - 1) / 2.0) * 0.2
			place(drawer, kinds[j], Vector3(across, -tall / 2.0 + 0.026, -0.17), 0.12 * (j - 1), drawer.move)
		top -= tall


func _build_dishwasher() -> void:
	var door := leaf("dishwasher", "dishwasher", "drop", BASE, Vector3(-1.0, 0.47, 0.279), "steel", Vector2(0.07, 0.46))
	var rack := Kitchen.model("rack", func(root: Node3D) -> void:
		for i: int in 9:
			Kitchen.box(root, Vector3(0.58, 0.004, 0.004), Vector3(0, 0, -0.22 + i * 0.055), "chrome")
		for i: int in 5:
			Kitchen.box(root, Vector3(0.004, 0.004, 0.44), Vector3(-0.28 + i * 0.14, -0.004, 0), "chrome")
		for side: float in [-1.0, 1.0]:
			Kitchen.box(root, Vector3(0.58, 0.004, 0.004), Vector3(0, 0.07, side * 0.22), "chrome")
			Kitchen.box(root, Vector3(0.004, 0.004, 0.44), Vector3(side * 0.29, 0.07, 0), "chrome")
			for i: int in 7:
				Kitchen.box(root, Vector3(0.003, 0.07, 0.003), Vector3(-0.27 + i * 0.09, 0.035, side * 0.22), "chrome"))
	rack.position = Vector3(-1.0, 0.44, -0.02)
	rack.hide()
	add_child(rack)
	door.opened = func(now: bool) -> void:
		if now:
			rack.show()
			rack.position.z = 0.0
			create_tween().tween_property(rack, "position:z", 0.16, SPEED).set_delay(0.15)
			for place_on: Place in door.places:
				place_on.stand.position.z = place_on.stand.get_meta(&"z") - 0.16
				create_tween().tween_property(place_on.stand, "position:z", place_on.stand.get_meta(&"z"), SPEED).set_delay(0.15)
	var kinds: Array[String] = ["glass", "glass", "mug:white", "glass", "mug:amber", "mug:charcoal"]
	for i: int in kinds.size():
		var spot := place(door, kinds[i], Vector3(-1.0 + (i % 3 - 1) * 0.16, 0.443, 0.24 - floorf(i / 3.0) * 0.15), i * 0.8)
		spot.stand.set_meta(&"z", spot.stand.position.z)


func _build_lower() -> void:
	var sink_left := leaf("sink_left", "cupboard", "left", BASE, Vector3(-0.334, 0.47, 0.279), FRONT, Vector2(0.24, 0.16))
	var sink_right := leaf("sink_right", "cupboard", "right", BASE, Vector3(0.334, 0.47, 0.279), FRONT, Vector2(0.24, 0.16))
	place(sink_left, "odd:sponge", Vector3(-0.3, LOWER, 0.12), 0.3)
	place(sink_right, "odd:soap", Vector3(0.36, LOWER, 0.1))
	var left := leaf("low_left", "cupboard", "left", BASE, Vector3(1.0, 0.47, 0.279), FRONT, Vector2(0.24, 0.16))
	var right := leaf("low_right", "cupboard", "right", BASE, Vector3(1.667, 0.47, 0.279), FRONT, Vector2(0.24, 0.16))
	place(left, "food:cereal", Vector3(0.88, 0.47, 0.06), 0.15)
	place(left, "food:crackers", Vector3(1.13, 0.47, 0.08), -0.1)
	place(right, "food:noodles", Vector3(1.55, 0.47, 0.1), 0.2)
	place(right, "food:noodles", Vector3(1.72, 0.47, 0.08), -0.1)
	place(right, "food:cereal", Vector3(1.6, LOWER, 0.06), -0.2)


func _build_upper() -> void:
	var mugs: Array[Array] = [
		["glass", "glass", "glass", "glass"],
		["glass", "glass", "mug:white", "mug:white"],
		["mug:amber", "mug:tenant", "mug:charcoal", "mug:white"],
		["mug:quiet", "mug:amber", "mug:ivy", "mug:charcoal"],
		["mug:white", "mug:amber", "mug:boss", "mug:white"],
		["food:cookies", "food:cereal"],
	]
	for i: int in 6:
		var x := (i - 2.5) * 0.6668
		var door := leaf("wall%d" % i, "cupboard", "left" if i % 2 == 0 else "right", WALL_DOOR, Vector3(x, 1.8, 0.024), FRONT, Vector2(-0.23, 0.14))
		var kinds: Array = mugs[i]
		for j: int in kinds.size():
			var high := j >= 2 or kinds.size() == 2 and j == 1
			var across := (j % 2 - 0.5) * (0.26 if kinds.size() > 2 else 0.0)
			place(door, kinds[j], Vector3(x + across, UPPER_SHELF if high else UPPER, -0.09), (0.12 if j % 2 == 0 else -0.12) if String(kinds[j]).begins_with("mug") else 0.1)


func capture() -> Variant:
	return capture_leaves()


func restore(state: Variant) -> void:
	restore_leaves(state)
