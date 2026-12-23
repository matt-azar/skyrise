extends StaticBody3D
## A downloaded model in another color.

@export var material: Material


func _ready() -> void:
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = material
