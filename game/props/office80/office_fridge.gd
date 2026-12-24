extends "res://game/props/hinged.gd"
## The break room fridge. Everyone's lunch is still in it, labeled.

const SHELVES: Array[float] = [0.33, 0.6, 0.86]

var _light: OmniLight3D
var _bulb: MeshInstance3D
var _sandwich: Node3D
var _pie: Node3D
var _cans: Array[MeshInstance3D] = []
var _inside: Array[Interactable] = []


func _ready() -> void:
	door = Vector3(0.56, 1.08, 0.05)
	at = Vector3(0, 0.64, 0.275)
	material = "#b98c30 r0.3"
	title = "the fridge"
	angle = 118.0
	super()
	_light = lamp(Vector3(0, 1.08, 0.12), Color("fff0d0"), 0.0, 1.1)
	_bulb = ball(0.022, Vector3(0, 1.12, 0.0), "#fff4d8 g2.0")
	_dress_door()
	_stock()
	loop("loop_freezer", Vector3(0, 0.2, 0), -24.0, 6.0).autoplay = true
	_lit()


func _swing(now: bool, instant := false) -> void:
	super(now, instant)
	if _light != null:
		_lit()


func _lit() -> void:
	_light.light_energy = 0.7 if is_open else 0.0
	_light.visible = is_open
	_bulb.visible = is_open
	for thing: Interactable in _inside:
		if is_instance_valid(thing):
			thing.collision_layer = Interactable.LAYER if is_open else 0


func _dress_door() -> void:
	var middle := Vector3(door.x / 2.0, 0, 0) # The hinge is on the left.
	var back := middle + Vector3(0, 0, -door.z / 2.0)
	var parts: Array = [
		[Blocks.rounded_mesh(Vector3(0.5, 1.0, 0.02), 0.006, "#ece8dc r0.4"), Office80Breaks.at(back.x, 0, back.z - 0.008)],
		[Blocks.rounded_mesh(Vector3(0.13, 0.03, 0.006), 0.002, "chrome"), Office80Breaks.at(middle.x - 0.17, 0.46, door.z / 2.0 + 0.003)],
		[Blocks.box_mesh(Vector3(0.558, 0.004, 0.004), "#8a6420 r0.4"), Office80Breaks.at(middle.x, 0.31, door.z / 2.0 + 0.001)]]
	for y: float in [-0.36, 0.02]: # Racks in the door.
		parts.append([Blocks.rounded_mesh(Vector3(0.46, 0.05, 0.008), 0.003, "#d8d4c8 r0.4"), Office80Breaks.at(back.x, y + 0.035, back.z - 0.082)])
		parts.append([Blocks.box_mesh(Vector3(0.46, 0.006, 0.075), "#d8d4c8 r0.4"), Office80Breaks.at(back.x, y, back.z - 0.05)])
	var bottles: Array[Array] = [[-0.15, -0.357, "#d8b020 r0.4", "#f0e8d0 r0.4"], [-0.07, -0.357, "#a82018 r0.35", "#f0f0ea r0.4"], [0.09, -0.357, "#3a5a28 r0.2", "#c8a030 r0.4"], [0.0, 0.023, "#f0ece0 r0.3", "#2060a0 r0.4"], [0.12, 0.023, "#6a3a18 r0.2", "#e8d8a8 r0.5"]]
	for bottle: Array in bottles:
		parts.append([Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.028, 0.01), Vector2(0.028, 0.09), Vector2(0.012, 0.13), Vector2(0.012, 0.142)]), Blocks.material(bottle[2]), 14), Office80Breaks.at(back.x + bottle[0], bottle[1], back.z - 0.045)])
		parts.append([Shapes.lathe(PackedVector2Array([Vector2(0.014, 0.0), Vector2(0.014, 0.018), Vector2(0, 0.02)]), Blocks.material(bottle[3]), 12), Office80Breaks.at(back.x + bottle[0], bottle[1] + 0.138, back.z - 0.045)])
	var magnets: Array[Array] = [[-0.09, 0.2, "#c02820 r0.3"], [0.06, 0.24, "#2f6a66 r0.3"], [0.11, 0.16, "#e0b020 r0.3"]]
	for magnet: Array in magnets:
		parts.append([Blocks.cylinder_mesh(Vector3(0.022, 0.008, 0.022), magnet[2]), Office80Breaks.at(middle.x + magnet[0], magnet[1], door.z / 2.0 + 0.006, Vector3(PI / 2.0, 0, 0))])
	part(Office80Breaks.join(parts), Vector3.ZERO, _hinge)
	Office80Pinned.add(_hinge, "office80_breaks/fridge_rules", middle + Vector3(-0.09, 0.145, door.z / 2.0 + 0.032), 0.03)


func _stock() -> void:
	var low := SHELVES[0]
	var mid := SHELVES[1]
	var high := SHELVES[2]
	# Mr. Brandt's bag, and grapes he has counted.
	var bag := part(Office80Breaks.wrapper(Vector3(0.13, 0.19, 0.1), Rect2(), Blocks.material("#b08a58 r0.95"), 1.0, true, 0.2), Vector3(-0.15, high, 0.08))
	bag.rotation.y = 0.15
	_label("lunch_brandt", Vector3(-0.15, high + 0.08, 0.15), 0.05)
	var tin: Array = [[Blocks.rounded_mesh(Vector3(0.19, 0.1, 0.12), 0.02, "#5a6e50 r0.35 m0.3"), Office80Breaks.at(0, 0.05, 0)],
		[Blocks.box_mesh(Vector3(0.192, 0.003, 0.122), "#3a4634 r0.5"), Office80Breaks.at(0, 0.07, 0)],
		[Shapes.tube(PackedVector3Array([Vector3(-0.04, 0.1, 0), Vector3(-0.035, 0.12, 0), Vector3(0.035, 0.12, 0), Vector3(0.04, 0.1, 0)]), 0.005, Blocks.material("chrome")), Transform3D.IDENTITY]]
	part(Office80Breaks.join(tin), Vector3(0.12, high, 0.05))
	_label("lunch_walt", Vector3(0.12, high + 0.04, 0.128), -0.03)
	part(Office80Breaks.join([[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.075, 0.075)]), Blocks.material("#e08030 r0.4")), Transform3D.IDENTITY],
		[Shapes.lathe(PackedVector2Array([Vector2(0.079, 0.072), Vector2(0.079, 0.084), Vector2(0.07, 0.088), Vector2(0, 0.086)]), Blocks.material("#f0e4c8 r0.4")), Transform3D.IDENTITY]]), Vector3(-0.16, mid, 0.06))
	_label("lunch_dolores", Vector3(-0.16, mid + 0.03, 0.15), -0.04)
	var flask: Array = [[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.042, 0), Vector2(0.042, 0.16), Vector2(0.036, 0.17)]), Blocks.material("#2a3a68 r0.3 m0.2")), Transform3D.IDENTITY],
		[Shapes.lathe(PackedVector2Array([Vector2(0.037, 0.165), Vector2(0.034, 0.215), Vector2(0, 0.217)]), Blocks.material("#c8c4b8 r0.3")), Transform3D.IDENTITY]]
	part(Office80Breaks.join(flask), Vector3(-0.01, mid, 0.03))
	_label("lunch_ines", Vector3(-0.005, mid + 0.055, 0.095), 0.05)
	part(Office80Breaks.join([[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.028, 0), Vector2(0.036, 0.075), Vector2(0.038, 0.078), Vector2(0, 0.079)]), Blocks.material("#f0b8c0 r0.4")), Transform3D.IDENTITY]]), Vector3(0.18, mid, 0.05))
	_label("lunch_marjorie", Vector3(0.17, mid + 0.032, 0.115), 0.03)
	# Gene's sandwich, up for grabs.
	_sandwich = pivot(Vector3(-0.15, low, 0.07))
	var paper: Array = [[Blocks.box_mesh(Vector3(0.17, 0.002, 0.16), "#f0ece0 r0.7"), Office80Breaks.at(0, 0.002, 0, Vector3(0, 0.2, 0))]]
	part(Office80Breaks.join(paper), _sandwich.position)
	var lunch := Office80Food.sandwich()
	_sandwich.add_child(lunch)
	lunch.position.y = 0.004
	_inside.append(handle("Take Gene's sandwich", Vector3(0.14, 0.07, 0.12), Vector3(0, 0.03, 0), func(player: Player) -> void:
		_sandwich.queue_free()
		Hands.of(player).take(Office80Food.sandwich()), _sandwich))
	_label("lunch_gene", Vector3(-0.15, low + 0.03, 0.16), 0.02)
	# Ivy's box.
	_pie = pivot(Vector3(0.05, low, 0.05))
	part(Office80Breaks.join([[Blocks.box_mesh(Vector3(0.15, 0.07, 0.15), "#f6f4ee r0.8"), Office80Breaks.at(0, 0.035, 0)],
		[Blocks.box_mesh(Vector3(0.152, 0.072, 0.004), "#c02820 r0.8"), Office80Breaks.at(0, 0.036, 0)], [Blocks.box_mesh(Vector3(0.004, 0.072, 0.152), "#c02820 r0.8"), Office80Breaks.at(0, 0.036, 0)],
		[Shapes.tube(Office80Breaks.curve([Vector3(0, 0.073, 0), Vector3(0.03, 0.085, 0.01), Vector3(0.025, 0.074, 0.02), Vector3(0, 0.073, 0), Vector3(-0.03, 0.085, -0.01), Vector3(-0.025, 0.074, -0.02), Vector3(0, 0.073, 0)]), 0.0015, Blocks.material("#c02820 r0.8"), 5), Transform3D.IDENTITY]]), Vector3.ZERO, _pie)
	_inside.append(handle("Open the white box", Vector3(0.15, 0.08, 0.1), Vector3(0, 0.05, -0.02), func(player: Player) -> void:
		_pie.queue_free()
		sound("page", _pie.position, -8.0, 0.8)
		fact("office80_ivy_pie")
		Captions.say(self, "A slice of pie, and one fork.")
		Hands.of(player).take(Office80Food.pie()), _pie))
	_label("lunch_ivy", Vector3(0.05, low + 0.031, 0.142), -0.02)
	for i: int in 4:
		_cans.append(part(Office80Food.can_mesh(), Vector3(0.175 + (i % 2) * 0.05 * 0.0, low, 0.13 - i * 0.069)))
	_inside.append(handle("Take a Comet Cola", Vector3(0.08, 0.14, 0.08), Vector3(0.18, low + 0.06, 0.13), _take_can))


func _take_can(player: Player) -> void:
	if _cans.is_empty():
		Captions.say(self, "That was the last one.")
		return
	_cans.pop_back().queue_free()
	sound("office80_ceramic", Vector3(0.18, 0.4, 0.1), -14.0, 1.4)
	Hands.of(player).take(Office80Food.soda())


func _label(id: String, spot: Vector3, turn: float) -> void:
	_inside.append(Office80Pinned.add(self, "office80_breaks/" + id, spot, turn))
