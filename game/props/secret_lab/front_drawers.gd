extends Prop
## Drawers that pull out, in a cabinet or a desk whose still parts are the prop's boxes.

## Each drawer: middle of its face (x, y), width, height, words on its card, a document in it or "".
@export var drawers: Array = []
@export var depth := 0.5
## Where the faces are.
@export var front := 0.3
@export var paint := "#8d8b74 r0.45 m0.2"
## Files stand in these. Otherwise they are flat desk drawers with odds and ends.
@export var has_files := true

## Words for a nameplate that faces away from the drawers, and where it stands.
@export var plate := ""
@export var plate_at := Vector3(0.42, 0.789, -0.341)

var open: Array = []

var _slides: Array[Node3D] = []
var _insides: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in drawers.size():
		_make(i, drawers[i])
		open.append(false)
	if not plate.is_empty():
		var label := words(plate, 0.021, plate_at, Color("e8d9a8"), "sign")
		label.rotation = Vector3(-0.24, PI, 0)
		label.visibility_range_end = 7.0


func capture() -> Variant:
	return open


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), _slides.size()):
		_slide(i, bool(state[i]), true)


func _make(i: int, about: Array) -> void:
	var wide := float(about[2])
	var tall := float(about[3])
	var slide := pivot(Vector3(float(about[0]), float(about[1]), front))
	_slides.append(slide)
	var deep := depth - 0.05
	var parts: Array = [[Blocks.rounded_mesh(Vector3(wide, tall, 0.02), 0.006, paint), LabFrontKit.at(0, 0, 0)],
		[Blocks.rounded_mesh(Vector3(minf(wide * 0.4, 0.12), 0.016, 0.028), 0.005, "#b9bcbd r0.3 m0.9"), LabFrontKit.at(0, -tall * 0.16 if has_files else 0.0, 0.022)]]
	var face := parts
	parts = [] # The inside, drawn only while the drawer is open.
	var low := -tall / 2.0 + 0.02
	parts.append([Blocks.box_mesh(Vector3(wide - 0.04, 0.008, deep), "#5d5c50 r0.6"), LabFrontKit.at(0, low, -deep / 2.0)])
	parts.append([Blocks.box_mesh(Vector3(wide - 0.04, tall * 0.5, 0.008), "#5d5c50 r0.6"), LabFrontKit.at(0, low + tall * 0.25, -deep)])
	for side: float in [-1.0, 1.0]:
		parts.append([Blocks.box_mesh(Vector3(0.008, tall * 0.5, deep), "#5d5c50 r0.6"), LabFrontKit.at(side * (wide / 2.0 - 0.024), low + tall * 0.25, -deep / 2.0)])
	if has_files:
		face.append([Blocks.box_mesh(Vector3(0.13, 0.05, 0.004), "#b9bcbd r0.3 m0.9"), LabFrontKit.at(0, tall * 0.17, 0.011)])
		face.append([Blocks.box_mesh(Vector3(0.115, 0.036, 0.005), "#e6dfc9 r0.9"), LabFrontKit.at(0, tall * 0.17, 0.0115)])
		for n: int in 9:
			var tint: String = ["#c4a566 r0.95", "#b99a5c r0.95", "#cbb07a r0.95"][(n * 5 + i) % 3]
			parts.append([Blocks.box_mesh(Vector3(wide - 0.09, tall * 0.68, 0.012), tint), LabFrontKit.at(0, low + tall * 0.36, -0.05 - n * deep * 0.1, Vector3(-0.12 + 0.03 * ((n + i) % 3), 0, 0))])
			parts.append([Blocks.box_mesh(Vector3(0.07, 0.02, 0.004), "#e6dfc9 r0.9"), LabFrontKit.at(-wide * 0.28 + (n % 4) * wide * 0.18, low + tall * 0.72, -0.05 - n * deep * 0.1)])
		words(String(about[4]), 0.026, Vector3(0, tall * 0.17, 0.0145), LabFrontKit.INK, "typed", slide).visibility_range_end = 6.0
	else:
		for n: int in 3: # Pencils, a ruler and an eraser.
			parts.append([Blocks.cylinder_mesh(Vector3(0.007, 0.16, 0.007), "#b8912e r0.5"), LabFrontKit.at(-wide * 0.2 + n * 0.014, low + 0.01, -0.13, Vector3(PI / 2.0, n * 0.1, 0))])
		parts.append([Blocks.rounded_mesh(Vector3(0.05, 0.016, 0.022), 0.004, "#b77a72 r0.9"), LabFrontKit.at(-wide * 0.18, low + 0.014, -0.26)])
	part(LabFrontKit.join(face), Vector3.ZERO, slide)
	var inside := part(LabFrontKit.join(parts), Vector3.ZERO, slide)
	inside.hide()
	_insides.append(inside)
	if not String(about[5]).is_empty():
		var paper := Document.new()
		paper.name = "Paper"
		paper.text = about[5]
		paper.position = Vector3(0 if has_files else wide * 0.08, low + (tall * 0.74 if has_files else 0.012), -0.17)
		slide.add_child(paper)
	_handles.append(handle("", Vector3(wide, tall, 0.06), Vector3(0, 0, 0.02), func(_player: Player) -> void: _slide(i, not open[i]), slide))
	_handles[i].prompt = "Open the drawer"


func _slide(i: int, now: bool, instant := false) -> void:
	open[i] = now
	_handles[i].prompt = "Close the drawer" if now else "Open the drawer"
	var goal := front + (depth * 0.72 if now else 0.0)
	if instant:
		_slides[i].position.z = goal
		_insides[i].visible = now
		return
	_insides[i].show()
	sound("drawer_open" if now else "drawer_close", _slides[i].position, -9.0, randf_range(0.95, 1.05))
	var move := create_tween()
	move.tween_property(_slides[i], "position:z", goal, 0.4).set_trans(Tween.TRANS_SINE)
	move.tween_callback(func() -> void: _insides[i].visible = open[i])
