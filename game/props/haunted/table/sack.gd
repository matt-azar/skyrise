extends HauntedProp
## A bag of flour at the back of the pantry.


func _ready() -> void:
	lathe([Vector2(0, 0), Vector2(0.2, 0), Vector2(0.25, 0.05), Vector2(0.27, 0.3), Vector2(0.235, 0.58), Vector2(0.12, 0.72), Vector2(0.07, 0.75), Vector2(0.11, 0.84), Vector2(0.075, 0.82), Vector2(0, 0.76)], Vector3.ZERO, "#6e6450 r1")
	tube([Vector3(0.075, 0.745, 0), Vector3(0, 0.75, 0.075), Vector3(-0.075, 0.745, 0), Vector3(0, 0.75, -0.075), Vector3(0.075, 0.745, 0)], 0.008, "#5a4a30 r1")
	words("FLOUR", 0.1, Vector3(0, 0.38, 0.272), Color("3a2a22"), "serif_bold")
	handle("Touch the bag", Vector3(0.56, 0.84, 0.56), Vector3(0, 0.42, 0), func(_by: Player) -> void:
		sound("hotel_wipe", Vector3(0, 0.5, 0), -16.0, 0.7)
		Captions.say(self, "A bag of flour, half full."))
