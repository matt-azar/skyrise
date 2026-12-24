extends Prop
## The archive's thermometer and drum recorder.

const FACE := Vector3(0, 0.25, 0.066)


func _ready() -> void:
	words("68°", 0.05, Vector3(0, 0.33, 0.066), Color("ffb45a"), "terminal")
	words("TEMP / HUM", 0.02, Vector3(0, 0.06, 0.068), Color("26241f"), "sign")
	handle("Read the drum", Vector3(0.32, 0.44, 0.14), Vector3(0, 0.22, 0.02), func(_player: Player) -> void:
		sound("click", FACE, -14.0)
		Captions.say(self, "The room is at 68 degrees and 40 percent humidity."))
