extends "res://game/props/tap.gd"
## The enamel potting sink. Its tap fills a watering can.


func _init() -> void:
	spout = Vector3(0, 1.16, 0.05)
	fall = 0.34


func _ready() -> void:
	super()
	for piece: Node in get_children():
		var mesh := piece as MeshInstance3D
		if mesh != null and mesh != _stream and mesh.name != &"Model":
			mesh.material_override = Blocks.material("#b8924a r0.3 m0.9")
