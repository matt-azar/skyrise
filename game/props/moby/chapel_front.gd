class_name MobyChapelFront
extends Prop
## The words along the front of the gallery, in old gilt.

@export var text := "THE SEA IS HIS, AND HE MADE IT"
@export var tall := 0.30
@export var at := Vector3(0, 4.42, 0.075)


func _ready() -> void:
	var gilt := words(text, tall, at, Color("8a6a35"), "serif")
	gilt.shaded = true
	var shade := words(text, tall, at + Vector3(0.004, -0.005, -0.001), Color("3a2c18"), "serif")
	shade.shaded = true
