class_name HotelDrawers
extends Prop
## Drawers that slide out of a desk or cabinet, with things in them. The body is
## the prop's boxes, left open at the front. They face +Z.

## The middle of each column, from left to right.
@export var columns: Array = [0.0]
@export var rows := 3
## Width and height of one front.
@export var front_size: Array = [0.44, 0.19]
@export var depth := 0.5
## Height of the middle of the top drawer.
@export var top := 0.6
## Where the fronts are, forward of the origin.
@export var face := 0.3
## What is in each drawer, down each column in turn: a document ("doc:file/id"),
## or "cards", "plates", "pens", "gloves", "buttons" or "keys".
@export var holds: Array = []
@export var titles: Array = []

var open_drawers: Array[int] = []

var front := Vector2.ZERO

var _slides: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	front = Vector2(front_size[0], front_size[1])
	for i: int in columns.size() * rows:
		_add_drawer(i)
		await FloorManager.breathe(self)
	for i: int in _slides.size():
		_slide(i, false, true)


func capture() -> Variant:
	return open_drawers


func restore(state: Variant) -> void:
	for i: Variant in (state as Array):
		if int(i) < _slides.size():
			_slide(int(i), true, true)


func _slide(i: int, out: bool, instant := false) -> void:
	open_drawers.erase(i)
	if out:
		open_drawers.append(i)
	_handles[i].prompt = "Close the drawer" if out else "Open the drawer"
	for inside: Node in _slides[i].get_children():
		if inside is Document:
			(inside as Document).enabled = out
	var z := face + (depth * 0.72 if out else 0.0)
	if instant:
		_slides[i].position.z = z
		return
	sound("hotel_slide", _slides[i].position, -12.0, randf_range(0.92, 1.08) * (1.0 if out else 1.12))
	create_tween().tween_property(_slides[i], "position:z", z, 0.45).set_trans(Tween.TRANS_SINE)


func _add_drawer(i: int) -> void:
	var at := Vector3(float(columns[i / rows]), top - (i % rows) * (front.y + 0.012), face)
	var slide := pivot(at)
	_slides.append(slide)
	var wide := front.x - 0.05
	var tall := front.y - 0.05
	rounded(Vector3(front.x, front.y, 0.02), 0.006, Vector3(0, 0, 0.01), "hotel_walnut", slide)
	box(Vector3(front.x - 0.05, front.y - 0.05, 0.002), Vector3(0, 0, 0.0205), "hotel_gold", slide)
	box(Vector3(front.x - 0.058, front.y - 0.058, 0.002), Vector3(0, 0, 0.0212), "hotel_walnut", slide)
	rounded(Vector3(minf(front.x * 0.3, 0.12), 0.014, 0.02), 0.006, Vector3(0, 0, 0.032), "hotel_brass", slide)
	box(Vector3(wide, 0.01, depth - 0.03), Vector3(0, -front.y / 2.0 + 0.02, -depth / 2.0), "#5b4230 r0.8", slide)
	box(Vector3(wide, tall, 0.01), Vector3(0, -0.01, -depth + 0.02), "#5b4230 r0.8", slide)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.01, tall, depth - 0.03), Vector3(side * wide / 2.0, -0.01, -depth / 2.0), "#5b4230 r0.8", slide)
	if i < titles.size() and not String(titles[i]).is_empty():
		box(Vector3(front.x * 0.42, 0.03, 0.002), Vector3(0, front.y * 0.28, 0.022), "#efe6cc r0.8", slide)
		words(titles[i], 0.019, Vector3(0, front.y * 0.28, 0.024), Color("25201a"), "typed", slide)
	_handles.append(handle("Open the drawer", Vector3(front.x, front.y, 0.05), Vector3(0, 0, 0.02),
			func(_player: Player) -> void: _slide(i, not open_drawers.has(i)), slide))
	if i < holds.size():
		_fill(slide, String(holds[i]), Vector3(0, -front.y / 2.0 + 0.028, -depth * 0.36))


func _fill(slide: Node3D, what: String, at: Vector3) -> void:
	if what.begins_with("doc:"):
		var paper := Document.new()
		paper.text = what.substr(4)
		paper.position = at + Vector3(0, 0.004, 0)
		paper.rotation.y = 0.12
		slide.add_child(paper)
		return
	match what:
		"cards":
			for j: int in 9:
				box(Vector3(front.x - 0.09, front.y * 0.55, 0.003), at + Vector3(0, front.y * 0.28, 0.1 - j * 0.028), "#e9dfc4 r0.9" if j % 4 else "#b8d0c8 r0.9", slide).rotation.x = -0.25
		"plates":
			for j: int in 6:
				var plate := pivot(at + Vector3((j % 2 - 0.5) * 0.17, 0.004 + j / 2 * 0.004, (j / 2 - 1) * 0.075), slide)
				plate.rotation.y = sin(j * 2.3) * 0.2
				rounded(Vector3(0.16, 0.006, 0.05), 0.003, Vector3.ZERO, "hotel_brass", plate)
				words("NIGHT MANAGER", 0.012, Vector3(0, 0.004, 0), Color("1c1814"), "deco", plate).rotation.x = -PI / 2.0
		"pens":
			for j: int in 5:
				var pen := cylinder(0.004, 0.14, at + Vector3(-0.08 + j * 0.035, 0.004, 0), ["#7a1c1c r0.3", "#0d0c0c r0.3", "#1f4a34 r0.3"][j % 3], slide)
				pen.rotation = Vector3(PI / 2.0, sin(j * 3.1) * 0.3, 0)
			rounded(Vector3(0.06, 0.035, 0.06), 0.008, at + Vector3(0.11, 0.017, -0.05), "#1a2440 r0.1", slide)
		"gloves":
			for j: int in 2:
				rounded(Vector3(0.09, 0.012, 0.13), 0.006, at + Vector3(j * 0.05 - 0.03, 0.006 + j * 0.011, j * 0.02), "hotel_linen", slide).rotation.y = 0.2 + j * 0.25
				for k: int in 4:
					rounded(Vector3(0.017, 0.011, 0.075), 0.005, at + Vector3(j * 0.05 - 0.063 + k * 0.021, 0.006 + j * 0.011, -0.085 + j * 0.02), "hotel_linen", slide).rotation.y = 0.2 + j * 0.25
		"buttons":
			for j: int in 14:
				var spot := Vector3(sin(j * 5.1) * 0.13, 0.003, cos(j * 3.7) * 0.11)
				cylinder(0.009, 0.004, at + spot, ["hotel_gold", "#0d0c0c r0.3", "hotel_china"][j % 3], slide)
		"keys":
			for j: int in 5:
				var tag := pivot(at + Vector3((j - 2) * 0.065, 0.004, sin(j * 4.0) * 0.04), slide)
				tag.rotation.y = sin(j * 7.0) * 0.6
				rounded(Vector3(0.035, 0.008, 0.06), 0.004, Vector3.ZERO, "hotel_velvet_red", tag)
				box(Vector3(0.006, 0.005, 0.06), Vector3(0, 0, -0.055), "hotel_gold", tag)
				words("2413", 0.014, Vector3(0, 0.005, 0), Color("e6c880"), "deco", tag).rotation.x = -PI / 2.0
