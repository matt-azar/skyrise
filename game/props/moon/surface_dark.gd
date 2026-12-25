extends Prop
## Something that stands outside where no sunlight comes, so only lamps light it.


func _ready() -> void:
	add_to_group(MoonBase.OUT_HERE)
