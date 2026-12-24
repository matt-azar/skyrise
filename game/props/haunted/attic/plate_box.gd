extends HauntedAtticProp
## A box of glass plates, coated and ready. There is always another.


func _ready() -> void:
	for i: int in 7:
		var one := box(Vector3(0.21, 0.24, 0.005), Vector3(0, 0.15, -0.09 + i * 0.028), "#c8d4cc r0.05 a0.5" if i % 2 == 0 else "#26201a r0.4")
		one.rotation.x = -0.06
	handle("Take a glass plate", Vector3(0.3, 0.32, 0.3), Vector3(0, 0.15, 0), func(by: Player) -> void:
		if Hands.has(self, HauntedPlateCamera.PLATE):
			Hands.of(by).discard()
			sound("haunted_attic_plate", Vector3(0, 0.2, 0), -14.0, 0.9)
			return
		Hands.of(by).take(HauntedPlateCamera.plate(HauntedPlateCamera.PLATE, "Glass plate"))
		sound("haunted_attic_plate", Vector3(0, 0.2, 0), -12.0, 1.1)
		if house() != null and not house().is_rested("finch"):
			Captions.say(self, "Clean. It has never told a lie."))
