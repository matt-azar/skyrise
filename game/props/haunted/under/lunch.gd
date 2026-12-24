class_name HauntedLunch
extends HauntedProp
## The watchman's lunch: a pail with a sandwich in it and a mug of tea. Somebody
## makes another as soon as you go.

var bites := 0
var sips := 0
var is_open := false

var _lid: Node3D
var _pieces: Array[Node3D] = []
var _tea: MeshInstance3D
var _pail: Interactable


func _ready() -> void:
	_lid = pivot(Vector3(-0.16, 0.17, -0.09))
	rounded(Vector3(0.3, 0.07, 0.18), 0.03, Vector3(0.0, 0.02, 0.09) + Vector3(0.0, 0, 0), "#5a6468 r0.45 m0.6", _lid)
	tube([Vector3(-0.05, 0.055, 0.09), Vector3(-0.04, 0.085, 0.09), Vector3(0.04, 0.085, 0.09), Vector3(0.05, 0.055, 0.09)], 0.005, "haunted_iron", _lid)
	_lid.position.x = -0.12
	for i: int in 3:
		var piece := pivot(Vector3(-0.19 + i * 0.066, 0.115, 0))
		for layer: Array in [[0.0, 0.014, "#b98a50 r0.9"], [0.015, 0.008, "#b8574e r0.6"], [0.024, 0.005, "#e8c860 r0.5"], [0.03, 0.014, "#c29458 r0.9"]]:
			rounded(Vector3(0.064, layer[1], 0.1), 0.004, Vector3(0, layer[0] + layer[1] / 2.0, 0), layer[2], piece)
		_pieces.append(piece)
	_tea = cylinder(0.036, 0.004, Vector3(0.16, 0.078, 0.03), "#5a3214 r0.1")
	_pail = handle("", Vector3(0.36, 0.26, 0.24), Vector3(-0.12, 0.12, 0), _on_pail)
	handle("Sip the tea", Vector3(0.14, 0.13, 0.12), Vector3(0.16, 0.06, 0.03), func(_by: Player) -> void:
		sound("bowling_bar_sip", Vector3(0.16, 0.08, 0), -8.0)
		sips += 1
		_tea.visible = sips % 4 != 0
		Captions.say(self, ["Hot. Nobody has been here to boil a kettle.", "Two sugars. It knew.", "Still hot.", "All gone. The mug fills up behind your back."][(sips - 1) % 4]))
	HauntedHouse.behind_back(self, 8.0, Vector3(0, 0.1, 0), func() -> void:
		if bites >= 3 and not HauntedUnder.near(self, 4.0):
			bites = 0
			is_open = false
		_tea.visible = true
		_show())
	_show()


func _on_pail(_player: Player) -> void:
	if not is_open:
		is_open = true
		sound("cupboard_open", Vector3.ZERO, -12.0, 1.5)
	elif bites < 3:
		bites += 1
		sound("bite", Vector3.ZERO, -6.0)
		if bites == 1:
			Captions.say(self, "Ham and mustard. Fresh this morning, whichever morning it is.")
	else:
		is_open = false
		sound("cupboard_close", Vector3.ZERO, -12.0, 1.5)
	_show()


func _show() -> void:
	_lid.rotation.x = -1.9 if is_open else 0.0
	for i: int in 3:
		_pieces[i].visible = is_open and i >= bites
	_pail.prompt = "Open the lunch pail" if not is_open else ("Take a bite" if bites < 3 else "Close the lunch pail")
