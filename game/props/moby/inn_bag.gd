extends Prop
## Queequeg's seaman's bag. The last of the heads he bought is in it, and it is going
## home: nobody here will buy it, and nobody ought to have.


func _ready() -> void:
	MobyInnParts.add(self, "bag").rotation.y = 0.4
	var tag := pivot(Vector3(0.02, 0.62, 0.225))
	tag.rotation = Vector3(-0.15, 0.1, 0.06)
	box(Vector3(0.10, 0.07, 0.003), Vector3.ZERO, "#cfc4a4 r1", tag)
	words("HOME", 0.026, Vector3(0, 0, 0.0025), Color("35291d"), "hand", tag)
	handle("Read the tag on the bag", Vector3(0.46, 0.8, 0.46), Vector3(0, 0.42, 0), func(player: Player) -> void:
		HotelParts.read(self, player, "moby_inn/home", Vector3(0.02, 0.62, 0.25)))
