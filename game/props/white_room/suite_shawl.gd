extends WhiteRoomProp
## A shawl over the oval back of an armchair. It stands where the chair stands.


func _ready() -> void:
	middle = Vector3(0, 0.9, -0.4)
	part(WhiteRoomMeshes.made("shawl"), Vector3.ZERO)
	handle("Feel the shawl", Vector3(0.62, 0.4, 0.16), Vector3(0, 0.86, -0.36), func(_player: Player) -> void:
		sound("museum_cloth", middle, -16.0)
		Captions.say(self, "It is wool."))
	live()
