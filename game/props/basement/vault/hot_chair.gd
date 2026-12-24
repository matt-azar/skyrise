extends Prop
## An ordinary folding chair, at the end of a row. The Geiger counter reads high near it.


func _ready() -> void:
	add_to_group(VaultGeiger.HOT)
