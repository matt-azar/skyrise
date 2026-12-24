@tool
class_name LibWallsShelfDoor
extends LibWallsDoor
## The stacks' hidden door: one press among the others, marked LOST. Pushed by its
## mark, it draws back into the wall and rolls aside on its rail.

const BACK := 0.33
const ASIDE := 1.0
const MARKS: Array = [["D 90", 1.68], ["D 91", 0.92], ["D 92", 0.54]]

var _plate: Interactable
var _pull: Interactable
var _shut: Interactable


func _build() -> void:
	seconds = 3.4
	Blocks.add_shape(_hinge, "LeafShape", Vector3(0.93, 2.06, 0.22), Vector3(0, 1.05, 0))
	var leaf := _add_leaf("lib_walls_shelf_leaf")
	LibWallsKit.fill(leaf, [[0.16, -0.43, 0.43, 0.1, 0.32, 0.17], [0.54, -0.43, 0.43, 0.1, 0.32, 0.17], [0.92, -0.43, 0.43, 0.1, 0.32, 0.17], [1.3, -0.43, 0.02, 0.1, 0.32, 0.17], [1.68, -0.43, 0.43, 0.1, 0.32, 0.17]], 92, LibCase.CLOTHS)
	for mark: Array in MARKS:
		_plate_words(leaf, mark[0], Vector3(0, float(mark[1]) - 0.0165, 0.1125))
	# The shelf that opens it has a plate of its own, rubbed bright, and room to spare.
	Blocks.add_mesh(leaf, "Plate", Blocks.rounded_mesh(Vector3(0.13, 0.05, 0.006), 0.002, "#d2a95a r0.22 m0.9"), Vector3(0.18, 1.262, 0.11))
	_plate_words(leaf, "LOST", Vector3(0.18, 1.262, 0.1135))
	LibWallsKit.stand(leaf, {"title": "", "mark": "", "cloth": "#22355c", "size": [0.13, 0.22, 0.03]}, Vector3(0.36, 1.3, 0.09)).rotation.z = -0.16


func _plate_words(parent: Node3D, text: String, at: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = Lettering.font("serif_bold")
	label.font_size = 48
	label.outline_size = 0
	label.pixel_size = 0.018 / 34.0
	label.modulate = Color("1b1a19")
	label.position = at
	label.visibility_range_end = 6.0
	parent.add_child(label)


func _equip() -> void:
	_plate = _make_handle("Press the mark", Vector3(0.8, 0.34, 0.16), Vector3(0.06, 1.34, 0.08), _hinge)
	_pull = _make_handle("Roll the press aside", Vector3(0.8, 1.5, 0.12), Vector3(0, 1.1, -0.12), _hinge)
	_shut = _make_handle("Roll the press back", Vector3(0.7, 1.2, 0.14), Vector3(0, 1.1, 0), _hinge)


func _speak(opening: bool) -> void:
	if opening:
		Sounds.play(self, "lib_walls_plate", Vector3(0, 1.3, 0.1), -4.0)
	Sounds.play(self, "lib_walls_roll", Vector3(0, 0.3, 0), -5.0)


func _move(to: float) -> void:
	var back := smoothstep(0.0, 0.32, to)
	var side := smoothstep(0.3, 1.0, to)
	_hinge.position = Vector3(ASIDE * side, 0, -BACK * back)


func _blocked() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	var at := _hinge.to_local(player.global_position)
	return absf(at.z) < 0.43 and absf(at.x) < 0.8 and absf(at.y) < 2.0


func _show() -> void:
	if _shut == null:
		return
	_switch(_plate, not is_open)
	_switch(_pull, not is_open)
	_switch(_shut, is_open)
