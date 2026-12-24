extends Prop
## A sign that came down and was left leaning where it landed.


func _ready() -> void:
	var face := pivot(Vector3(0, 0.25, 0.022))
	face.rotation_degrees = Vector3(-14, 0, 5)
	var art := BowlingAssembly.new()
	art.text("SEE THE SEA", 0.25, Vector3(0, 0.0, 0.004), "#d8c79c r0.85", "deco")
	art.text("ANY DAY NOW", 0.09, Vector3(0, -0.17, 0.004), "#d8c79c r0.85", "sign")
	part(art.build(), Vector3.ZERO, face)
	PierStoryModels.fade(self, 19.0)
