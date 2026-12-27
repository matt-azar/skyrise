class_name CathedralSchoolSecret
extends Prop
## A bay of the bookcase that is a door. One of its books is the latch. Behind it is
## a heater and a blanket for whoever works in the cold library.

const WIDE := 1.14
const TALL := 2.30
const OPEN := 1.75

var is_open := false

var _hinge: Node3D
var _latch: Interactable
var _book: Node3D


func _ready() -> void:
	remember()
	_hinge = pivot(Vector3(-WIDE / 2.0, 0.105, 0.485))
	var pieces: Array[Array] = [[Blocks.box_mesh(Vector3(WIDE, TALL, 0.02), "#33231a r0.6"), Vector3(WIDE / 2.0, TALL / 2.0, -0.09)]]
	var dice := RandomNumberGenerator.new()
	dice.seed = 41
	for shelf: int in 6:
		pieces.append([Blocks.box_mesh(Vector3(WIDE, 0.026, 0.09), "cathedral_oak_loose"), Vector3(WIDE / 2.0, 0.013 + shelf * 0.385, -0.045)])
	part(Ironwork.join(pieces), Vector3.ZERO, _hinge)
	# False backs of books, glued to a board
	var backs := MultiMesh.new()
	backs.transform_format = MultiMesh.TRANSFORM_3D
	backs.use_colors = true
	backs.use_custom_data = true
	backs.mesh = CathedralSchoolShelf._book(false)
	var places: Array[Transform3D] = []
	for shelf: int in 6:
		var x := 0.03
		while x < WIDE - 0.08:
			var fat := dice.randf_range(0.035, 0.075)
			if shelf == 3 and x > 0.5 and x < 0.58:
				x = 0.62
				continue
			places.append(Transform3D(Basis.from_scale(Vector3(fat * 0.96, dice.randf_range(0.22, 0.32), 0.075)), Vector3(x + fat / 2.0, 0.026 + shelf * 0.385, -0.004)))
			x += fat
	backs.instance_count = places.size()
	for i: int in places.size():
		backs.set_instance_transform(i, places[i])
		backs.set_instance_color(i, Color(CathedralSchoolShelf.LEATHERS[dice.randi() % 10]).darkened(dice.randf() * 0.25).srgb_to_linear())
		backs.set_instance_custom_data(i, Color(dice.randf(), dice.randf(), dice.randf(), 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = backs
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_hinge.add_child(node)
	# The one that is not worn like the others
	_book = pivot(Vector3(0.575, 0.026 + 3 * 0.385, -0.005), _hinge)
	part(Ironwork.join([[Ironwork.box(Vector3(0.056, 0.29, 0.08), 0.008, "#24458c r0.55"), Vector3(0, 0.145, -0.035)], [Blocks.box_mesh(Vector3(0.04, 0.05, 0.002), "#c79a45 r0.35 m0.9"), Vector3(0, 0.2, 0.0055)], [Blocks.box_mesh(Vector3(0.058, 0.004, 0.003), "#c79a45 r0.35 m0.9"), Vector3(0, 0.05, 0.005)], [Blocks.box_mesh(Vector3(0.058, 0.004, 0.003), "#c79a45 r0.35 m0.9"), Vector3(0, 0.26, 0.005)]]), Vector3.ZERO, _book)
	_latch = handle("Pull out “The Rule of Saint Benedict”", Vector3(0.16, 0.4, 0.12), Vector3(0.575, 1.33, 0.0), func(_player: Player) -> void: _pull(), _hinge)
	# What is kept there
	var iron := "#2b2d30 r0.5 m0.6"
	part(Ironwork.join([
		[Blocks.box_mesh(Vector3(1.12, 0.03, 0.40), "cathedral_oak_loose"), Vector3(0, 0.86, 0.22)], [Blocks.box_mesh(Vector3(1.12, 0.03, 0.40), "cathedral_oak_loose"), Vector3(0, 1.62, 0.22)],
		[Ironwork.box(Vector3(0.46, 0.16, 0.32), 0.05, "#1f3a7a r1"), Vector3(-0.28, 0.955, 0.23)], [Ironwork.box(Vector3(0.44, 0.10, 0.30), 0.04, "#7a5a3a r1"), Vector3(-0.28, 1.085, 0.23)],
		[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.085, 0.04), Vector2(0.075, 0.1), Vector2(0.035, 0.13), Vector2(0.01, 0.135), Vector2(0.014, 0.155), Vector2(0, 0.16)]), Blocks.material("#a8683c r0.3 m0.9"), 18), Vector3(0.14, 0.875, 0.22)],
		[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.1, 0), Vector2(0.11, 0.02), Vector2(0.105, 0.17), Vector2(0.05, 0.2), Vector2(0.03, 0.2), Vector2(0.03, 0.225), Vector2(0, 0.225)]), Blocks.material("#8a6f48 r0.35"), 18), Vector3(0.40, 0.875, 0.22)],
		[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.09, 0), Vector2(0.11, 0.035), Vector2(0.1, 0.035), Vector2(0.08, 0.012), Vector2(0, 0.012)]), Blocks.material("#c9bfa6 r0.4"), 18), Vector3(-0.34, 0.11, 0.3)],
		[Ironwork.box(Vector3(0.36, 0.42, 0.30), 0.02, iron), Vector3(0.28, 0.33, 0.22)], [Blocks.box_mesh(Vector3(0.28, 0.24, 0.01), "#ff8436 g1.4"), Vector3(0.28, 0.33, 0.367)],
	]), Vector3.ZERO)
	var bars: Array[Array] = []
	for i: int in 7:
		bars.append([Ironwork.rod(Vector3(0.16 + i * 0.04, 0.2, 0.38), Vector3(0.16 + i * 0.04, 0.46, 0.38), 0.005, iron, 6), Vector3.ZERO])
	part(Ironwork.join(bars), Vector3.ZERO)
	var note := Document.new()
	note.text = "cathedral_school/warm"
	note.lying = false
	note.position = Vector3(0.3, 1.36, 0.07)
	note.rotation.x = -0.08
	add_child(note)
	handle("Warm your hands", Vector3(0.36, 0.42, 0.1), Vector3(0.28, 0.33, 0.38), func(_player: Player) -> void: Captions.say(self, CathedralSchoolKit.words().heater, 5.0))
	handle("Feel the blanket", Vector3(0.46, 0.26, 0.3), Vector3(-0.28, 1.0, 0.24), func(_player: Player) -> void:
		sound("cathedral_school_cloth", Vector3(0, 1, 0.3), -6.0)
		Captions.say(self, CathedralSchoolKit.words().blanket, 5.0))


func _pull() -> void:
	if not is_open and _in_the_way():
		Captions.say(self, "The ladder is in the way.", 3.0)
		return
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_book, "rotation:x", 0.35, 0.25)
	tween.tween_property(_book, "rotation:x", 0.0, 0.3)
	_swing(not is_open)


func _in_the_way() -> bool:
	for ladder: Node in get_tree().get_nodes_in_group(&"cathedral_school_ladder"):
		var at := to_local((ladder as CathedralSchoolLadder).place())
		if absf(at.x) < 1.0:
			return true
	return false


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_latch.prompt = "Shut the bookcase" if now else "Pull out “The Rule of Saint Benedict”"
	var to := -OPEN if now else 0.0
	if instant:
		_hinge.rotation.y = to
		return
	sound("cathedral_school_door", Vector3(0, 1.2, 0.5), -4.0)
	create_tween().tween_property(_hinge, "rotation:y", to, 1.4).set_trans(Tween.TRANS_SINE).set_delay(0.2)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)
