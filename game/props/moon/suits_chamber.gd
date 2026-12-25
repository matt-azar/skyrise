extends MoonSuitsProp
## Words on the airlock's lockers and floor. Its hatches and lever are in airlock.gd.


func _ready() -> void:
	for i: int in 2:
		var face := pivot(Vector3(-1.502, 1.52, -0.5 + i))
		face.rotation.y = PI / 2.0
		tape(["SPARE GLOVES, MEDIUM", "SPARE GLOVES, LARGE"][i], 0.015, Vector3.ZERO, face)
	for z: float in [-0.5, 0.5]:
		handle("Open the locker", Vector3(0.14, 0.36, 0.32), Vector3(-1.5, 1.42, z), func(_player: Player) -> void:
			sound("moon_suits_latch", Vector3(-1.5, 1.4, z), -12.0, 1.3)
			Captions.say(self, "The locker holds one pair of spare gloves."))
