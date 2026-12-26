class_name HospitalSurgeryGowns
extends Prop
## An open cupboard of cobalt gowns, caps and rubber gloves. Put on what you like, and
## hang it up again. The operating room notices.

const CLOTHES := "res://art/models/hospital_clothes/hospital_clothes.glb"

var _worn: Dictionary[String, bool] = {"gown": false, "cap": false, "gloves": false}
var _models: Dictionary[String, Node3D] = {}
var _handles: Dictionary[String, Interactable] = {}


func _ready() -> void:
	_models["gown"] = MadeModel.add(self, CLOTHES, "gown", Vector3(-0.38, 1.73, 0.0), Vector3(0, 4, 0))
	_models["cap"] = MadeModel.add(self, CLOTHES, "cap_surgeon", Vector3(0.24, 1.237, 0.05), Vector3(0, -12, 0))
	_models["gloves"] = MadeModel.add(self, CLOTHES, "gloves", Vector3(0.52, 1.232, 0.05), Vector3(0, 8, 0))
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
	_show()


func _read() -> void:
	for id: String in _worn:
		_worn[id] = bool(HospitalSurgery.recall(self, id, false))
	_show()


func _show() -> void:
	for id: String in _models:
		_models[id].visible = not _worn[id]
		_handles[id].prompt = ("Take off the %s" if _worn[id] else "Put on the %s") % {"gown": "gown", "cap": "cap", "gloves": "rubber gloves"}[id]
