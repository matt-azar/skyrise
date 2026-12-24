extends "res://game/props/tap.gd"
## The garden tap, in brass like everything else up here.


func _ready() -> void:
	super()
	for node: Node in get_children():
		var piece := node as MeshInstance3D
		if piece != null and piece.mesh.surface_get_material(0) == Blocks.material("chrome"):
			piece.material_override = Blocks.material("pent_brass")
