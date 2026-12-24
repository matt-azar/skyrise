extends Prop
## Furniture with nothing to it but looks. See `gather`.

const Kit := preload("res://game/props/mall/east15/kit.gd")


func _ready() -> void:
	Kit.gather(self)
