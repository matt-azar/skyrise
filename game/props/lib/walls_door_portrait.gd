@tool
class_name LibWallsPortraitDoor
extends LibWallsDoor
## The gallery's hidden door: a portrait as large as life, whose frame has one
## rosette more worn than the others. The painting is Whistler's, of 1883.

const PICTURE := "res://art/grand_library/walls/portrait.webp"
const HINGE := Vector3(-0.58, 0, 0.1)
const SWUNG := deg_to_rad(-100.0)
const CORNERS: Array[Vector3] = [Vector3(-0.53, 2.28, 0.17), Vector3(0.53, 2.28, 0.17), Vector3(-0.53, 0.11, 0.17), Vector3(0.53, 1.18, 0.17)]
const PLAIN: Array[String] = ["Gilt over plaster. It stays where it is.", "Nothing. He looks past you.", "Only dust."]

var _press: Array[Interactable] = []
var _pull: Interactable
var _shut: Interactable


func _build() -> void:
	seconds = 2.8
	_hinge.position = HINGE
	Blocks.add_shape(_hinge, "LeafShape", Vector3(1.14, 2.25, 0.06), Vector3(0, 1.185, 0.14) - HINGE)
	var leaf := _add_leaf("lib_walls_portrait_leaf", Vector3(0, 0, 0.14) - HINGE)
	var canvas := QuadMesh.new()
	canvas.size = Vector2(0.96, 2.07)
	canvas.material = LibWallsKit.picture(PICTURE, 0.08)
	Blocks.add_mesh(leaf, "Picture", canvas, Vector3(0, 1.195, -0.006))
	for i: int in CORNERS.size():
		var rosette := Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.044, 0.008), Vector2(0.026, 0.014), Vector2(0.022, 0.024), Vector2(0, 0.028)]), Blocks.material("#ead08e r0.3 m0.25" if i == 3 else "#a07c3c r0.6 m0.2"), 16)
		Blocks.add_mesh(_hinge, "Rosette%d" % i, rosette, CORNERS[i] - HINGE).rotation.x = PI / 2.0
	Blocks.add_mesh(self, "Label", Blocks.rounded_mesh(Vector3(0.24, 0.09, 0.008), 0.003, "#c9a55c r0.45 m0.2"), Vector3(0.78, 1.35, 0.104))
	var words := Label3D.new()
	words.text = "THÉODORE DURET\nJ. M. Whistler, 1883\nHe is not expecting anyone."
	words.font = Lettering.font("serif")
	words.font_size = 40
	words.outline_size = 0
	words.pixel_size = 0.0004
	words.modulate = Color("1b1a19")
	words.position = Vector3(0.78, 1.35, 0.1085)
	words.visibility_range_end = 7.0
	add_child(words)


func _equip() -> void:
	for i: int in CORNERS.size():
		var press := _make_handle("Press the rosette" if i < 3 else "Press the worn rosette", Vector3(0.12, 0.12, 0.08), CORNERS[i] - HINGE, _hinge)
		_press.append(press)
		if i < 3:
			press.used.disconnect(_on_used)
			press.used.connect(func(_by: Player) -> void:
				Sounds.play(self, "lib_walls_plate", CORNERS[i], -16.0, 0.8)
				Captions.say(self, PLAIN[i], 2.4))
	_pull = _make_handle("Push the picture", Vector3(0.9, 1.7, 0.14), Vector3(0, 1.15, 0.06) - HINGE, _hinge)
	_shut = _make_handle("Swing the picture shut", Vector3(1.0, 1.2, 0.14), Vector3(0, 1.15, 0.14) - HINGE, _hinge)


func _speak(opening: bool) -> void:
	if opening:
		Sounds.play(self, "lib_walls_plate", CORNERS[3], -8.0, 1.15)
	Sounds.play(self, "lib_walls_creak", Vector3(0, 1.0, 0.2), -9.0)


func _move(to: float) -> void:
	_hinge.rotation.y = SWUNG * to


func _blocked() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	var at := _hinge.to_local(player.global_position)
	return at.z > -0.6 and at.z < 0.5 and at.x > -0.36 and at.x < 1.5 and absf(at.y) < 2.0


func _show() -> void:
	if _shut == null:
		return
	for press: Interactable in _press:
		_switch(press, not is_open)
	_switch(_pull, not is_open)
	_switch(_shut, is_open)
