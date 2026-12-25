extends HauntedProp
## A bag of flour at the back of the pantry. The bag is a model in the floor's data.


func _ready() -> void:
	words("FLOUR", 0.1, Vector3(0, 0.36, 0.278), Color("3a2a22"), "serif_bold")
	handle("Touch the bag", Vector3(0.56, 0.84, 0.56), Vector3(0, 0.42, 0), func(_by: Player) -> void:
		sound("hotel_wipe", Vector3(0, 0.5, 0), -16.0, 0.7)
		Captions.say(self, "A bag of flour, half full."))
