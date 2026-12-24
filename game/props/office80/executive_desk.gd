extends Prop
## Brandt's desk. Every drawer opens, and every drawer says something about him.
## The side with the drawers faces +Z, where he sat.

const SLIDE := 0.33
const FRONT := 0.405

var _drawers: Dictionary[String, Dictionary] = {}


func _ready() -> void:
	remember()
	_drawer("middle", "the pencil drawer", Vector3(0, 0.652, FRONT), Vector2(0.86, 0.088), 0.44)
	await FloorManager.breathe(self)
	for side: int in 2:
		var x := -0.7 + side * 1.4
		var name_of := "left" if side == 0 else "right"
		_drawer(name_of + "_top", "the top drawer", Vector3(x, 0.62, FRONT), Vector2(0.46, 0.15), 0.44)
		await FloorManager.breathe(self)
		_drawer(name_of + "_mid", "the middle drawer", Vector3(x, 0.455, FRONT), Vector2(0.46, 0.15), 0.44)
		await FloorManager.breathe(self)
		_drawer(name_of + "_low", "the bottom drawer", Vector3(x, 0.235, FRONT), Vector2(0.46, 0.26), 0.44)
		await FloorManager.breathe(self)
	_fill()
	await FloorManager.breathe(self)
	for id: String in _drawers:
		_slide(id, false, true)


func capture() -> Variant:
	return _drawers.keys().filter(func(id: String) -> bool: return _drawers[id].open)


func restore(state: Variant) -> void:
	for id: String in _drawers:
		_slide(id, id in (state as Array), true)


## Makes a drawer whose front is `face` wide and high. Its floor is where things go.
func _drawer(id: String, title: String, at: Vector3, face: Vector2, deep: float) -> void:
	var node := pivot(at)
	Office80Brandt.clad(rounded(Vector3(face.x, face.y, 0.02), 0.004, Vector3.ZERO, "trim", node))
	for edge: int in 4: # A raised line round the front.
		var upright := edge % 2 == 1
		var side := 1.0 if edge < 2 else -1.0
		var long := Vector3(0.006, face.y - 0.03, 0.006) if upright else Vector3(face.x - 0.03, 0.006, 0.006)
		rounded(long, 0.0025, Vector3(side * (face.x / 2.0 - 0.018) if upright else 0.0, 0.0 if upright else side * (face.y / 2.0 - 0.018), 0.01), "#3a2416 r0.45", node)
	var low := -face.y / 2.0 + 0.012
	var tall := face.y * (0.72 if face.y < 0.2 else 0.62)
	box(Vector3(face.x - 0.03, 0.006, deep), Vector3(0, low, -deep / 2.0), "#a07c50 r0.7", node)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.01, tall, deep), Vector3(side * (face.x / 2.0 - 0.02), low + tall / 2.0, -deep / 2.0), "#a07c50 r0.7", node)
	box(Vector3(face.x - 0.03, tall, 0.01), Vector3(0, low + tall / 2.0, -deep), "#a07c50 r0.7", node)
	var pulls: Array[float] = [0.0]
	if face.x > 0.6:
		pulls = [-0.24, 0.24]
	for x: float in pulls:
		rounded(Vector3(0.1, 0.026, 0.003), 0.0012, Vector3(x, 0, 0.0115), Office80Brandt.BRASS, node)
		var bail: Array[Vector3] = []
		for i: int in 11:
			var angle := PI + PI * i / 10.0
			bail.append(Vector3(x + cos(angle) * 0.034, 0.002 + sin(angle) * 0.02, 0.021))
		tube(bail, 0.0028, Office80Brandt.BRASS, node)
		for side: float in [-1.0, 1.0]:
			ball(0.005, Vector3(x + side * 0.034, 0.002, 0.016), Office80Brandt.BRASS, node)
	Office80Brandt.fuse(node)
	var grip := handle("", Vector3(face.x, face.y, 0.05), Vector3(0, 0, 0.018), func(_player: Player) -> void: _slide(id, not _drawers[id].open), node)
	_drawers[id] = {"node": node, "handle": grip, "title": title, "open": false, "floor": low + 0.004, "home": at.z, "things": [] as Array[Interactable]}


func _slide(id: String, open: bool, instant := false) -> void:
	var drawer := _drawers[id]
	drawer.open = open
	(drawer.handle as Interactable).prompt = ("Close " if open else "Open ") + String(drawer.title)
	for thing: Interactable in drawer.things:
		thing.collision_layer = Interactable.LAYER if open else 0
	var goal := float(drawer.home) + (SLIDE if open else 0.0)
	var node := drawer.node as Node3D
	if instant:
		node.position.z = goal
		return
	sound("office80_desk_drawer_open" if open else "office80_desk_drawer_close", node.position, -8.0, randf_range(0.95, 1.08))
	create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(node, "position:z", goal, 0.42)


## Puts something in a drawer, to use while it is open.
func _keep(id: String, thing: Interactable) -> void:
	(_drawers[id].things as Array[Interactable]).append(thing)


func _paper(id: String, text: String, x: float, z: float, turn := 0.0) -> void:
	var note := Document.new()
	note.name = text.get_file().to_pascal_case()
	note.text = "office80_brandt/" + text
	(_drawers[id].node as Node3D).add_child(note)
	note.position = Vector3(x, float(_drawers[id].floor) + 0.002, z)
	note.rotation.y = turn
	_keep(id, note)


func _spot(id: String, x: float, z: float) -> Node3D:
	return pivot(Vector3(x, float(_drawers[id].floor), z), _drawers[id].node as Node3D)


func _fill() -> void:
	# Pencils, clips and a note about the safe.
	_paper("middle", "desk_note", 0.02, -0.15, 0.12)
	var tray := _spot("middle", -0.25, -0.16)
	for i: int in 5:
		var pencil := cylinder(0.0036, 0.17 - i * 0.012, Vector3(0, 0.005, -0.03 + i * 0.013), ["#c79a34 r0.5", "#c79a34 r0.5", "#7a2a22 r0.5", "#c79a34 r0.5", "#2f6a66 r0.5"][i], tray)
		pencil.rotation = Vector3(0, 0.05 * i, PI / 2.0)
	Office80Brandt.fuse(tray)
	var clips := _spot("middle", 0.28, -0.14)
	for i: int in 9:
		var clip := part(Shapes.tube(PackedVector3Array([Vector3(-0.012, 0, -0.003), Vector3(0.010, 0, -0.003), Vector3(0.012, 0, 0), Vector3(0.010, 0, 0.003), Vector3(-0.008, 0, 0.003)]), 0.0006, Blocks.material("chrome"), 4), Vector3(sin(i * 2.4) * 0.028, 0.002 + i * 0.0006, cos(i * 2.4) * 0.028), clips)
		clip.rotation.y = i * 1.7
	Office80Brandt.fuse(clips)
	_keep("middle", handle("Link the paper clips", Vector3(0.1, 0.03, 0.1), Vector3(0, 0.01, 0), func(_player: Player) -> void:
		sound("click", clips.global_position - global_position, -16.0, 1.8)
		var number := int(Facts.value("office80.clips", 0)) + 1
		Facts.put("office80.clips", number)
		Captions.say(self, "%d clip%s. It isn't work, but it looks like it." % [number, "" if number == 1 else "s"] if number < 26 else "%d clips. You could be here forever." % number), clips))

	_paper("left_top", "golf_card", -0.1, -0.16, -0.08)
	var balls := _spot("left_top", 0.12, -0.15)
	for i: int in 5:
		ball(0.0213, Vector3(-0.045 + (i % 3) * 0.045, 0.0213, -0.03 + (i / 3) * 0.045), "#f2efe6 r0.25", balls)
	for i: int in 6:
		cylinder(0.002, 0.05, Vector3(-0.04 + i * 0.016, 0.003, 0.065), "#b5562a r0.6", balls).rotation = Vector3(PI / 2.0, i * 0.5, 0)
	Office80Brandt.fuse(balls)
	_keep("left_top", handle("Take a golf ball", Vector3(0.16, 0.06, 0.16), Vector3(0, 0.02, 0), _take_ball, balls))

	var tin := _spot("left_mid", 0.0, -0.15)
	for i: int in 3:
		cylinder(0.011, 0.075, Vector3(-0.05 + i * 0.045, 0.012, 0), "#2f6a66 r0.5", tin).rotation = Vector3(PI / 2.0, 0.3 * i, 0)
		cylinder(0.0112, 0.022, Vector3(-0.05 + i * 0.045, 0.012, 0), Office80Brandt.IVORY, tin).rotation = Vector3(PI / 2.0, 0.3 * i, 0)
	Office80Brandt.fuse(tin)
	_keep("left_mid", handle("Take an antacid", Vector3(0.18, 0.05, 0.12), Vector3(0, 0.015, 0), func(_player: Player) -> void:
		sound("bite", tin.global_position - global_position, -12.0, 1.2)
		Captions.say(self, ["Chalk, with a rumor of mint.", "Best before October 1986. It is before.", "The roll is still full."].pick_random()), tin))

	var bottle := _spot("left_low", 0.02, -0.17)
	var glass := lathe([Vector2(0, 0), Vector2(0.038, 0), Vector2(0.04, 0.006), Vector2(0.04, 0.105), Vector2(0.03, 0.125), Vector2(0.0125, 0.14), Vector2(0.0125, 0.175), Vector2(0, 0.176)], Vector3(0, 0.04, 0.08), "#6a3410 r0.08", bottle)
	glass.rotation.x = -PI / 2.0 + 0.02
	cylinder(0.0145, 0.024, Vector3(0, 0.0435, -0.1), "#15110e r0.5", bottle).rotation.x = PI / 2.0
	rounded(Vector3(0.056, 0.0014, 0.066), 0.0005, Vector3(0, 0.0805, 0.024), Office80Brandt.IVORY, bottle)
	for side: float in [-1.0, 1.0]: # Spare golf shoes.
		rounded(Vector3(0.078, 0.02, 0.27), 0.01, Vector3(side * 0.15, 0.012, 0), "#e8e2d2 r0.5", bottle)
		part(Shapes.sphere(Vector3(0.08, 0.09, 0.13), Blocks.material("#e8e2d2 r0.5")), Vector3(side * 0.15, 0.03, 0.06), bottle)
		part(Shapes.sphere(Vector3(0.074, 0.12, 0.12), Blocks.material("#5a3018 r0.45")), Vector3(side * 0.15, 0.045, -0.07), bottle)
	Office80Brandt.fuse(bottle)
	var label := words("OLD LEDGER", 0.0105, Vector3(0, 0.0815, 0.018), Color("5a2018"), "serif_bold", bottle)
	label.rotation.x = -PI / 2.0
	var under := words("Aged twelve quarters", 0.0055, Vector3(0, 0.0815, 0.032), Office80Brandt.INK, "serif", bottle)
	under.rotation.x = -PI / 2.0
	_keep("left_low", handle("Take a nip", Vector3(0.1, 0.1, 0.28), Vector3(0, 0.05, 0), func(_player: Player) -> void:
		sound("slurp", Vector3(-0.7, 0.3, 0.6), -14.0, 0.8)
		Captions.say(self, ["Smoke, oak, and a meeting at four.", "The level doesn't go down.", "It tastes the way his chair looks."].pick_random()), bottle))

	_paper("right_top", "letter_agency", -0.02, -0.17, 0.05)
	_paper("right_mid", "review_ivy", 0.03, -0.17, -0.07)

	var files := _spot("right_low", 0, -0.02)
	var tabs: Array[String] = ["TALLEY", "QUILL", "SLOAN", "PRUITT", "OKAFOR", "IVY"]
	for i: int in tabs.size():
		var z := -0.03 - i * 0.058
		box(Vector3(0.37, 0.15, 0.004), Vector3(0, 0.085, z), "#6f7a66 r0.8" if i < 5 else "#b5562a r0.7", files).rotation.x = -0.12
		box(Vector3(0.07, 0.016, 0.002), Vector3(-0.13 + i * 0.052, 0.166, z - 0.009), Office80Brandt.IVORY, files).rotation.x = -0.12
	Office80Brandt.fuse(files)
	for i: int in tabs.size():
		var name_tab := words(tabs[i], 0.0115, Vector3(-0.13 + i * 0.052, 0.166, -0.03 - i * 0.058 - 0.0075), Office80Brandt.INK, "typed", files)
		name_tab.rotation.x = -0.12
	var notes: Array[String] = ["TALLEY, G. Three warnings, all about the same putter.", "QUILL, D. One page: \"She runs the place.\"", "SLOAN, M. Perfect attendance. Knows it.", "PRUITT, W. Asked to be moved downstairs. Asked to be moved back up.", "OKAFOR, I. Nights by request. Doesn't say whose.", "IVY. The folder is empty, and warm."]
	_keep("right_low", handle("Look through the files", Vector3(0.38, 0.2, 0.3), Vector3(0, 0.09, -0.16), func(_player: Player) -> void:
		var number := int(get_meta(&"file", 0))
		set_meta(&"file", (number + 1) % notes.size())
		sound("page", Vector3(0.7, 0.3, 0.6), -10.0)
		Captions.say(self, notes[number]), files))


func _take_ball(player: Player) -> void:
	var held := Held.new(&"office80_golf_ball", "Golf ball", Vector3.ONE * 0.043)
	ball(0.0213, Vector3(0, 0.0213, 0), "#f2efe6 r0.25", held)
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.13, -0.16, -0.38))
	held.verb = "Toss"
	held.on_use = func(by: Player) -> void:
		var toss := held.create_tween().set_trans(Tween.TRANS_QUAD)
		var middle := held.get_child(0) as Node3D
		toss.tween_property(middle, "position:y", 0.16, 0.24).set_ease(Tween.EASE_OUT)
		toss.tween_property(middle, "position:y", 0.0213, 0.24).set_ease(Tween.EASE_IN)
		toss.tween_callback(func() -> void: Sounds.play(by.camera, "office80_paper_hit", Vector3(0, -0.2, -0.3), -16.0, 0.6))
	sound("office80_ball_tock", Vector3(-0.7, 0.6, 0.6), -14.0)
	Hands.of(player).take(held)
