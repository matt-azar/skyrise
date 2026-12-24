class_name HauntedStudyLamp
extends Prop
## An oil lamp to turn up and down. The lamp itself is a model.

const MODEL := "res://art/models/vintage_oil_lamp/vintage_oil_lamp.gltf"

@export var lit := true
@export var size := 0.62
@export var energy := 0.55

var flame: HauntedFlame

var _handle: Interactable


func _ready() -> void:
	remember()
	var model := (load(MODEL) as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * size
	add_child(model)
	Blocks.light_from_probes(model)
	var own := model.find_child("*flame*", true, false) as Node3D
	if own != null:
		own.hide()
	flame = HauntedFlame.add_to(self, Vector3(0, 0.43 * size, 0), 1.5, energy, 3.6)
	_handle = handle("", Vector3(0.2, 0.8 * size, 0.2), Vector3(0, 0.4 * size, 0), func(_player: Player) -> void:
		lit = not lit
		sound("haunted_gas_on" if lit else "haunted_gas_off", Vector3(0, 0.3, 0), -12.0, 1.4)
		_show())
	_show()


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	lit = bool(state)
	_show()


func _show() -> void:
	flame.lit = lit
	_handle.prompt = "Turn down the lamp" if lit else "Light the lamp"
