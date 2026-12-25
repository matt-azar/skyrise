class_name CathedralTranseptDough
extends Prop
## Four carved stamps and a board with six rounds of dough. Bakers marked their loaves, so that
## a short one could be traced. The origin is under the table.

const TOP := 0.86
const ROUNDS := 6
const STAMPS: Array[String] = ["lamp", "eleven", "harbor", "ringing"]
const NAMES: Array[String] = ["lamp", "fleet", "harbor", "bell"]

var pressed: Array = [] ## Which stamp is on each round so far.

var _marks: Array[MeshInstance3D] = []
var _blocks: Array[Node3D] = []


func _ready() -> void:
	remember()
	var dough := Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.066, 0), Vector2(0.076, 0.012), Vector2(0.07, 0.027), Vector2(0.05, 0.033), Vector2(0, 0.034)]), Blocks.material("#d8c49a r0.95"), 18)
	var rounds := CathedralTransept.many(dough, ROUNDS, self)
	for i: int in ROUNDS:
		rounds.set_instance_transform(i, Transform3D(Basis.IDENTITY, _spot(i)))
		var mark := part(null, _spot(i) + Vector3.UP * 0.0325)
		mark.rotation.x = -PI / 2.0
		mark.scale = Vector3(0.05, 0.05, 0.012)
		mark.material_override = Blocks.material("#a8844f r1")
		_marks.append(mark)
	for i: int in STAMPS.size():
		var block := pivot(Vector3(-0.5 + 0.16 * i, TOP + 0.02, 0.17))
		_blocks.append(block)
		lathe([Vector2(0, 0), Vector2(0.055, 0), Vector2(0.055, 0.03), Vector2(0.02, 0.045), Vector2(0.016, 0.07), Vector2(0.026, 0.09), Vector2(0.02, 0.108), Vector2(0, 0.112)], Vector3.ZERO, CathedralTransept.OAK, block)
		var face := part(CathedralTransept.model("emblems", STAMPS[i]), Vector3(0, 0.1125, 0), block) # Its own sign on the knob
		face.rotation.x = -PI / 2.0
		face.scale = Vector3(0.018, 0.018, 0.008)
		handle("Press the %s stamp" % NAMES[i], Vector3(0.13, 0.16, 0.14), Vector3(-0.5 + 0.16 * i, TOP + 0.08, 0.17), func(_player: Player) -> void: press(i))
	handle("Knead the dough smooth", Vector3(0.62, 0.08, 0.34), Vector3(0.28, TOP + 0.04, -0.02), func(_player: Player) -> void:
		pressed.clear()
		sound("cathedral_transept_dough", Vector3(0.28, TOP, 0), -4.0, 0.8)
		_show())
	_show()


func _spot(i: int) -> Vector3:
	return Vector3(0.1 + 0.18 * (i % 3), TOP + 0.022, -0.1 + 0.18 * (i / 3))


func press(which: int) -> void:
	if pressed.size() >= ROUNDS:
		pressed.clear()
	var spot := _spot(pressed.size())
	pressed.append(which)
	sound("cathedral_transept_dough", spot, -4.0, randf_range(1.0, 1.15))
	var block := _blocks[which]
	var home := Vector3(-0.5 + 0.16 * which, TOP + 0.02, 0.17)
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(block, ^"position", spot + Vector3.UP * 0.09, 0.22)
	move.tween_property(block, ^"position", spot + Vector3.UP * 0.026, 0.12)
	move.tween_callback(_show)
	move.tween_property(block, ^"position", home + Vector3.UP * 0.08, 0.25)
	move.tween_property(block, ^"position", home, 0.15)


func _show() -> void:
	for i: int in ROUNDS:
		_marks[i].visible = i < pressed.size()
		if i < pressed.size():
			_marks[i].mesh = CathedralTransept.model("emblems", STAMPS[int(pressed[i])])


func capture() -> Dictionary:
	return {"pressed": pressed}


func restore(state: Dictionary) -> void:
	pressed = state.get("pressed", [])
	_show()
