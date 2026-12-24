extends LullBackProp
## The band room's icebox. Ice above, everybody's supper below, each with a name on it.

const OAK := "#8a5f3a r0.5"
const PLATE := "#c9c8c4 r0.25 m1"

var _doors: Array[LullBackOpener] = []


func _ready() -> void:
	remember()
	var wide := 0.74
	for i: int in 2:
		var high: float = [0.42, 0.62][i]
		var low: float = [0.86, 0.14][i]
		var inside := pivot(Vector3(0, low, 0))
		call("_ice" if i == 0 else "_supper", inside)
		inside.hide()
		var hinge := pivot(Vector3(-wide / 2.0 + 0.02, low, 0.281))
		var made := BowlingAssembly.new()
		made.rounded(Vector3(wide - 0.05, high, 0.045), 0.008, Vector3(wide / 2.0 - 0.02, high / 2.0, 0.022), OAK)
		made.rounded(Vector3(wide - 0.2, high - 0.15, 0.01), 0.004, Vector3(wide / 2.0 - 0.02, high / 2.0, 0.046), "#9a6c43 r0.5")
		for y: float in [0.07, high - 0.07]:
			made.rounded(Vector3(0.13, 0.03, 0.008), 0.003, Vector3(0.065, y, 0.05), PLATE)
		made.rounded(Vector3(0.05, 0.05, 0.02), 0.006, Vector3(wide - 0.1, high / 2.0, 0.054), PLATE)
		made.tube([Vector3(wide - 0.1, high / 2.0, 0.066), Vector3(wide - 0.19, high / 2.0, 0.072)], 0.007, PLATE, 8)
		put(made, hinge)
		var door := opener(["Open the ice door", "Open the icebox"][i], ["Close the ice door", "Close the icebox"][i], Vector3(wide - 0.05, high, 0.07), Vector3(wide / 2.0 - 0.02, high / 2.0, 0.03), hinge,
				func(t: float) -> void:
				hinge.rotation.y = -t * 1.9
				inside.visible = t > 0.01, ["fridge_open", "fridge_close"], 0.5)
		door.moved.connect(func(open: bool) -> void:
			for thing: Node in inside.find_children("*", "Interactable", true, false):
				(thing as Interactable).collision_layer = Interactable.LAYER if open else 0)
		door.moved.emit(false)
		_doors.append(door)


func _ice(on: Node3D) -> void:
	var made := BowlingAssembly.new()
	made.box(Vector3(0.64, 0.01, 0.46), Vector3(0, 0.01, 0.0), "#aab0ae r0.3 m0.8")
	made.rounded(Vector3(0.42, 0.24, 0.3), 0.02, Vector3(-0.02, 0.14, 0.0), "#cfe6ee r0.05 a0.7")
	put(made, on)
	look("Touch the ice", Vector3(0.5, 0.3, 0.36), Vector3(0, 0.16, 0.02), ["A whole block, square at the corners. It hasn’t started to melt."], on)


func _supper(on: Node3D) -> void:
	var made := BowlingAssembly.new()
	for y: float in [0.012, 0.3]:
		for n: int in 9:
			made.tube([Vector3(-0.3 + n * 0.075, y, -0.22), Vector3(-0.3 + n * 0.075, y, 0.24)], 0.003, PLATE, 5)
	for n: int in 3: # Soda, in a row.
		made.lathe([Vector2(0.026, 0), Vector2(0.028, 0.01), Vector2(0.028, 0.1), Vector2(0.012, 0.15), Vector2(0.012, 0.19), Vector2(0, 0.19)], Vector3(-0.24 + n * 0.07, 0.016, 0.1), ["#7a3a1a r0.08", "#3f7a5a r0.08", "#d9694f r0.08"][n], Vector3.ZERO, 14)
	made.lathe([Vector2(0.05, 0), Vector2(0.054, 0.01), Vector2(0.054, 0.15), Vector2(0.04, 0.17), Vector2(0.04, 0.19), Vector2(0, 0.19)], Vector3(0.22, 0.016, 0.05), "#f0ece0 r0.1", Vector3.ZERO, 18)
	made.rounded(Vector3(0.2, 0.06, 0.13), 0.012, Vector3(0.02, 0.05, 0.08), "#e3d8bc r0.8", Vector3(0, 9, 0))
	made.lathe([Vector2(0.06, 0), Vector2(0.11, 0.05), Vector2(0.105, 0.05), Vector2(0, 0.02)], Vector3(-0.16, 0.305, 0.06), "#2f5a6e r0.3", Vector3.ZERO, 22)
	made.ball(Vector3(0.18, 0.08, 0.18), Vector3(-0.16, 0.34, 0.06), "#c98a3a r0.6", Vector3.ZERO, 14)
	made.lathe([Vector2(0.1, 0), Vector2(0.13, 0.03), Vector2(0.125, 0.034), Vector2(0, 0.03)], Vector3(0.14, 0.305, 0.05), "#e6dabd r0.3", Vector3.ZERO, 26)
	made.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.12, 0), Vector2(0.1, 0.05), Vector2(0.03, 0.105)]), 0.05, Vector3(0.1, 0.365, 0.05), "#d9b06a r0.8", Vector3(-90, 0, 0))
	put(made, on)
	look("Read the names on the food", Vector3(0.62, 0.52, 0.4), Vector3(0, 0.28, 0.02), ["VANE: one apple. SMOKE: three sodas. PEARL: potato salad, “ASK FIRST.”", "HATCH: a wrapped bone, “for the cat, honest.”", "A slice of lemon pie, no name. The fork is on the plate, ready."], on)


func capture() -> Variant:
	return open_ones(_doors)


func restore(state: Variant) -> void:
	open_again(_doors, state)
