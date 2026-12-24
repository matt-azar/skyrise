extends Prop
## A rain barrel under a pipe. It never rains in here, and it is always full.


func _ready() -> void:
	handle("Look into the barrel", Vector3(0.6, 0.5, 0.6), Vector3(0, 0.9, 0), func(player: Player) -> void:
		var held := Hands.carried(self)
		if held != null and held.data.has("water"):
			held.data.water = 1.0
			held.data.filled = true
			held.title = "Full watering can" if held.id == &"watering_can" else held.title
			Hands.of(player).describe()
			sound("glug", Vector3(0, 0.9, 0), -8.0)
			Captions.say(self, "Filled to the top. The rain was from 1903.")
			return
		sound("aquarium_well_drip", Vector3(0, 0.9, 0), -10.0)
		Captions.say(self, ["Your face, a little late.", "Black water, and one gold fish, who is busy.", "The sky is in it. A different sky."].pick_random()))
