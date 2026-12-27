extends Prop
## A molded chair on a pedestal. Its seat and what is solid are in the data.

## Of the parts in parts_lounge.glb: mustard, avocado, rust or cream.
@export var color := "mustard"


func _ready() -> void:
	part(MoonLivingKit.piece("parts_lounge", "chair_" + color), Vector3.ZERO)
