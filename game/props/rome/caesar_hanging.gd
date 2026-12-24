extends Prop
## Cloth hanging from a rod, its foot at the origin.

@export var wide := 0.8
@export var tall := 2.7
@export var dye := "7a1216"
@export var folds := 5


func _ready() -> void:
	var cloth := part(RomeCaesarHouse.curtain(wide, tall, folds), Vector3.ZERO)
	var wool := RomeCaesarHouse.painted("cloth")
	wool.set_shader_parameter(&"dye", Color(dye))
	cloth.material_override = wool
	cloth.set_instance_shader_parameter(&"hang", tall)
