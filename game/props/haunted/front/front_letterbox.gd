class_name HauntedFrontLetterbox
extends HauntedProp
## The letterbox by the gate, stuffed with four years of offers for the house.

var is_open := false

var _door: Node3D
var _flag: Node3D
var _letters: Document
var _use: Interactable


func _ready() -> void:
	remember()
	var tin := "#243a34 r0.55 m0.3"
	_door = pivot(Vector3(0, 1.04, 0.236))
	var face := PackedVector2Array([Vector2(-0.098, 0), Vector2(0.098, 0), Vector2(0.098, 0.12)])
	for i: int in 9:
		face.append(Vector2(cos(PI * i / 8.0) * 0.098, 0.12 + sin(PI * i / 8.0) * 0.098))
	face.append(Vector2(-0.098, 0.12))
	part(HauntedShapes.prism(face, 0.008, Blocks.material(tin)), Vector3.ZERO, _door)
	rounded(Vector3(0.03, 0.02, 0.03), 0.006, Vector3(0, 0.19, 0.015), "haunted_brass", _door)
	words("MERROW", 0.045, Vector3(0, 0.09, 0.006), Color("c9a258"), "serif_bold", _door).shaded = true
	_flag = pivot(Vector3(0.112, 1.16, -0.05))
	box(Vector3(0.006, 0.17, 0.02), Vector3(0, 0.085, 0), "#7a2018 r0.6", _flag)
	box(Vector3(0.006, 0.06, 0.09), Vector3(0, 0.15, 0.035), "#7a2018 r0.6", _flag)
	_letters = Document.new()
	_letters.text = "haunted_front/offers"
	_letters.position = Vector3(0, 1.075, 0.1)
	_letters.rotation = Vector3(0, 0, 0)
	_letters.scale = Vector3(0.82, 1, 0.9)
	add_child(_letters)
	for i: int in 7: # The rest of the pile.
		var sheet := box(Vector3(0.17, 0.004, 0.23), Vector3(sin(i * 2.2) * 0.008, 1.046 + i * 0.004, 0.09 + cos(i * 3.1) * 0.012), "#d8ceb4 r0.9")
		sheet.rotation.y = sin(i * 4.0) * 0.06
	_use = handle("", Vector3(0.26, 0.3, 0.1), Vector3(0, 1.13, 0.27), func(_by: Player) -> void: set_open(not is_open))
	set_open(false, true)


func set_open(now: bool, instant := false) -> void:
	is_open = now
	_use.prompt = "Shut the letterbox" if now else "Open the letterbox"
	_use.position = Vector3(0, 0.99, 0.3) if now else Vector3(0, 1.13, 0.27)
	_letters.enabled = now
	_letters.collision_layer = Interactable.LAYER if now else 0
	var turn := 1.7 if now else 0.0
	if instant:
		_door.rotation.x = turn
		return
	sound("mailbox_open" if now else "mailbox_shut", Vector3(0, 1.1, 0.2), -8.0, 0.85)
	create_tween().tween_property(_door, ^"rotation:x", turn, 0.35).set_trans(Tween.TRANS_BACK)
	if now:
		create_tween().tween_property(_flag, ^"rotation:x", 1.4, 0.3)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	set_open(bool(state), true)
