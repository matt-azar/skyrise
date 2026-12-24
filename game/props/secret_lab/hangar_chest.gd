class_name LabHangarChest
extends Prop
## The crew's tool chest. Every drawer slides, and a wrench can be borrowed.

const LABELS: Array[String] = ["wrenches", "sockets", "files", "fuses", "odd_ones", "returned"]
const HIGH := 0.125
const FIRST := 1.0 # The middle of the top drawer

var open: Array[bool] = [false, false, false, false, false, false]

var _drawers: Array[Node3D] = []
var _contents: Array[MeshInstance3D] = [] # Drawn only while its drawer is open
var _handles: Array[Interactable] = []
var _wrench: Held
var _wrench_handle: Interactable


func _ready() -> void:
	remember()
	for i: int in 6:
		var drawer := pivot(Vector3(0, FIRST - i * (HIGH + 0.012), 0))
		var made := BowlingAssembly.new()
		made.rounded(Vector3(0.8, HIGH, 0.022), 0.006, Vector3(0, 0, 0.245), LabHangarKit.SAND)
		made.box(Vector3(0.62, 0.014, 0.016), Vector3(0, 0.032, 0.262), LabHangarKit.ALUMINUM)
		made.box(Vector3(0.76, 0.006, 0.44), Vector3(0, -HIGH / 2.0 + 0.012, 0.01), LabHangarKit.DARK)
		for x: float in [-0.38, 0.38]:
			made.box(Vector3(0.006, 0.07, 0.44), Vector3(x, -0.02, 0.01), LabHangarKit.STEEL)
		part(made.build(), Vector3.ZERO, drawer)
		made = BowlingAssembly.new()
		_fill(made, i)
		_contents.append(part(made.build(), Vector3.ZERO, drawer))
		LabHangarKit.faces(drawer, [["label_" + LABELS[i], Vector2(0.11, 0.031), Vector3(-0.31, -0.028, 0.2575)]])
		_contents[i].hide()
		_drawers.append(drawer)
		_handles.append(handle("", Vector3(0.78, HIGH - 0.01, 0.05), Vector3(0, 0, 0.255), func(_player: Player) -> void: slide(i, not open[i]), drawer))
	_wrench = Held.new(&"lab_wrench", "Wrench", Vector3(0.24, 0.02, 0.06))
	_wrench.verb = "Tap"
	_wrench.pose = Transform3D(Basis(Vector3.UP, 1.2) * Basis(Vector3.RIGHT, 1.1), Vector3(0.2, -0.2, -0.42))
	var shape := BowlingAssembly.new()
	shape.box(Vector3(0.19, 0.008, 0.02), Vector3(0, 0.006, 0), LabHangarKit.STEEL)
	for x: float in [-0.1, 0.1]:
		shape.prism(PackedVector2Array([Vector2(-0.022, -0.02), Vector2(0.01, -0.024), Vector2(0.028, -0.014), Vector2(0.004, -0.009), Vector2(0.004, 0.009), Vector2(0.028, 0.014), Vector2(0.01, 0.024), Vector2(-0.022, 0.02)]), 0.01, Vector3(x, 0.006, 0), LabHangarKit.STEEL, Vector3(-90, 0 if x > 0 else 180, 0))
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape.build()
	_wrench.add_child(mesh)
	_wrench.on_use = func(_player: Player) -> void: Sounds.play(_wrench, "lab_hangar_clank_1", Vector3.ZERO, -10.0, 1.4)
	_drawers[0].add_child(_wrench)
	_wrench.position = Vector3(0.0, -0.045, 0.13)
	_wrench_handle = handle("Borrow a wrench", Vector3(0.3, 0.07, 0.12), Vector3(0, -0.02, 0.13), func(player: Player) -> void:
		if Hands.has(self, "lab_wrench"):
			_wrench = Hands.of(player).give()
			_drawers[0].add_child(_wrench)
			_wrench.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, -0.045, 0.13))
			_wrench_handle.prompt = "Borrow a wrench"
		elif _wrench.get_parent() == _drawers[0]:
			Hands.of(player).take(_wrench)
			_wrench_handle.prompt = "Return the wrench"
		sound("lab_hangar_clank_1", Vector3(0, 1, 0.3), -14.0, 1.3), _drawers[0])
	_show()


func _fill(made: BowlingAssembly, i: int) -> void:
	var floor_y := -HIGH / 2.0 + 0.016
	match i:
		0:
			for k: int in 7:
				if k != 3:
					var x := -0.3 + k * 0.1
					made.box(Vector3(0.016, 0.007, 0.16 + k * 0.012), Vector3(x, floor_y + 0.004, 0.08), LabHangarKit.STEEL)
					made.cylinder(0.019, 0.009, Vector3(x, floor_y + 0.005, 0.0 - k * 0.004), LabHangarKit.STEEL, Vector3.ZERO, 6)
		1:
			for k: int in 16:
				made.cylinder(0.012 + k % 8 * 0.0022, 0.034, Vector3(-0.3 + k % 8 * 0.086, floor_y + 0.018, 0.05 + k / 8 * 0.08), LabHangarKit.ALUMINUM, Vector3.ZERO, 12)
		2:
			for k: int in 6:
				made.box(Vector3(0.022, 0.006, 0.2), Vector3(-0.28 + k * 0.11, floor_y + 0.012, 0.04), "#5a5e60 r0.6 m0.6")
				made.cylinder(0.014, 0.09, Vector3(-0.28 + k * 0.11, floor_y + 0.016, 0.18), "#9a6a34 r0.6", Vector3(90, 0, 0), 10)
		3:
			for k: int in 12:
				var at := Vector3(-0.3 + k % 6 * 0.11, floor_y + 0.012, 0.06 + k / 6 * 0.09)
				made.cylinder(0.01, 0.05, at, "#d9d2b8 r0.3", Vector3(0, 0, 90), 10)
				made.cylinder(0.0115, 0.012, at + Vector3(0.022, 0, 0), "#a9712e r0.35 m0.8", Vector3(0, 0, 90), 10)
				made.cylinder(0.0115, 0.012, at - Vector3(0.022, 0, 0), "#a9712e r0.35 m0.8", Vector3(0, 0, 90), 10)
		4: # What was left over after every inspection of the Article
			for k: int in 5:
				made.lathe([Vector2(0, 0), Vector2(0.018, 0.002), Vector2(0.02, 0.01), Vector2(0.012, 0.016), Vector2(0, 0.017)], Vector3(-0.24 + k * 0.12, floor_y, 0.1 + (k % 2) * 0.05), "#c9c8d8 r0.15 m0.9", Vector3.ZERO, 5 + k)
		5: # Things it gave back
			made.box(Vector3(0.05, 0.01, 0.09), Vector3(-0.22, floor_y + 0.006, 0.1), "#2b2a27 r0.6")
			made.cylinder(0.014, 0.004, Vector3(-0.05, floor_y + 0.003, 0.12), "#a9712e r0.35 m0.8", Vector3.ZERO, 16)
			made.rounded(Vector3(0.07, 0.035, 0.05), 0.012, Vector3(0.1, floor_y + 0.018, 0.1), "#7a2b22 r0.7")
			made.tube([Vector3(0.24, floor_y + 0.006, 0.05), Vector3(0.28, floor_y + 0.006, 0.12), Vector3(0.22, floor_y + 0.006, 0.17)], 0.005, "#e6dfc9 r0.9", 6)


func slide(i: int, now: bool) -> void:
	open[i] = now
	sound("office80_drawer_open" if now else "office80_drawer_close", _drawers[i].position + Vector3(0, 0, 0.3), -10.0, 1.1)
	if i == 5 and now:
		Captions.say(self, "A wallet, a dime, a glove. All returned.", 3.5)
	_contents[i].show()
	var glide := create_tween()
	glide.tween_property(_drawers[i], "position:z", 0.33 if now else 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	glide.tween_callback(func() -> void: _contents[i].visible = open[i])
	_show()


func _show() -> void:
	for i: int in 6:
		_handles[i].prompt = "%s the drawer: %s" % ["Close" if open[i] else "Open", LABELS[i].replace("_", " ")]
	_wrench_handle.collision_layer = Interactable.LAYER if open[0] else 0


func capture() -> Variant:
	return open.duplicate()


func restore(state: Variant) -> void:
	for i: int in 6:
		open[i] = bool((state as Array)[i])
		_drawers[i].position.z = 0.33 if open[i] else 0.0
		_contents[i].visible = open[i]
	_show()
