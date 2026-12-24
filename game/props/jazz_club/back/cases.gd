extends LullBackProp
## Instrument cases on the floor by the wall. The lids open. Not all of them hold what they
## are shaped like.

## Each: center on the floor, size, paint, lining, title.
const CASES: Array[Array] = [
	[Vector3(-0.62, 0, 0), Vector3(0.62, 0.2, 0.28), "#23201f r0.75", "#5e2433 r0.95", "trumpet case"],
	[Vector3(0.18, 0, 0.0), Vector3(0.8, 0.22, 0.32), "#4a2f1f r0.6", "#c79a4a r0.95", "tenor case"],
	[Vector3(0.18, 0.225, -0.02), Vector3(0.44, 0.12, 0.2), "#18203f r0.6", "#d9694f r0.95", "clarinet case"],
]
const BRASS := "#c79a4a r0.24 m0.95"

var _lids: Array[LullBackOpener] = []


func _ready() -> void:
	remember()
	for i: int in CASES.size():
		_build(i)
		await FloorManager.breathe(self)


func _build(i: int) -> void:
	var at: Vector3 = CASES[i][0]
	var size: Vector3 = CASES[i][1]
	var paint: String = CASES[i][2]
	var low := size.y * 0.58
	var made := BowlingAssembly.new()
	made.box(Vector3(size.x, 0.012, size.z), at + Vector3(0, 0.008, 0), paint)
	for side: float in [-1.0, 1.0]:
		made.box(Vector3(size.x, low, 0.012), at + Vector3(0, low / 2.0, side * (size.z / 2.0 - 0.006)), paint)
		made.box(Vector3(0.012, low, size.z), at + Vector3(side * (size.x / 2.0 - 0.006), low / 2.0, 0), paint)
		for y: float in [0.012, low - 0.01]:
			made.rounded(Vector3(0.03, 0.03, 0.03), 0.008, at + Vector3(side * (size.x / 2.0 - 0.012), y, size.z / 2.0 - 0.012), "#b8924e r0.32 m0.9")
	made.box(Vector3(size.x - 0.03, 0.02, size.z - 0.03), at + Vector3(0, low - 0.045, 0), CASES[i][3])
	made.tube([at + Vector3(-0.06, low - 0.03, size.z / 2.0), at + Vector3(-0.05, low - 0.045, size.z / 2.0 + 0.03), at + Vector3(0.05, low - 0.045, size.z / 2.0 + 0.03), at + Vector3(0.06, low - 0.03, size.z / 2.0)], 0.008, "#1a1512 r0.6", 8)
	for side: float in [-1.0, 1.0]:
		made.rounded(Vector3(0.034, 0.03, 0.01), 0.003, at + Vector3(side * size.x * 0.32, low - 0.016, size.z / 2.0 + 0.004), "#c9c8c4 r0.25 m1")
	_fill(made, i, at + Vector3(0, low - 0.03, 0))
	put(made)
	var hinge := pivot(at + Vector3(0, low, -size.z / 2.0))
	var lid := BowlingAssembly.new()
	var high := size.y - low
	lid.rounded(Vector3(size.x, 0.014, size.z), 0.005, Vector3(0, high - 0.007, size.z / 2.0), paint)
	lid.box(Vector3(size.x - 0.03, 0.004, size.z - 0.03), Vector3(0, high - 0.017, size.z / 2.0), CASES[i][3])
	for side: float in [-1.0, 1.0]:
		lid.box(Vector3(size.x, high, 0.012), Vector3(0, high / 2.0, size.z / 2.0 + side * (size.z / 2.0 - 0.006)), paint)
		lid.box(Vector3(0.012, high, size.z), Vector3(side * (size.x / 2.0 - 0.006), high / 2.0, size.z / 2.0), paint)
	if i == 1: # Where it has been.
		for n: int in 4:
			lid.rounded(Vector3([0.11, 0.09, 0.12, 0.08][n], 0.001, [0.07, 0.09, 0.05, 0.06][n]), 0.0004, Vector3([-0.24, -0.02, 0.2, 0.31][n], high + 0.0006, [0.1, 0.22, 0.12, 0.23][n]), ["#d9694f r0.7", "#e6dabd r0.8", "#2f5a6e r0.7", "#c9a24a r0.7"][n], Vector3(0, [12, -20, 5, 30][n], 0))
	put(lid, hinge)
	if i == 1:
		for label: Array in [["ST. LOUIS", Vector3(-0.24, high + 0.0016, 0.1), 12], ["K.C.", Vector3(-0.02, high + 0.0016, 0.22), -20], ["CHICAGO", Vector3(0.2, high + 0.0016, 0.12), 5]]:
			var mark := words(String(label[0]), 0.02, label[1], Color("1a1512"), "deco", hinge)
			mark.rotation = Vector3(-PI / 2.0, deg_to_rad(float(label[2])), 0)
	_lids.append(opener("Open the " + String(CASES[i][4]), "Close the " + String(CASES[i][4]), Vector3(size.x, high + 0.06, size.z), Vector3(0, high / 2.0, size.z / 2.0), hinge,
			func(t: float) -> void: hinge.rotation.x = -t * 1.8, ["office80_cabinet_latch", "office80_cabinet_latch"], 0.5))
	var inside := look(["Look at the trumpet’s bed", "Look at the tenor", "Look inside"][i], Vector3(size.x - 0.06, 0.05, size.z - 0.06), at + Vector3(0, low - 0.02, 0),
			[["The shape of a trumpet, in plum velvet. The trumpet is on the bench."], ["A tenor saxophone in three pieces, like a man asleep on a train.", "The mouthpiece is warm."], ["No clarinet. Postcards, all from here, all to here.", "“Wish you were in the next room. —I.”"]][i])
	inside.collision_layer = 0
	_lids[i].moved.connect(func(open: bool) -> void: inside.collision_layer = Interactable.LAYER if open else 0)


func _fill(made: BowlingAssembly, i: int, at: Vector3) -> void:
	match i:
		0: # Only the place where it goes.
			made.rounded(Vector3(0.46, 0.006, 0.05), 0.002, at + Vector3(-0.02, 0.0, -0.03), "#3f1822 r1")
			made.rounded(Vector3(0.09, 0.006, 0.1), 0.002, at + Vector3(0.0, 0.0, -0.02), "#3f1822 r1")
			made.cylinder(0.062, 0.006, at + Vector3(0.22, 0, -0.03), "#3f1822 r1", Vector3.ZERO, 24)
			made.lathe([Vector2(0.013, 0), Vector2(0.009, 0.02), Vector2(0.005, 0.03), Vector2(0.0055, 0.07)], at + Vector3(-0.2, 0.008, 0.08), "#d6d6d2 r0.18 m1", Vector3(0, 0, -90), 14)
		1:
			made.lathe([Vector2(0.016, -0.3), Vector2(0.028, -0.05), Vector2(0.036, 0.1), Vector2(0.036, 0.11)], at + Vector3(0.03, 0.03, -0.04), BRASS, Vector3(0, 0, -90), 18)
			made.tube([at + Vector3(0.14, 0.03, -0.04), at + Vector3(0.2, 0.03, -0.03), at + Vector3(0.22, 0.03, 0.03), at + Vector3(0.18, 0.03, 0.07)], 0.036, BRASS, 14)
			made.lathe([Vector2(0.036, 0), Vector2(0.044, 0.08), Vector2(0.066, 0.15), Vector2(0.07, 0.152), Vector2(0.062, 0.148), Vector2(0.03, 0.06), Vector2(0, 0.05)], at + Vector3(0.19, 0.04, 0.07), BRASS, Vector3(0, 0, 84), 22)
			for n: int in 7:
				made.cylinder(0.014 + 0.002 * (n % 3), 0.006, at + Vector3(-0.2 + n * 0.055, 0.062, -0.035), "#e0c078 r0.2 m0.95", Vector3.ZERO, 14)
			made.tube([at + Vector3(-0.26, 0.058, -0.065), at + Vector3(0.14, 0.066, -0.075)], 0.003, "#e0c078 r0.2 m0.95", 6)
			made.tube([at + Vector3(-0.3, 0.02, 0.09), at + Vector3(-0.24, 0.03, 0.1), at + Vector3(-0.16, 0.02, 0.09)], 0.012, BRASS, 10)
			made.lathe([Vector2(0.009, 0), Vector2(0.013, 0.05), Vector2(0.008, 0.09)], at + Vector3(-0.1, 0.015, 0.1), "#111013 r0.15", Vector3(0, 0, -90), 14)
		2:
			for n: int in 5:
				made.box(Vector3(0.14, 0.002, 0.09), at + Vector3(-0.08 + n * 0.035, 0.001 + n * 0.002, 0.01 * (n % 2)), ["#b9c4b0 r0.8", "#d9cfb4 r0.8", "#9fb0bc r0.8", "#d9c0a0 r0.8", "#e6dabd r0.8"][n], Vector3(0, n * 11 - 20, 0))


func capture() -> Variant:
	return open_ones(_lids)


func restore(state: Variant) -> void:
	open_again(_lids, state)
