extends Prop
## A row of steel lockers, one for each of the staff and a spare. Each opens and
## has its owner's things in it, and some a paper.

const WIDE := 0.4
const TALL := 1.78
const DEEP := 0.44
const STEEL := "#a39c86 r0.45 m0.15"
const SHELF := 1.34
const PAPERS: Array[String] = ["HALASZ", "ROURKE", "SPARE"]

## Whose lockers, from left to right.
@export var owners: Array = ["TULL", "VAIL", "HALASZ", "OKAFOR"]

var open: Array = []

var _hinges: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _things: Array[Node3D] = []
var _fronts: Array[CollisionShape3D] = [] # Solid while shut.


func _ready() -> void:
	remember()
	var leaf := _make_door()
	for i: int in owners.size():
		var x := (i - (owners.size() - 1) / 2.0) * WIDE
		var hinge := pivot(Vector3(x - WIDE / 2.0 + 0.012, 0.1, DEEP))
		part(leaf, Vector3.ZERO, hinge)
		words(String(owners[i]), 0.026, Vector3(WIDE / 2.0 - 0.01, 1.52, 0.0135), LabFrontKit.INK, "sign", hinge).visibility_range_end = 9.0
		var shape := Vector3(WIDE - 0.03, TALL - 0.06, 0.05)
		_handles.append(handle("Open the locker", shape, Vector3(WIDE / 2.0 - 0.012, TALL / 2.0, 0.005), func(_player: Player) -> void: _swing(i, not open[i]), hinge))
		_hinges.append(hinge)
		open.append(false)
		Blocks.add_shape(self, "Front%d" % i, Vector3(WIDE - 0.02, TALL, DEEP - 0.04), Vector3(x, 0.1 + TALL / 2.0, DEEP / 2.0))
		_fronts.append(get_node("Front%d" % i) as CollisionShape3D)
		var inside := pivot(Vector3(x, 0.12, DEEP / 2.0))
		inside.hide() # Nothing is drawn behind a shut door.
		_fill(String(owners[i]), inside)
		_things.append(inside)
		if String(owners[i]) not in PAPERS:
			continue
		var paper := Document.new()
		paper.name = "Note%d" % i
		paper.text = "lab_front/locker_" + String(owners[i]).to_lower()
		paper.lying = false
		paper.position = Vector3(x + 0.03, 0.12 + 0.96, 0.034)
		add_child(paper)
		_papers_awake(paper, false)


func capture() -> Variant:
	return open


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), _hinges.size()):
		_swing(i, bool(state[i]), true)


func _papers_awake(paper: Document, now: bool) -> void:
	paper.visible = now
	paper.collision_layer = Interactable.LAYER if now else 0


func _swing(i: int, now: bool, instant := false) -> void:
	open[i] = now
	_handles[i].prompt = "Close the locker" if now else "Open the locker"
	_fronts[i].set_deferred(&"disabled", now)
	if now:
		_things[i].show()
	if has_node("Note%d" % i):
		_papers_awake(get_node("Note%d" % i) as Document, now)
	var goal := -1.75 if now else 0.0
	if instant:
		_hinges[i].rotation.y = goal
		_things[i].visible = now
		return
	sound("lab_front_locker", _hinges[i].position + Vector3.UP, -8.0, 1.1 if now else 0.95)
	var move := create_tween()
	move.tween_property(_hinges[i], "rotation:y", goal, 0.45).set_trans(Tween.TRANS_SINE)
	move.tween_callback(func() -> void: _things[i].visible = open[i])


func _make_door() -> ArrayMesh:
	var made: Array = [[LabFrontKit.soft(Vector3(WIDE - 0.024, TALL - 0.04, 0.02), 0.004, STEEL), LabFrontKit.at(WIDE / 2.0 - 0.012, TALL / 2.0, 0)]]
	for low: float in [1.6, 0.16]:
		for i: int in 5:
			made.append([Blocks.box_mesh(Vector3(0.2, 0.008, 0.005), "#3f3d36 r0.8"), LabFrontKit.at(WIDE / 2.0 - 0.012, low + i * 0.022, 0.0095)])
	made.append([Blocks.box_mesh(Vector3(0.17, 0.04, 0.003), "#e4dfcd r0.6"), LabFrontKit.at(WIDE / 2.0 - 0.012, 1.52, 0.0115)])
	made.append([LabFrontKit.soft(Vector3(0.03, 0.13, 0.012), 0.004, "#b9bcbd r0.3 m0.9"), LabFrontKit.at(WIDE - 0.065, 0.92, 0.014)])
	made.append([LabFrontKit.soft(Vector3(0.014, 0.05, 0.024), 0.004, "#b9bcbd r0.3 m0.9"), LabFrontKit.at(WIDE - 0.065, 0.92, 0.026)])
	return LabFrontKit.join(made)


## Things on the shelf and the hook. The origin is the middle of the locker's floor.
func _fill(who: String, inside: Node3D) -> void:
	var made: Array = []
	var add := func(mesh: Mesh, at: Vector3, turn := Vector3.ZERO) -> void:
		made.append([mesh, LabFrontKit.at(at.x, at.y, at.z, turn)])
	var round := func(points: Array, paint: String, sides := 16) -> ArrayMesh:
		return Shapes.lathe(PackedVector2Array(points), Blocks.material(paint), sides)
	var shelf := SHELF - 0.1
	match who:
		"TULL": # A cap, and shoes polished for nobody.
			add.call(round.call([Vector2(0.085, 0), Vector2(0.09, 0.05), Vector2(0.13, 0.085), Vector2(0.125, 0.1), Vector2(0, 0.11)], "#5c5a3e r0.85", 20), Vector3(0, shelf, 0.0))
			add.call(round.call([Vector2(0.092, 0.012), Vector2(0.094, 0.03), Vector2(0.092, 0.04)], "#2a241c r0.4", 20), Vector3(0, shelf, 0.0))
			add.call(LabFrontKit.soft(Vector3(0.15, 0.006, 0.07), 0.003, "#1a1714 r0.25"), Vector3(0, shelf + 0.012, 0.1), Vector3(0.25, 0, 0))
			for side: float in [-1.0, 1.0]:
				_shoe(add, Vector3(side * 0.06, 0, 0.02), "#1c1512 r0.18")
		"VAIL": # Chalk, books and a slide rule.
			for i: int in 4:
				add.call(Blocks.box_mesh(Vector3(0.035, 0.22, 0.15), ["#6b3a32 r0.8", "#4f5b48 r0.8", "#3f4a5c r0.8", "#8a7a52 r0.8"][i]), Vector3(-0.12 + i * 0.04, shelf + 0.11, 0), Vector3(0, 0, 0.0 if i < 3 else -0.14))
			add.call(Blocks.box_mesh(Vector3(0.05, 0.012, 0.26), "#e6dfc9 r0.4"), Vector3(0.12, shelf + 0.006, 0.02), Vector3(0, 0.2, 0))
			add.call(Blocks.box_mesh(Vector3(0.02, 0.014, 0.1), "#c4a24c r0.4"), Vector3(0.12, shelf + 0.007, 0.0), Vector3(0, 0.2, 0))
			_coat(add, "#e6e2d4 r0.9")
		"HALASZ": # Headphones and a tuning fork.
			add.call(Shapes.tube(PackedVector3Array([Vector3(-0.08, 0.03, 0), Vector3(-0.075, 0.1, 0), Vector3(-0.03, 0.15, 0), Vector3(0.03, 0.15, 0), Vector3(0.075, 0.1, 0), Vector3(0.08, 0.03, 0)]), 0.005, Blocks.material("#b9bcbd r0.3 m0.9"), 8), Vector3(-0.03, shelf, 0.02))
			for side: float in [-1.0, 1.0]:
				add.call(Blocks.cylinder_mesh(Vector3(0.065, 0.028, 0.065), "#1a1a1b r0.6"), Vector3(-0.03 + side * 0.075, shelf + 0.035, 0.02), Vector3(0, 0, PI / 2.0))
			_coat(add, "#5a4a3a r0.95")
		"OKAFOR": # Slippers in four sizes, a folded blanket.
			for i: int in 4:
				for side: float in [-1.0, 1.0]:
					var big := 0.55 + i * 0.22
					add.call(LabFrontKit.soft(Vector3(0.07, 0.035, 0.18) * big, 0.012 * big, "#8a6a5c r0.95"), Vector3(-0.1 + (i % 2) * 0.17 + side * 0.038 * big, 0.018 * big + (i / 2) * 0.09, 0.05 - (i / 2) * 0.1), Vector3((i / 2) * 0.3, 0, 0))
			for i: int in 3:
				add.call(LabFrontKit.soft(Vector3(0.28, 0.05, 0.24), 0.02, ["#7f8a6e r1", "#8a9478 r1", "#7f8a6e r1"][i]), Vector3(0, shelf + 0.026 + i * 0.048, 0))
		"ROURKE": # A lunch pail and a wrench with red tape. He has the other one.
			add.call(LabFrontKit.soft(Vector3(0.24, 0.13, 0.15), 0.02, "#5b7387 r0.4 m0.4"), Vector3(0, shelf + 0.065, 0))
			add.call(Shapes.lathe(PackedVector2Array([Vector2(0.074, 0), Vector2(0.074, 0.05), Vector2(0.05, 0.075), Vector2(0, 0.085)]), Blocks.material("#5b7387 r0.4 m0.4"), 12, Vector2(1.6, 1.0)), Vector3(0, shelf + 0.125, 0))
			add.call(Blocks.box_mesh(Vector3(0.018, 0.26, 0.008), "#8d9092 r0.35 m0.9"), Vector3(0.1, 0.2, -0.17), Vector3(0, 0, 0.1))
			add.call(Blocks.box_mesh(Vector3(0.02, 0.07, 0.01), "#93463c r0.6"), Vector3(0.105, 0.14, -0.17), Vector3(0, 0, 0.1))
			_coat(add, "#5b7387 r0.95")
		"CRANE": # A cardigan and a tape measure.
			add.call(round.call([Vector2(0.035, 0), Vector2(0.04, 0.008), Vector2(0.04, 0.022), Vector2(0.035, 0.03), Vector2(0, 0.03)], "#b98a3a r0.6"), Vector3(0.06, shelf, 0.04))
			add.call(round.call([Vector2(0.13, 0), Vector2(0.125, 0.012), Vector2(0.07, 0.02), Vector2(0.066, 0.075), Vector2(0.05, 0.09), Vector2(0, 0.09)], "#7a6a55 r0.95", 20), Vector3(-0.05, shelf, -0.02))
			_coat(add, "#8f8a5c r1")
		"DELL": # A cook's hat, a pan and a book of soups.
			add.call(round.call([Vector2(0.075, 0), Vector2(0.075, 0.09), Vector2(0.105, 0.13), Vector2(0.1, 0.18), Vector2(0, 0.2)], "#efece2 r0.95", 14), Vector3(-0.05, shelf, 0))
			add.call(round.call([Vector2(0.0, 0), Vector2(0.09, 0), Vector2(0.1, 0.04), Vector2(0.092, 0.04), Vector2(0.085, 0.006), Vector2(0, 0.006)], "#3a3c3d r0.5 m0.6", 18), Vector3(0, 0.3, -0.13), Vector3(PI / 2.0 - 0.1, 0, 0))
			add.call(Blocks.box_mesh(Vector3(0.022, 0.2, 0.01), "#3a3c3d r0.5 m0.6"), Vector3(0, 0.48, -0.17))
			_shoe(add, Vector3(-0.06, 0, 0.02), "#4a3324 r0.5")
			_shoe(add, Vector3(0.06, 0, 0.02), "#4a3324 r0.5")
		_: # A towel, a toothbrush in a glass, and a key.
			add.call(LabFrontKit.soft(Vector3(0.26, 0.05, 0.2), 0.018, "#efe9d8 r1"), Vector3(-0.02, shelf + 0.025, -0.03))
			add.call(Blocks.box_mesh(Vector3(0.262, 0.052, 0.02), "#a81f6b r1"), Vector3(-0.02, shelf + 0.026, 0.04))
			add.call(round.call([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.03, 0.08), Vector2(0.027, 0.08), Vector2(0.024, 0.006), Vector2(0, 0.006)], "#c9d2cc r0.1 m0.3"), Vector3(0.13, shelf, 0.08))
			add.call(Blocks.box_mesh(Vector3(0.009, 0.15, 0.005), "#93463c r0.35"), Vector3(0.135, shelf + 0.085, 0.08), Vector3(0, 0, -0.16))
			add.call(Shapes.tube(PackedVector3Array([Vector3(0, 0.02, 0), Vector3(0.014, 0.006, 0), Vector3(0, -0.008, 0), Vector3(-0.014, 0.006, 0), Vector3(0, 0.02, 0)]), 0.003, Blocks.material("brass"), 6), Vector3(-0.06, 1.16, -0.02))
			add.call(Blocks.box_mesh(Vector3(0.006, 0.06, 0.004), "brass"), Vector3(-0.06, 1.12, -0.02))
			add.call(Blocks.box_mesh(Vector3(0.016, 0.012, 0.003), "brass"), Vector3(-0.053, 1.098, -0.02))
	part(LabFrontKit.join(made), Vector3.ZERO, inside)


func _shoe(add: Callable, at: Vector3, paint: String) -> void:
	add.call(LabFrontKit.soft(Vector3(0.085, 0.05, 0.26), 0.022, paint), at + Vector3(0, 0.03, 0.02))
	add.call(LabFrontKit.soft(Vector3(0.08, 0.075, 0.12), 0.025, paint), at + Vector3(0, 0.065, -0.05))


## A coat hung on the hook at the back.
func _coat(add: Callable, paint: String) -> void:
	add.call(Shapes.lathe(PackedVector2Array([Vector2(0.15, 0), Vector2(0.15, 0.3), Vector2(0.14, 0.62), Vector2(0.09, 0.72), Vector2(0.03, 0.76)]), Blocks.material(paint), 14, Vector2(1.0, 0.42)), Vector3(0, 0.38, -0.12))
	for side: float in [-1.0, 1.0]:
		add.call(Shapes.tube(PackedVector3Array([Vector3(side * 0.1, 1.05, -0.12), Vector3(side * 0.15, 0.9, -0.1), Vector3(side * 0.16, 0.55, -0.08)]), 0.032, Blocks.material(paint), 8), Vector3.ZERO)
