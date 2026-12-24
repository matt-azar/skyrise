class_name LullOfficeHumidor
extends Prop
## A cedar box of cigars that nobody may smoke. There were 25.

var open := false

var _lid: Node3D
var _use: Interactable
var _look: Interactable


func _ready() -> void:
	remember()
	var parts: Array = []
	for i: int in 24:
		var row := i / 12
		var at := Vector3(-0.115 + (i % 12) * 0.0205 + row * 0.008, 0.088 + row * 0.014, 0.0)
		parts.append([Shapes.lathe(PackedVector2Array([Vector2(0, -0.075), Vector2(0.007, -0.074), Vector2(0.009, -0.06), Vector2(0.009, 0.055), Vector2(0.004, 0.072), Vector2(0, 0.075)]), Blocks.material(["#5a3a22 r0.9", "#4e321e r0.9"][i % 2]), 9), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at)])
		parts.append([Shapes.lathe(PackedVector2Array([Vector2(0.0093, 0.02), Vector2(0.0093, 0.034)]), Blocks.material("#a02a20 r0.4"), 9), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at)])
	part(LullAlley.joined(parts), Vector3.ZERO)
	_lid = pivot(Vector3(0, 0.082, -0.1))
	for wall: Array in [[Vector3(0.28, 0.05, 0.008), Vector3(0, 0.025, 0.196)], [Vector3(0.28, 0.05, 0.008), Vector3(0, 0.025, 0.004)], [Vector3(0.008, 0.05, 0.2), Vector3(-0.136, 0.025, 0.1)], [Vector3(0.008, 0.05, 0.2), Vector3(0.136, 0.025, 0.1)]]:
		box(wall[0], wall[1], "#5a2c1c r0.35", _lid)
	rounded(Vector3(0.288, 0.012, 0.208), 0.005, Vector3(0, 0.054, 0.1), "#5a2c1c r0.3", _lid)
	var plate := box(Vector3(0.09, 0.001, 0.03), Vector3(0, 0.0606, 0.1), "#b8924e r0.32 m0.9", _lid)
	plate.name = "Plate"
	var top := words("A. LULL", 0.014, Vector3(0, 0.0617, 0.1), Color("2a1c10"), "deco", _lid)
	top.rotation.x = -PI / 2.0
	box(Vector3(0.17, 0.0012, 0.08), Vector3(0, 0.0468, 0.1), "#efe6cc r0.8", _lid)
	var card := words("24.\nThere were 25.", 0.022, Vector3(0, 0.0455, 0.1), Color("7a2a22"), "hand", _lid)
	card.rotation.x = PI / 2.0
	_use = handle("", Vector3(0.3, 0.07, 0.22), Vector3(0, 0.1, 0), func(_by: Player) -> void:
		open = not open
		sound("jazz_office_click", Vector3(0, 0.1, 0), -8.0, 0.6)
		_show(false))
	_look = handle("Count the cigars", Vector3(0.26, 0.06, 0.17), Vector3(0, 0.12, 0.0), func(_by: Player) -> void: Captions.say(self, "Twenty-four. You count again. Twenty-four, and a smell of the twenty-fifth.", 4.0))
	_show(true)


func _show(instant: bool) -> void:
	_use.prompt = "Close the humidor" if open else "Open the humidor"
	_use.position = Vector3(0, 0.2, -0.13) if open else Vector3(0, 0.1, 0)
	(_use.get_child(0) as CollisionShape3D).shape.size = Vector3(0.3, 0.2, 0.05) if open else Vector3(0.3, 0.07, 0.22)
	LullOffice.allow(_look, open)
	var to := -1.75 if open else 0.0
	if instant:
		_lid.rotation.x = to
	else:
		create_tween().tween_property(_lid, ^"rotation:x", to, 0.4).set_trans(Tween.TRANS_SINE)


func capture() -> Variant:
	return open


func restore(state: Variant) -> void:
	open = bool(state)
	_show(true)
