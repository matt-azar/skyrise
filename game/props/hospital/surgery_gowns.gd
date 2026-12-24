class_name HospitalSurgeryGowns
extends Prop
## An open cupboard of cobalt gowns, caps and rubber gloves. Put on what you like, and
## hang it up again. The operating room notices.


var _worn: Dictionary[String, bool] = {"gown": false, "cap": false, "gloves": false}
var _models: Dictionary[String, Node3D] = {}
var _handles: Dictionary[String, Interactable] = {}


func _ready() -> void:
	var gown := pivot(Vector3(-0.38, 1.62, 0.0))
	HospitalSurgery.bar(gown, [Vector3(0, 0.075, 0), Vector3(0.016, 0.095, 0), Vector3(0, 0.11, 0), Vector3(-0.014, 0.1, 0)], 0.003, HospitalSurgery.STEEL, 6)
	HospitalSurgery.bar(gown, [Vector3(-0.2, -0.02, 0), Vector3(0, 0.06, 0), Vector3(0.2, -0.02, 0)], 0.008, HospitalSurgery.WOOD)
	HospitalSurgery.cut(gown, [Vector2(-0.07, 0.03), Vector2(-0.21, -0.035), Vector2(-0.31, -0.44), Vector2(-0.225, -0.47), Vector2(-0.175, -0.22), Vector2(-0.25, -1.13), Vector2(0.25, -1.13), Vector2(0.175, -0.22), Vector2(0.225, -0.47), Vector2(0.31, -0.44), Vector2(0.21, -0.035), Vector2(0.07, 0.03), Vector2(0.0, -0.01)], 0.055, HospitalSurgery.COBALT_CLOTH)
	for i: int in 7: # Folds
		var x := -0.19 + i * 0.063
		HospitalSurgery.bar(gown, [Vector3(x * 0.75, -0.3, 0.024), Vector3(x, -0.75, 0.027), Vector3(x * 1.12, -1.125, 0.03)], 0.011 + 0.004 * (i % 2), HospitalSurgery.COBALT_CLOTH, 6)
	HospitalSurgery.bar(gown, [Vector3(-0.17, -0.42, 0.034), Vector3(0, -0.44, 0.042), Vector3(0.17, -0.42, 0.034)], 0.0065, HospitalSurgery.LINEN, 6)
	HospitalSurgery.bar(gown, [Vector3(-0.07, 0.032, 0.028), Vector3(0, -0.012, 0.031), Vector3(0.07, 0.032, 0.028)], 0.006, HospitalSurgery.LINEN, 6)
	HospitalSurgery.weld(gown)
	_models["gown"] = gown
	var cap := pivot(Vector3(0.24, 1.235, 0.05))
	HospitalSurgery.add(cap, Shapes.lathe(PackedVector2Array([Vector2(0.094, 0.0), Vector2(0.1, 0.01), Vector2(0.1, 0.045), Vector2(0.106, 0.07), Vector2(0.085, 0.115), Vector2(0.03, 0.135), Vector2(0, 0.137)]), Blocks.material(HospitalSurgery.COBALT_CLOTH), 26))
	HospitalSurgery.add(cap, Shapes.lathe(PackedVector2Array([Vector2(0.101, 0.006), Vector2(0.1035, 0.012), Vector2(0.1035, 0.034), Vector2(0.101, 0.04)]), Blocks.material(HospitalSurgery.LINEN), 26))
	HospitalSurgery.weld(cap)
	_models["cap"] = cap
	var gloves := pivot(Vector3(0.52, 1.265, 0.06))
	for side: float in [-1.0, 1.0]:
		var hand := pivot(Vector3(side * 0.05, 0, side * 0.01), gloves)
		hand.rotation = Vector3(-PI / 2 + 0.1, side * 0.12, 0)
		HospitalSurgery.cut(hand, [Vector2(-0.032, -0.09), Vector2(0.032, -0.09), Vector2(0.036, 0.0), Vector2(-0.036, 0.0)], 0.014, "#b5652f r0.6")
		for i: int in 4:
			HospitalSurgery.bar(hand, [Vector3(-0.027 + i * 0.018, -0.005, 0), Vector3(-0.031 + i * 0.021, 0.055 + [0.0, 0.012, 0.008, -0.008][i], 0.002)], 0.0085, "#b5652f r0.6", 8)
		HospitalSurgery.bar(hand, [Vector3(side * 0.03, -0.05, 0), Vector3(side * 0.05, -0.015, 0.003), Vector3(side * 0.055, 0.01, 0.003)], 0.0095, "#b5652f r0.6", 8)
	HospitalSurgery.weld(gloves)
	_models["gloves"] = gloves
	for item: Array in [["gown", Vector3(0.62, 1.2, 0.16), Vector3(-0.38, 1.08, 0.06)], ["cap", Vector3(0.26, 0.2, 0.26), Vector3(0.24, 1.3, 0.08)], ["gloves", Vector3(0.26, 0.18, 0.3), Vector3(0.52, 1.3, 0.08)]]:
		var id: String = item[0]
		_handles[id] = handle("", item[1], item[2], func(_player: Player) -> void: wear(id, not _worn[id]))
	FloorManager.when_complete(func() -> void:
		var hospital := Hospital.of(self)
		if hospital != null:
			hospital.restored.connect(_read)
		_read())
	_show()


func wear(id: String, now: bool) -> void:
	_worn[id] = now
	HospitalSurgery.keep(self, id, now)
	match id:
		"gloves":
			sound("hospital_surgery_glove", Vector3(0.5, 1.2, 0.1), -8.0, 1.0 if now else 0.8)
		_:
			sound("museum_cloth", Vector3(0, 1.3, 0.1), -8.0)
	if now:
		Captions.say(self, {"gown": "It ties at the back. Nobody has ever managed that alone.", "cap": "You look like somebody who knows where the soup spoon is.", "gloves": "Size seven and a half. One finger is a little longer than yours."}[id])
	_show()


func _read() -> void:
	for id: String in _worn:
		_worn[id] = bool(HospitalSurgery.recall(self, id, false))
	_show()


func _show() -> void:
	for id: String in _models:
		_models[id].visible = not _worn[id]
		_handles[id].prompt = ("Take off the %s" if _worn[id] else "Put on the %s") % {"gown": "gown", "cap": "cap", "gloves": "rubber gloves"}[id]
