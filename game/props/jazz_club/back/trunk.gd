class_name LullBackTrunk
extends LullBackProp
## A wardrobe trunk, standing on end. It opens like a cupboard: dresses for the road on the
## left, drawers on the right, and labels from everywhere outside.

const HINGE := 0.3 # How far behind the origin the halves are joined.
const HALF := Vector3(0.54, 1.18, 0.3) # One half, shut.
const SKIN := "#6a3f28 r0.55"
const TRIM := "#b8924e r0.32 m0.9"
const LINING := "#c98f78 r0.95"
const FINDS: Array[String] = [
	"Two hats.",
	"Road maps of the Middle West.",
	"Sixteen hotel keys.",
	"Bundles of letters from home.",
]
const LABELS: Array[Array] = [["HOTEL EVENHOLM", "#d9694f r0.7"], ["KANSAS CITY", "#2f5a6e r0.7"], ["ST. LOUIS", "#e6dabd r0.8"], ["CHICAGO", "#c9a24a r0.7"], ["DETROIT", "#3f5a48 r0.7"], ["OMAHA", "#e6dabd r0.8"], ["PIER 9", "#18203f r0.7"], ["TULSA", "#e9dfc4 r0.9"]]

var _halves: Array[Node3D] = []
var _open: Array[LullBackOpener] = []
var _inside: Array[Node3D] = [] # Not drawn while it is shut.


func _ready() -> void:
	remember()
	# Two halves that meet edge to edge. Each swings out from a hinge at the back middle.
	for i: int in 2:
		var side := i * 2.0 - 1.0
		var half := pivot(Vector3(0, 0.03, -HINGE))
		_halves.append(half)
		var shell := pivot(Vector3(side * HALF.z / 2.0, 0, HALF.x / 2.0), half)
		shell.name = "Shell"
		_shell(shell, side)
		await FloorManager.breathe(self)
	_open.append(opener("Open the trunk", "Close the trunk", Vector3(0.62, HALF.y, 0.12), Vector3(0, HALF.y / 2.0, HALF.x - HINGE), self, func(t: float) -> void:
		for i: int in 2:
			var side := i * 2.0 - 1.0
			_halves[i].rotation.y = side * t * 1.35, ["hotel_slide", "office80_cabinet_latch"], 0.9))
	for i: int in 4:
		_drawer(i)
	_open[0].moved.connect(_reach)
	_reach(false)


func _draw_inside(open: bool) -> void:
	if not open:
		await after(1.0)
	for thing: Node3D in _inside:
		thing.visible = _open[0].is_open


## Shut, only the lid is in reach. Open, the handle moves to a side and the drawers count.
func _reach(open: bool) -> void:
	_draw_inside(open)
	var shape := _open[0].get_child(0) as CollisionShape3D
	(shape.shape as BoxShape3D).size = Vector3(0.62, HALF.y, 0.12) if not open else Vector3(0.7, 0.1, 0.26)
	shape.position = Vector3.ZERO if not open else Vector3(0, HALF.y / 2.0 + 0.05, -HALF.x - 0.16)
	for i: int in range(1, _open.size()):
		_open[i].collision_layer = Interactable.LAYER if open else 0


## A half stands on end: its open face looks toward the other half (X), its width runs along Z.
func _shell(on: Node3D, side: float) -> void:
	var made := BowlingAssembly.new()
	var deep := HALF.z
	var wide := HALF.x
	made.box(Vector3(0.012, HALF.y, wide), Vector3(side * (deep / 2.0 - 0.006), HALF.y / 2.0, 0), SKIN)
	made.box(Vector3(0.002, HALF.y - 0.03, wide - 0.03), Vector3(side * (deep / 2.0 - 0.014), HALF.y / 2.0, 0), LINING)
	for z: float in [-1.0, 1.0]:
		made.box(Vector3(deep, HALF.y, 0.012), Vector3(0, HALF.y / 2.0, z * (wide / 2.0 - 0.006)), SKIN)
		made.box(Vector3(deep - 0.02, HALF.y - 0.03, 0.002), Vector3(0, HALF.y / 2.0, z * (wide / 2.0 - 0.014)), LINING)
	for y: float in [0.006, HALF.y - 0.006]:
		made.box(Vector3(deep, 0.012, wide), Vector3(0, y, 0), SKIN)
	for y: float in [0.012, HALF.y / 2.0, HALF.y - 0.012]: # Brass along the edges, and rivets.
		for z: float in [-1.0, 1.0]:
			made.rounded(Vector3(0.03, 0.03, 0.03), 0.006, Vector3(side * (deep / 2.0 - 0.01), y, z * (wide / 2.0 - 0.01)), TRIM)
	for y: float in [0.3, 0.88]:
		made.box(Vector3(0.006, 0.035, wide + 0.004), Vector3(side * (deep / 2.0), y, 0), "#3a2418 r0.6")
		made.box(Vector3(deep, 0.035, 0.004), Vector3(0, y, wide / 2.0), "#3a2418 r0.6")
		for z: int in 5:
			made.ball(Vector3(0.008, 0.012, 0.012), Vector3(side * (deep / 2.0 + 0.003), y, -0.22 + z * 0.11), TRIM, Vector3.ZERO, 6)
	for y: float in [0.16, 0.59, 1.0]:
		made.rounded(Vector3(0.05, 0.06, 0.012), 0.004, Vector3(-side * (deep / 2.0 - 0.03), y, wide / 2.0 + 0.004), TRIM)
	for i: int in 4: # Where it has been.
		var label: Array = LABELS[i + (4 if side > 0 else 0)]
		var at := Vector3([0.03, -0.03, 0.02, -0.01][i], [0.2, 0.43, 0.68, 1.02][i], wide / 2.0 + 0.0025)
		made.box(Vector3([0.15, 0.12, 0.13, 0.11][i], [0.07, 0.09, 0.06, 0.08][i], 0.0015), at, label[1], Vector3(0, 0, [8, -11, 4, -6][i]))
		var mark := words(String(label[0]), 0.02, at + Vector3(0, 0, 0.0014), Color("17151a") if String(label[1]) in ["#e6dabd r0.8", "#c9a24a r0.7", "#e9dfc4 r0.9"] else Color("f0e8d0"), "deco", on)
		mark.rotation.z = deg_to_rad([8, -11, 4, -6][i])
	if side < 0: # Dresses, on short hangers.
		made.tube([Vector3(0.02, HALF.y - 0.1, -0.23), Vector3(0.02, HALF.y - 0.1, 0.23)], 0.008, TRIM, 8)
	else:
		for i: int in 5:
			made.box(Vector3(deep - 0.03, 0.012, wide - 0.03), Vector3(0, 0.03 + i * 0.27, 0), LINING)
	put(made, on)
	if side < 0:
		var paints: Array[String] = ["#b56a42 r0.4 m0.4", "#3f5a48 r0.85", "#e6c9c0 r0.8", "#18203f r0.8", "#7a2430 r0.8"]
		for i: int in paints.size():
			_inside.append(part(LullBackCloth.skirt([Vector2(0.105, -0.92), Vector2(0.095, -0.6), Vector2(0.08, -0.4), Vector2(0.1, -0.16), Vector2(0.03, -0.02)], Vector2(1.05, 0.42), 6, 0.2, Blocks.material(paints[i])), Vector3(0.02, HALF.y - 0.1, -0.18 + i * 0.09), on))
		look("Look through the dresses", Vector3(0.24, 0.9, 0.46), Vector3(0.02, 0.62, 0), ["Five dresses for the road."], on, "tv_makeup_hanger")


func _drawer(i: int) -> void:
	var shell := _halves[1].get_node(^"Shell") as Node3D
	var home := Vector3(-0.02, 0.17 + i * 0.27, 0)
	var slide := pivot(home, shell)
	var made := BowlingAssembly.new()
	made.box(Vector3(0.012, 0.24, 0.49), Vector3(-0.12, 0, 0), "#d8a893 r0.9")
	made.box(Vector3(0.24, 0.008, 0.48), Vector3(0, -0.11, 0), "#a5735e r0.9")
	for z: float in [-1.0, 1.0]:
		made.box(Vector3(0.24, 0.15, 0.008), Vector3(0, -0.035, z * 0.24), "#a5735e r0.9")
	made.rounded(Vector3(0.014, 0.012, 0.1), 0.005, Vector3(-0.133, 0, 0), TRIM)
	match i:
		0:
			made.lathe([Vector2(0.11, 0), Vector2(0.112, 0.005), Vector2(0.07, 0.012), Vector2(0.066, 0.06), Vector2(0, 0.07)], Vector3(0, -0.105, 0.09), "#7a2430 r0.95", Vector3.ZERO, 18)
			made.lathe([Vector2(0.09, 0), Vector2(0.092, 0.005), Vector2(0.06, 0.012), Vector2(0.05, 0.05), Vector2(0, 0.055)], Vector3(0.01, -0.105, -0.12), "#18203f r0.95", Vector3.ZERO, 18)
		1:
			for n: int in 5:
				made.box(Vector3(0.1, 0.008, 0.2), Vector3(-0.02 + 0.01 * (n % 2), -0.102 + n * 0.009, -0.05 + n * 0.02), ["#b9c4b0 r0.9", "#e6dabd r0.9"][n % 2], Vector3(0, n * 7, 0))
		2:
			for n: int in 16:
				var at := Vector3(-0.07 + 0.045 * (n % 4), -0.1 + 0.004 * (n % 3), -0.17 + 0.1 * floorf(n / 4.0))
				made.tube([at, at + Vector3(0.012, 0, 0.045)], 0.0025, TRIM, 4)
				made.rounded(Vector3(0.022, 0.006, 0.05), 0.002, at + Vector3(-0.006, 0.002, -0.03), ["#d9694f r0.6", "#e6dabd r0.6", "#2f5a6e r0.6"][n % 3], Vector3(0, n * 37, 0))
		3:
			for n: int in 6:
				made.box(Vector3(0.11, 0.01, 0.15), Vector3(0, -0.1 + n * 0.0102, -0.1 + 0.2 * (n % 2)), "#e9dfc4 r0.9", Vector3(0, n * 5 - 12, 0))
	_inside.append(put(made, slide))
	var pull := opener("Open the drawer", "Close the drawer", Vector3(0.06, 0.24, 0.48), Vector3(-0.12, 0, 0), slide, func(t: float) -> void: slide.position.x = home.x - t * 0.19, ["hotel_slide", "hotel_slide"])
	pull.used.connect(func(_player: Player) -> void:
		if pull.is_open:
			say(FINDS[i]))
	_open.append(pull)


func capture() -> Variant:
	return open_ones(_open)


func restore(state: Variant) -> void:
	open_again(_open, state)
